ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS email_verification_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  email_normalized TEXT NOT NULL,
  code_hmac TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  consumed_at TIMESTAMPTZ,
  attempts INTEGER NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_email_verification_user_created
  ON email_verification_codes(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_email_verification_expiry
  ON email_verification_codes(expires_at);

-- Keep the BOOLEAN singleton key created by 001_init.sql.
ALTER TABLE email_verification_settings
  ADD COLUMN IF NOT EXISTS email_subject TEXT NOT NULL DEFAULT 'رمز التحقق من SD Lite';
ALTER TABLE email_verification_settings
  ADD COLUMN IF NOT EXISTS email_template_text TEXT NOT NULL DEFAULT 'مرحباً، رمز التحقق الخاص بك في SD Lite هو: {{code}}. تنتهي صلاحيته خلال {{minutes}} دقائق. إذا لم تطلب هذا الرمز فتجاهل الرسالة.';

CREATE TABLE IF NOT EXISTS email_verification_delivery_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  email_domain TEXT NOT NULL,
  provider TEXT NOT NULL DEFAULT 'resend',
  status TEXT NOT NULL CHECK (status IN ('sent','failed')),
  error_code TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_email_verification_events_created
  ON email_verification_delivery_events(created_at DESC);
