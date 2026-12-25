-- Link Firebase Authentication identities to the backend's UUID-based user records.
ALTER TABLE users ADD COLUMN IF NOT EXISTS firebase_uid TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS users_firebase_uid_unique
  ON users(firebase_uid) WHERE firebase_uid IS NOT NULL;
