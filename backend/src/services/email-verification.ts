import crypto from 'node:crypto';
import nodemailer from 'nodemailer';
import { Pool } from 'pg';

const secret = process.env.VERIFICATION_HMAC_SECRET;
if (!secret || Buffer.byteLength(secret) < 32) {
  throw new Error('VERIFICATION_HMAC_SECRET must be configured with at least 32 bytes.');
}
const hmac = (value: string) =>
  crypto.createHmac('sha256', secret).update(value).digest('hex');

let transporter: nodemailer.Transporter | null = null;
function smtpTransport() {
  const host = process.env.SMTP_HOST;
  const user = process.env.SMTP_USER;
  const pass = process.env.SMTP_PASS;
  if (!host || !user || !pass) {
    throw new Error('Configure RESEND_API_KEY or SMTP_HOST, SMTP_USER, and SMTP_PASS.');
  }
  if (!transporter) {
    transporter = nodemailer.createTransport({
      host,
      port: Number(process.env.SMTP_PORT || 587),
      secure: process.env.SMTP_SECURE === 'true',
      auth: { user, pass },
    });
  }
  return transporter;
}

async function deliverEmail(to: string, subject: string, text: string) {
  const from = process.env.EMAIL_FROM;
  if (!from) throw new Error('EMAIL_FROM must be configured.');
  if (process.env.RESEND_API_KEY) {
    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ from, to: [to], subject, text }),
    });
    if (!response.ok) throw new Error(`Resend delivery failed: ${response.status}`);
    return;
  }
  await smtpTransport().sendMail({ from, to, subject, text });
}

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export async function sendEmailVerification(pool: Pool, userId: string, rawEmail: string) {
  const email = normalizeEmail(rawEmail);
  const client = await pool.connect();
  let code = '';
  let codeHmac = '';
  let subject = '';
  let template = '';
  let ttl = 0;

  try {
    await client.query('BEGIN');
    const account = await client.query('SELECT id FROM users WHERE id=$1 FOR UPDATE', [userId]);
    if (!account.rowCount) {
      await client.query('ROLLBACK');
      return { accepted: false as const, reason: 'not_found' as const };
    }

    const settingsResult = await client.query(
      'SELECT * FROM email_verification_settings WHERE id=true'
    );
    const settings = settingsResult.rows[0];
    if (!settings?.enabled) {
      await client.query('ROLLBACK');
      return { accepted: false as const, reason: 'disabled' as const };
    }

    const recent = await client.query(
      `SELECT id FROM email_verification_codes
       WHERE user_id=$1 AND created_at > now() - ($2 * interval '1 second')
       ORDER BY created_at DESC LIMIT 1`,
      [userId, settings.resend_cooldown_seconds]
    );
    if (recent.rowCount) {
      await client.query('ROLLBACK');
      return { accepted: false as const, reason: 'cooldown' as const };
    }

    code = String(crypto.randomInt(0, 1_000_000)).padStart(6, '0');
    ttl = Number(settings.code_ttl_minutes);
    codeHmac = hmac(`${userId}:${email}:${code}`);
    subject = String(settings.email_subject);
    template = String(settings.email_template_text)
      .replaceAll('{{code}}', code)
      .replaceAll('{{minutes}}', String(ttl));

    await client.query(
      `UPDATE email_verification_codes SET consumed_at=now()
       WHERE user_id=$1 AND consumed_at IS NULL`,
      [userId]
    );
    await client.query(
      `INSERT INTO email_verification_codes
        (user_id,email_normalized,code_hmac,expires_at)
       VALUES ($1,$2,$3,now() + ($4 * interval '1 minute'))`,
      [userId, email, codeHmac, ttl]
    );
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }

  const provider = process.env.RESEND_API_KEY ? 'resend' : 'smtp';
  try {
    await deliverEmail(email, subject, template);
    await pool.query(
      `INSERT INTO email_verification_delivery_events(user_id,email_domain,provider,status)
       VALUES ($1,$2,$3,'sent')`,
      [userId, email.split('@')[1] || 'invalid', provider]
    );
    return { accepted: true as const };
  } catch {
    await pool.query(
      `INSERT INTO email_verification_delivery_events
        (user_id,email_domain,provider,status,error_code)
       VALUES ($1,$2,$3,'failed','email_delivery_failed')`,
      [userId, email.split('@')[1] || 'invalid', provider]
    );
    await pool.query(
      `UPDATE email_verification_codes SET consumed_at=now()
       WHERE user_id=$1 AND code_hmac=$2`,
      [userId, codeHmac]
    );
    throw new Error('Email delivery failed');
  }
}

export async function verifyEmailCode(
  pool: Pool, userId: string, rawEmail: string, code: string
) {
  const email = normalizeEmail(rawEmail);
  if (!/^\\d{6}$/.test(code)) return false;

  const settingsResult = await pool.query(
    'SELECT max_attempts FROM email_verification_settings WHERE id=true'
  );
  const maxAttempts = Number(settingsResult.rows[0]?.max_attempts ?? 5);
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const result = await client.query(
      `SELECT id,code_hmac,attempts FROM email_verification_codes
       WHERE user_id=$1 AND email_normalized=$2
         AND consumed_at IS NULL AND expires_at > now()
       ORDER BY created_at DESC LIMIT 1
       FOR UPDATE`,
      [userId, email]
    );
    if (!result.rowCount) {
      await client.query('ROLLBACK');
      return false;
    }

    const row = result.rows[0];
    if (Number(row.attempts) >= maxAttempts) {
      await client.query('ROLLBACK');
      return false;
    }

    const candidate = Buffer.from(hmac(`${userId}:${email}:${code}`), 'hex');
    const stored = Buffer.from(String(row.code_hmac), 'hex');
    const matches = candidate.length === stored.length &&
      crypto.timingSafeEqual(candidate, stored);

    if (!matches) {
      await client.query(
        'UPDATE email_verification_codes SET attempts=attempts+1 WHERE id=$1',
        [row.id]
      );
      await client.query('COMMIT');
      return false;
    }

    const activated = await client.query(
      `UPDATE users
       SET email_verified_at=now(),
           status=CASE WHEN status='pending' THEN 'active' ELSE status END
       WHERE id=$1 AND status IN ('pending','active')
       RETURNING id`,
      [userId]
    );
    if (!activated.rowCount) {
      await client.query('ROLLBACK');
      return false;
    }

    await client.query(
      'UPDATE email_verification_codes SET consumed_at=now() WHERE id=$1',
      [row.id]
    );
    await client.query('COMMIT');
    return true;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
