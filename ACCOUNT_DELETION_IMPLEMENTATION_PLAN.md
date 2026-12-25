# ZUNO account deletion and retention implementation plan

**Status: release blocker — not implemented.** This is an engineering inventory and design plan, not a claim that deletion is available.

## Current architecture facts

- The Android client signs users in with Firebase Authentication and writes application data directly to Cloud Firestore.
- The Flutter client has a configured HTTPS Supabase Edge Function URL and calls `zuno-session` after Firebase sign-in to synchronize a server-side profile. This call is best-effort and does not gate app access.
- The `zuno-session` function verifies Firebase ID tokens and uses a server-only Supabase key. The Express/PostgreSQL backend remains a separate foundation and is not deployed or wired into the Android client.
- Supabase currently contains nine public tables with RLS enabled. A live privilege check confirmed that neither `anon` nor `authenticated` has table `SELECT` privileges; `service_role` does. The absence of RLS policies is therefore an intentional deny-by-default posture for this server-only schema, not evidence that the Android client can use these tables.
- Firestore rules intentionally deny client deletion of the user's `users/{uid}` and `publicProfiles/{uid}` documents, reports, support tickets, and conversation parent documents.
- Firebase Storage is not configured. Profile and cover images are HTTPS URL fields.

## Firestore data inventory to cover

A trusted deletion workflow must discover and process all documents owned by the target UID, not merely delete the root profile:

- Identity/profile: Firebase Authentication user; `users/{uid}`; `publicProfiles/{uid}`.
- Authored content: `posts` where `authorId == uid`, including each post's `likes`, `reactions`, `shares`, `comments`, and nested comment `reactions` and `replies`.
- Stories: `stories` where `authorId == uid`.
- Social graph: outgoing/incoming `friendRequests`, `friendships`, `follows`, and `blocks` where the UID appears in the corresponding fields or deterministic document ID.
- Notifications: `notifications` where `recipientId == uid`; separately assess notifications authored by the user.
- Conversations: `conversations` containing the UID in `memberIds`, and their nested `messages`. Messages may be shared records visible to other members; deletion must follow a documented policy (for example, remove or anonymize the sender's content without corrupting the conversation for remaining members).
- Reports and support: `reports` where `reporterId == uid` or the user is the target; `supportTickets` where `userId == uid`. Preserve only records that must be retained for a documented legal/safety purpose, minimize identifying fields, and restrict access.
- Administration: `admins/{uid}` and `adminAudit` references. A super-admin or administrator account must not be deleted through the ordinary user flow; require a separate owner-controlled transfer/removal procedure and preserve necessary audit integrity.

The list above must be checked against the full application source and Firestore data before implementation. Firestore subcollections are not automatically removed when a parent document is deleted.

## Required safe implementation

1. Build a server-side deletion endpoint using a trusted Firebase Admin SDK identity. It must verify a fresh Firebase ID token, require recent reauthentication or a one-time confirmation challenge, rate-limit requests, and reject deletion of protected admin/owner accounts unless an explicit owner workflow has been completed.
2. Use server-side paginated collection-group queries and deterministic ownership checks. Make the operation resumable and idempotent; record progress without retaining unnecessary personal data.
3. Define how shared messages, reports, support tickets, and audit records are handled before deleting them. Do not erase evidence required for a legitimate safety/legal purpose without a documented retention basis.
4. Delete all owned Firestore documents and nested subcollections, then delete the Firebase Authentication account only after the data cleanup reaches a verified terminal state. Handle partial failure and retries safely.
5. Add a deletion-request status screen and clear user confirmation in the app only after the server endpoint is deployed and tested.
6. Add automated tests for every collection and nested path, plus integration tests using disposable Firebase Auth users and Firestore data.
7. Publish the deletion request URL and retention summary in the privacy policy and Google Play Data safety/app account deletion declarations.

## Why this cannot be safely completed from the current client

The current Firestore rules explicitly deny several required delete operations, and the app has no configured trusted backend endpoint. Giving the Android client broader delete permissions would let users delete or tamper with records they do not own and would still not provide reliable recursive subcollection cleanup. The backend source currently uses a separate PostgreSQL user model; deploying it without a verified Firebase-token integration, Firebase Admin authorization, service configuration, and Spark-compatible hosting would not solve the problem.

## External requirements

- A trusted HTTPS backend must be deployed and connected. Keep Firebase on Spark; do not enable Blaze or assume Cloud Functions are available.
- Configure service credentials only in the backend's secret manager, never in the Android app or repository.
- Decide and publish the operator's legal identity, privacy contact, age policy, and retention periods.
- Complete real-device deletion tests before release.
