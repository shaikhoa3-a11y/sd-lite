import type { DecodedIdToken } from "firebase-admin/auth";
import { pool } from "../db/pool.js";

export async function ensureBackendUser(decoded: DecodedIdToken) {
  const firebaseUid = decoded.uid;
  const email = String(decoded.email || "").trim().toLowerCase();
  const displayName = String(decoded.name || email.split("@")[0] || "ZUNO User").trim().slice(0, 80);
  if (!firebaseUid || !email) throw new Error("Verified Firebase UID and email are required.");

  const existing = await pool.query(
    "SELECT id,role,status FROM users WHERE firebase_uid=$1",
    [firebaseUid],
  );
  if (existing.rowCount) {
    const updated = await pool.query(
      `UPDATE users
       SET email=$2, display_name=$3, email_verified_at=COALESCE(email_verified_at,now()),
           status=CASE WHEN status='pending' THEN 'active' ELSE status END,
           updated_at=now()
       WHERE firebase_uid=$1
       RETURNING id,role,status,email`,
      [firebaseUid, email, displayName],
    );
    return updated.rows[0];
  }

  const inserted = await pool.query(
    `INSERT INTO users(firebase_uid,email,display_name,password_hash,status,email_verified_at)
     VALUES($1,$2,$3,'firebase-managed-no-password','active',now())
     ON CONFLICT(email) DO UPDATE
       SET firebase_uid=EXCLUDED.firebase_uid,
           display_name=EXCLUDED.display_name,
           email_verified_at=COALESCE(users.email_verified_at,now()),
           status=CASE WHEN users.status='pending' THEN 'active' ELSE users.status END,
           updated_at=now()
       WHERE users.firebase_uid IS NULL OR users.firebase_uid=EXCLUDED.firebase_uid
     RETURNING id,role,status,email`,
    [firebaseUid, email, displayName],
  );
  if (!inserted.rowCount) {
    throw new Error("Firebase identity is already linked to a different backend account.");
  }
  return inserted.rows[0];
}
