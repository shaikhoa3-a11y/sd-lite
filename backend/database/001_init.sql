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
