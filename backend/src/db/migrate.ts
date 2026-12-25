import { readFile } from "node:fs/promises";
import { pool } from "./pool.js";

const migrations = ["001_init.sql", "004_email_verification.sql", "005_firebase_identity.sql", "006_lock_down_public_tables.sql"];

try {
  for (const file of migrations) {
    const sql = await readFile(new URL(`../../database/${file}`, import.meta.url), "utf8");
    await pool.query(sql);
    console.log(`Database migration ${file} applied.`);
  }
} finally {
  await pool.end();
}
