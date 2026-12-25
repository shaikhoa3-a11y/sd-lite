-- SD Lite Supabase initial setup
-- Run once in the Supabase SQL Editor for a new project.

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE IF NOT EXISTS users (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 email TEXT NOT NULL UNIQUE,
 display_name VARCHAR(80) NOT NULL,
 password_hash TEXT NOT NULL,
 role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK(role IN ('user','support','moderator','admin','owner')),
 status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','suspended','deleted')),
 email_verified_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS posts (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 author_id UUID NOT NULL REFERENCES users(id),
 body TEXT NOT NULL CHECK(length(body) <= 5000),
 visibility VARCHAR(20) NOT NULL DEFAULT 'public' CHECK(visibility IN ('public','followers','private')),
 status VARCHAR(20) NOT NULL DEFAULT 'published' CHECK(status IN ('published','hidden','deleted')),
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS comments (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
 author_id UUID NOT NULL REFERENCES users(id),
 body TEXT NOT NULL CHECK(length(body) <= 2000),
 status VARCHAR(20) NOT NULL DEFAULT 'published',
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS reports (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 reporter_id UUID NOT NULL REFERENCES users(id),
 target_type VARCHAR(20) NOT NULL CHECK(target_type IN ('post','comment','user')),
 target_id UUID NOT NULL,
 reason VARCHAR(80) NOT NULL,
 details TEXT,
 status VARCHAR(20) NOT NULL DEFAULT 'open' CHECK(status IN ('open','reviewed','dismissed')),
 reviewed_by UUID REFERENCES users(id),
 reviewed_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS follows (
 follower_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 followed_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 PRIMARY KEY(follower_id, followed_id),
 CHECK(follower_id <> followed_id)
);
CREATE TABLE IF NOT EXISTS email_verification_settings (
 id BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK(id),
 enabled BOOLEAN NOT NULL DEFAULT TRUE,
 code_ttl_minutes INTEGER NOT NULL DEFAULT 10 CHECK(code_ttl_minutes BETWEEN 1 AND 30),
 resend_cooldown_seconds INTEGER NOT NULL DEFAULT 60 CHECK(resend_cooldown_seconds BETWEEN 30 AND 3600),
 max_attempts INTEGER NOT NULL DEFAULT 5 CHECK(max_attempts BETWEEN 3 AND 10),
 subject TEXT NOT NULL DEFAULT 'رمز التحقق الخاص بك في SD Lite',
 updated_by UUID REFERENCES users(id),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO email_verification_settings(id) VALUES(TRUE) ON CONFLICT DO NOTHING;
CREATE TABLE IF NOT EXISTS audit_logs (
 id BIGSERIAL PRIMARY KEY,
 actor_id UUID REFERENCES users(id),
 action VARCHAR(100) NOT NULL,
 target_type VARCHAR(50),
 target_id TEXT,
 metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
 ip INET,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS posts_feed_idx ON posts(created_at DESC) WHERE status='published';
CREATE INDEX IF NOT EXISTS reports_open_idx ON reports(created_at DESC) WHERE status='open';
CREATE INDEX IF NOT EXISTS audit_created_idx ON audit_logs(created_at DESC);


-- Email verification schema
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


-- Firebase Authentication identity mapping used by the ZUNO API.
ALTER TABLE users ADD COLUMN IF NOT EXISTS firebase_uid TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS users_firebase_uid_unique
  ON users(firebase_uid) WHERE firebase_uid IS NOT NULL;

-- Secure all backend-owned tables from direct public API access.
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon, authenticated;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.follows ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_verification_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_verification_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_verification_delivery_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
