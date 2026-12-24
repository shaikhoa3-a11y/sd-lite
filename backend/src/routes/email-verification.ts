import { Router, Request, Response } from 'express';
import { Pool } from 'pg';
import {
  normalizeEmail, sendEmailVerification, verifyEmailCode
} from '../services/email-verification.js';

type AuthRequest = Request & { auth?: { sub: string; roles: string[] } };
type Middleware = (req: AuthRequest, res: Response, next: (err?: unknown) => void) => void;

export function emailVerificationRoutes(
  pool: Pool, authenticate: Middleware, requireOwner: Middleware
) {
  const router = Router();

  // Authenticated pending account: the server obtains user identity from the session.
  router.post('/auth/email-verification/request', authenticate, async (req: AuthRequest, res: Response) => {
    const email = typeof req.body?.email === 'string' ? normalizeEmail(req.body.email) : '';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return res.status(400).json({ message: 'أدخل بريداً إلكترونياً صحيحاً.' });
    }
    try {
      const user = await pool.query(
        `SELECT id,email,email_verified_at FROM users
         WHERE id=$1 AND lower(email)=lower($2)`,
        [req.auth!.sub, email]
      );
      // Generic response avoids revealing whether an address belongs to another account.
      if (!user.rowCount || user.rows[0].email_verified_at) {
        return res.json({ message: 'إذا كان الحساب بحاجة إلى التحقق، فسيتم إرسال رسالة عند توفر ذلك.' });
      }
      const result = await sendEmailVerification(pool, req.auth!.sub, email);
      if (!result.accepted && result.reason === 'cooldown') {
        return res.status(429).json({ message: 'انتظر قليلاً قبل طلب رمز جديد.' });
      }
      return res.json({ message: 'إذا كان الحساب بحاجة إلى التحقق، فسيتم إرسال رسالة عند توفر ذلك.' });
    } catch {
      return res.status(503).json({ message: 'تعذر إرسال رسالة التحقق حالياً. حاول لاحقاً.' });
    }
  });

  router.post('/auth/email-verification/verify', authenticate, async (req: AuthRequest, res: Response) => {
    const email = typeof req.body?.email === 'string' ? normalizeEmail(req.body.email) : '';
    const code = typeof req.body?.code === 'string' ? req.body.code.trim() : '';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !/^\d{6}$/.test(code)) {
      return res.status(400).json({ message: 'بيانات التحقق غير صحيحة.' });
    }
    try {
      const user = await pool.query(
        'SELECT id,email FROM users WHERE id=$1 AND lower(email)=lower($2)',
        [req.auth!.sub, email]
      );
      if (!user.rowCount) return res.status(400).json({ message: 'رمز التحقق غير صحيح أو منتهي الصلاحية.' });
      const verified = await verifyEmailCode(pool, req.auth!.sub, email, code);
      if (!verified) return res.status(400).json({ message: 'رمز التحقق غير صحيح أو منتهي الصلاحية.' });
      return res.json({ verified: true, message: 'تم التحقق من البريد الإلكتروني بنجاح.' });
    } catch {
      return res.status(500).json({ message: 'تعذر إكمال التحقق حالياً.' });
    }
  });

  router.get('/owner/email-verification/settings', authenticate, requireOwner, async (_req, res) => {
    const result = await pool.query(
      `SELECT enabled,code_ttl_minutes,resend_cooldown_seconds,max_attempts,
              email_subject,email_template_text,updated_at
       FROM email_verification_settings WHERE id=1`
    );
    res.json({ settings: result.rows[0] });
  });

  router.patch('/owner/email-verification/settings', authenticate, requireOwner, async (req, res) => {
    const allowed = ['enabled','codeTtlMinutes','resendCooldownSeconds','maxAttempts','emailSubject','emailTemplateText'];
    const body = req.body ?? {};
    if (Object.keys(body).some(key => !allowed.includes(key))) {
      return res.status(400).json({ message: 'هناك إعداد غير مسموح.' });
    }
    const current = (await pool.query('SELECT * FROM email_verification_settings WHERE id=1')).rows[0];
    const next = {
      enabled: typeof body.enabled === 'boolean' ? body.enabled : current.enabled,
      ttl: Number.isInteger(body.codeTtlMinutes) ? body.codeTtlMinutes : current.code_ttl_minutes,
      cooldown: Number.isInteger(body.resendCooldownSeconds) ? body.resendCooldownSeconds : current.resend_cooldown_seconds,
      attempts: Number.isInteger(body.maxAttempts) ? body.maxAttempts : current.max_attempts,
      subject: typeof body.emailSubject === 'string' ? body.emailSubject.trim() : current.email_subject,
      template: typeof body.emailTemplateText === 'string' ? body.emailTemplateText : current.email_template_text,
    };
    if (next.ttl < 5 || next.ttl > 30 || next.cooldown < 30 || next.cooldown > 600 ||
        next.attempts < 3 || next.attempts > 10 || !next.subject || next.subject.length > 150 ||
        !next.template.includes('{{code}}') || next.template.length > 1000) {
      return res.status(400).json({ message: 'قيم الإعدادات خارج الحدود المسموحة.' });
    }
    const result = await pool.query(
      `UPDATE email_verification_settings
       SET enabled=$1,code_ttl_minutes=$2,resend_cooldown_seconds=$3,
           max_attempts=$4,email_subject=$5,email_template_text=$6,updated_at=now()
       WHERE id=1
       RETURNING enabled,code_ttl_minutes,resend_cooldown_seconds,max_attempts,
                 email_subject,email_template_text,updated_at`,
      [next.enabled,next.ttl,next.cooldown,next.attempts,next.subject,next.template]
    );
    res.json({ settings: result.rows[0] });
  });

  router.get('/owner/email-verification/delivery-summary', authenticate, requireOwner, async (_req, res) => {
    const result = await pool.query(
      `SELECT status,count(*)::int AS count
       FROM email_verification_delivery_events
       WHERE created_at > now() - interval '30 days'
       GROUP BY status`
    );
    res.json({ last30Days: result.rows });
  });

  return router;
}
