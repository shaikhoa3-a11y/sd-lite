import { cert, getApps, initializeApp } from "firebase-admin/app";
import { getAuth, type DecodedIdToken } from "firebase-admin/auth";

const expectedProjectId = process.env.FIREBASE_PROJECT_ID || "sd-lite-911b9";

function firebaseAdminAuth() {
  if (!getApps().length) {
    const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    if (!raw) throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON is not configured");
    const serviceAccount = JSON.parse(raw);
    if (serviceAccount.project_id !== expectedProjectId) {
      throw new Error("Firebase service account project does not match FIREBASE_PROJECT_ID");
    }
    initializeApp({
      credential: cert({
        projectId: serviceAccount.project_id,
        clientEmail: serviceAccount.client_email,
        privateKey: String(serviceAccount.private_key).replace(/\\n/g, "\n"),
      }),
      projectId: expectedProjectId,
    });
  }
  return getAuth();
}

export async function verifyFirebaseIdToken(token: string): Promise<DecodedIdToken> {
  const decoded = await firebaseAdminAuth().verifyIdToken(token, true);
  if (decoded.aud !== expectedProjectId || decoded.iss !== `https://securetoken.google.com/${expectedProjectId}`) {
    throw new Error("Firebase token audience or issuer mismatch");
  }
  if (!decoded.uid || !decoded.email || decoded.email_verified !== true) {
    throw new Error("Firebase account must have a verified email address");
  }
  return decoded;
}
