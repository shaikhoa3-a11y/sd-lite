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

CREATE TABLE IF NOT EXISTS email_verification_settings (
  id SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  enabled BOOLEAN NOT NULL DEFAULT true,
  code_ttl_minutes INTEGER NOT NULL DEFAULT 10 CHECK (code_ttl_minutes BETWEEN 5 AND 30),
  resend_cooldown_seconds INTEGER NOT NULL DEFAULT 60 CHECK (resend_cooldown_seconds BETWEEN 30 AND 600),
  max_attempts INTEGER NOT NULL DEFAULT 5 CHECK (max_attempts BETWEEN 3 AND 10),
  email_subject TEXT NOT NULL DEFAULT 'رمز التحقق من SD Lite',
  email_template_text TEXT NOT NULL DEFAULT 'مرحباً، رمز التحقق الخاص بك في SD Lite هو: {{code}}. تنتهي صلاحيته خلال {{minutes}} دقائق. إذا لم تطلب هذا الرمز فتجاهل الرسالة.',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO email_verification_settings (id) VALUES (1)
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS email_verification_delivery_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  email_domain TEXT NOT NULL,
  provider TEXT NOT NULL DEFAULT 'smtp',
  status TEXT NOT NULL CHECK (status IN ('sent','failed')),
  error_code TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_email_verification_events_created
  ON email_verification_delivery_events(created_at DESC);
