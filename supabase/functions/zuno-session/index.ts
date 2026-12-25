import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { createRemoteJWKSet, jwtVerify } from "npm:jose@5.9.6";

const projectId = "sd-lite-911b9";
const issuer = `https://securetoken.google.com/${projectId}`;
const jwks = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "access-control-allow-origin": "*",
      "access-control-allow-headers": "authorization, content-type, apikey",
      "access-control-allow-methods": "GET, POST, OPTIONS",
    },
  });
}

function adminClient() {
  const url = Deno.env.get("SUPABASE_URL");
  if (!url) throw new Error("supabase_url_missing");
  const modern = Deno.env.get("SUPABASE_SECRET_KEYS");
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const key = modern ? JSON.parse(modern).default : legacy;
  if (!key) throw new Error("supabase_server_key_missing");
  return createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return json({ ok: true });
  if (req.method === "GET") {
    try {
      const db = adminClient();
      const { error } = await db.from("users").select("id").limit(1);
      if (error) throw error;
      return json({ ok: true, database: "reachable" });
    } catch (error) {
      console.error("zuno-session health check failed:", error instanceof Error ? error.message : "unknown_error");
      return json({ ok: false, database: "unavailable" }, 503);
    }
  }
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const header = req.headers.get("authorization") ?? "";
  if (!header.startsWith("Bearer ")) return json({ error: "missing_firebase_token" }, 401);

  try {
    let payload;
    try {
      ({ payload } = await jwtVerify(header.slice(7), jwks, {
        issuer,
        audience: projectId,
        algorithms: ["RS256"],
      }));
    } catch {
      return json({ error: "invalid_firebase_token" }, 401);
    }
    const uid = typeof payload.sub === "string" ? payload.sub : "";
    const email = typeof payload.email === "string" ? payload.email.trim().toLowerCase() : "";
    const verified = payload.email_verified === true;
    if (!uid || !email || !verified) return json({ error: "verified_firebase_account_required" }, 401);

    const body = await req.json().catch(() => ({}));
    const displayName = (typeof body.displayName === "string" ? body.displayName : "")
      .trim().slice(0, 80) || email.split("@")[0] || "ZUNO User";

    const db = adminClient();
    const byUid = await db.from("users")
      .select("id,email,role,status")
      .eq("firebase_uid", uid)
      .maybeSingle();
    if (byUid.error) throw byUid.error;

    let account = byUid.data;
    if (account) {
      const updated = await db.from("users")
        .update({
          email,
          display_name: displayName,
          email_verified_at: new Date().toISOString(),
          status: account.status === "pending" ? "active" : account.status,
          updated_at: new Date().toISOString(),
        })
        .eq("firebase_uid", uid)
        .select("id,email,role,status")
        .single();
      if (updated.error) throw updated.error;
      account = updated.data;
    } else {
      const byEmail = await db.from("users")
        .select("id,email,role,status,firebase_uid")
        .eq("email", email)
        .maybeSingle();
      if (byEmail.error) throw byEmail.error;

      if (byEmail.data && byEmail.data.firebase_uid && byEmail.data.firebase_uid !== uid) {
        return json({ error: "identity_already_linked" }, 409);
      }
      if (byEmail.data) {
        const updated = await db.from("users")
          .update({
            firebase_uid: uid,
            display_name: displayName,
            email_verified_at: new Date().toISOString(),
            status: byEmail.data.status === "pending" ? "active" : byEmail.data.status,
            updated_at: new Date().toISOString(),
          })
          .eq("id", byEmail.data.id)
          .select("id,email,role,status")
          .single();
        if (updated.error) throw updated.error;
        account = updated.data;
      } else {
        const inserted = await db.from("users")
          .insert({
            firebase_uid: uid,
            email,
            display_name: displayName,
            password_hash: "firebase-managed-no-password",
            status: "active",
            email_verified_at: new Date().toISOString(),
          })
          .select("id,email,role,status")
          .single();
        if (inserted.error) throw inserted.error;
        account = inserted.data;
      }
    }

    if (account.status !== "active") return json({ error: "account_not_active" }, 403);
    return json({ user: account });
  } catch (error) {
    console.error("zuno-session failed:", error instanceof Error ? error.message : "unknown_error");
    return json({ error: "session_unavailable" }, 503);
  }
});
