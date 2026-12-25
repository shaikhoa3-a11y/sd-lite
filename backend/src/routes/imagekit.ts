import { Router } from "express";
import type { Request, Response } from "express";
import { getApps, initializeApp, cert } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { createHmac, randomUUID } from "node:crypto";
import { z } from "zod";

const projectId = process.env.FIREBASE_PROJECT_ID || "sd-lite-911b9";
function firebaseAuth() {
  if (!getApps().length) {
    const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    if (!raw) throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON is not configured");
    const serviceAccount = JSON.parse(raw);
    initializeApp({ credential: cert({
      projectId: serviceAccount.project_id || projectId,
      clientEmail: serviceAccount.client_email,
      privateKey: String(serviceAccount.private_key).replace(/\\n/g, "\n"),
    }) });
  }
  return getAuth();
}

const requestSchema = z.object({ purpose: z.enum(["avatar","cover","post","story","message"]).default("post") }).strict();

export const imagekitRouter = Router();

/**
 * Returns short-lived ImageKit upload authentication only after verifying
 * a Firebase Authentication ID token. Never expose the ImageKit private key.
 */
imagekitRouter.post("/auth", async (req: Request, res: Response) => {
  const parsed = requestSchema.safeParse(req.body ?? {});
  if (!parsed.success) {
    res.status(400).json({ error: "invalid_request" });
    return;
  }
  const publicKey = process.env.IMAGEKIT_PUBLIC_KEY;
  const privateKey = process.env.IMAGEKIT_PRIVATE_KEY;
  const endpoint = process.env.IMAGEKIT_URL_ENDPOINT;
  if (!publicKey || !privateKey || !endpoint) {
    res.status(503).json({ error: "media_upload_not_configured" });
    return;
  }

  const authorization = req.header("authorization") || "";
  if (!authorization.startsWith("Bearer ")) {
    res.status(401).json({ error: "missing_firebase_token" });
    return;
  }

  try {
    const decoded = await firebaseAuth().verifyIdToken(authorization.slice(7), true);
    if (!decoded.uid || decoded.aud !== projectId) {
      res.status(401).json({ error: "invalid_firebase_token" });
      return;
    }
    const token = randomUUID();
    const expire = Math.floor(Date.now() / 1000) + 5 * 60;
    const signature = createHmac("sha1", privateKey).update(token + expire).digest("hex");
    res.setHeader("Cache-Control", "no-store");
    res.json({
      token, expire, signature, publicKey, urlEndpoint: endpoint,
      folder: `/zuno/${decoded.uid}/${parsed.data.purpose}`,
      maxFileSize: 20 * 1024 * 1024,
      allowedMimeTypes: ["image/jpeg","image/png","image/webp","image/gif","video/mp4","video/webm"],
    });
  } catch (error) {
    if (error instanceof SyntaxError) {
      res.status(503).json({ error: "firebase_service_account_invalid" });
      return;
    }
    res.status(401).json({ error: "invalid_or_expired_firebase_token" });
  }
});
