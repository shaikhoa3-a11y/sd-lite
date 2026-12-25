# ZUNO Final Release Plan

Last verified: 2026-12-25
Development branch: `zuno-final-batch`
Verified development build: GitHub Actions run #103 (ID `51742917533`)
Verified commit: `9a03169b6355bd28a6483ce3e5a293ddf74b8207`
Artifacts: `zuno-debug-apk` and `zuno-release-validation-aab` (the AAB is an unsigned validation build, not a Play-ready signed release)

## Release policy

Do not call a build "final" or "production-ready" until every critical gate below is implemented and tested. A successful Flutter analyze and debug APK build prove compilation only; they do not prove Firebase rules, multi-account behavior, background delivery, data deletion, or Play compliance.

Keep:
- Android application ID: `com.shaikho.sd_lite`
- Firebase project: `sd-lite-911b9`
- Firebase Spark plan only
- Email/password authentication with email verification
- Developer credit: Shaikho | شيخو

Do not enable Blaze, add paid services, change the package ID/project, or commit signing keys/secrets.

## Phase 1 — privacy and authorization (release blocker)

- [ ] Enforce profile visibility in every profile/search/friend/follower lookup. The UI disables the unsupported friends-only option pending complete enforcement.
- [x] Remove the friends-only post choice from active use until it is enforced: the UI now disables it and falls back to supported audiences. Implementing the feature remains deferred.
- [x] Ensure owners can see their own `onlyMe` posts without exposing them to other accounts: feed now merges the public feed with an author-only query; Firestore post reads already restrict non-public posts to their author/admin.
- [ ] Enforce friend-request privacy (`everyone` / `friendsOfFriends`) in writes and rules. The unsupported friends-of-friends option is disabled in the UI for now.
- [ ] Enforce tagging preference in the post flow and rules; test legacy profiles and disabled recipients.
- [x] Enforce active-story expiry in Firestore rules (including direct document reads) and cap new story lifetime at 24 hours. [ ] Define a friends/custom story audience separately.
- [ ] Review conversation creation/member changes and group role changes against unauthorized member injection.
- [ ] Test rules with at least two normal users, a blocked pair, a group owner, a moderator, and an admin.
- [ ] Publish the final reviewed `firestore.rules` once through the project owner's Firebase Console.

## Phase 2 — product completeness

- [ ] Finish and test post create/edit/delete/audience behavior.
- [ ] Finish story create/view/delete and expiry behavior.
- [ ] Test comments, replies, reactions, and notifications.
- [x] Scope initial moderator permission: moderators and the group owner can delete group messages; editing is sender-only and membership/role management remains owner-only. [ ] Decide whether to add member removal, join approvals, and other moderation actions.
- [ ] Verify direct and group chat membership, edits/deletes, delivery/read state, offline behavior, and blocked-user behavior.
- [ ] Make mention labels navigable to profiles and test the maximum selection and recipient preference.
- [ ] Add proper empty/error/loading states and handle Firestore indexes and permission errors.

## Phase 3 — account lifecycle and user data

- [ ] Implement a verified account/data deletion process covering top-level documents and nested subcollections; do not claim deletion until all owned data paths are covered.
- [x] Add the Firebase Authentication password-reset email request flow to the login screen. [ ] Verify email delivery, reset link completion, and error states on a real device.
- [ ] Verify email change/re-authentication flows where supported.
- [ ] Define data retention and support/contact handling.
- [ ] Verify private fields (phone, birthday, alternate email) remain in owner-only documents.

## Phase 4 — media and notifications within Spark constraints

- [ ] Do not use Firebase Storage on Spark or enable Blaze.
- [ ] Choose and security-review a free external media host before enabling image/video uploads; until then, keep media upload unavailable and clearly label URL-only profile media.
- [ ] Keep Firestore in-app notifications as the verified baseline.
- [ ] Configure and test background push only if a free, secure provider path is available without exposing credentials in the client. Otherwise document it as deferred; do not claim FCM is active.
- [ ] Treat presence as lifecycle-based, not a guaranteed heartbeat; verify delivery/read indicators on multiple devices.

## Phase 5 — localization, accessibility, and QA

- [ ] Complete English translations and verify Arabic RTL / English LTR.
- [ ] Run static analysis, widget/unit tests, and Firestore rules tests.
- [ ] Run real-device, multi-account test matrix covering registration, email verification, feed, privacy, stories, interactions, friends, blocks, groups, messages, notifications, reports, admin, logout, and account deletion.
- [ ] Fix all critical/high defects and rerun CI from the exact release commit.

## Phase 6 — production signing and store launch

- [ ] Owner configures a production keystore and passwords in secure GitHub Actions secrets or another secure signing environment; never send or commit them in chat/repository.
- [ ] Add a signed release build path and verify both release APK and Play AAB.
- [ ] Publish a complete public privacy policy and provide a real support contact.
- [ ] Complete Play Console app access, Data safety, content rating, target SDK, screenshots, description, and developer account details.
- [ ] Confirm the public Google Play developer display name in Play Console; in-app credit does not set the store developer name.
- [ ] Install and smoke-test the signed release build before staged rollout.

## Post-build #108 and final-batch follow-up — 2026-12-25

- Android Build #108 (run ID `51770735378`) succeeded on commit `6def52d4f9c43f640d1ee7420aab89287bad9b7e`. Flutter tests, analysis, debug APK, release-mode validation AAB, and both artifact uploads passed. This does not produce a signed production AAB.
- Firestore production rules deployment #8 (run ID `51770375598`) succeeded for `sd-lite-911b9`; do not repeat deployment unless rules change.
- Backend CI #31 (run ID `51770951565`) succeeded. The Express/PostgreSQL backend is not deployed or configured in the Flutter client; `ZUNO_API_BASE_URL` remains empty by default.
- Added `PRIVACY_POLICY_DRAFT.md` with clearly marked publication placeholders. It is not a published privacy policy.
- Added `ACCOUNT_DELETION_IMPLEMENTATION_PLAN.md` with the current Firestore ownership inventory and secure deletion architecture. Deletion remains a release blocker because the client cannot safely perform recursive deletion and the trusted backend is not deployed/connected.
- The signed-release workflow remains manual and requires the owner's valid four signing secrets. The earlier run failed Base64 keystore validation; no successful signed APK/AAB has been verified. Do not create or replace the upload key without the owner's explicit decision.
- Remaining owner/external gates: bootstrap the first `admins/{uid}` Super Admin document in Firebase Console; configure and run signed release workflow; provide legal operator/contact/age policy and publish the reviewed privacy policy; deploy a trusted Spark-compatible deletion service; complete Play Console disclosures and real-device/multi-account QA.
- Keep Firebase Spark, project `sd-lite-911b9`, and package `com.shaikho.sd_lite`. Media upload and background push remain deferred.

## Current verified status

- [x] Password-reset request UI and Firebase Auth call added on `zuno-final-batch`; delivery and completion remain untested.

- [x] Development branch #70 compiled successfully; Flutter analyze, debug APK build, and artifact upload succeeded.
- [ ] Rebuild and verify the current post-#71 feed/privacy UI corrections.
- [x] Post mention picker and Firestore in-app mention notifications are present in the development branch.
- [x] Initial owner/member role metadata and owner-managed moderator assignment are present.
- [ ] This is not a final release: current artifact is a debug APK.
- [ ] Privacy settings are not fully enforced end-to-end.
- [ ] Firebase Storage/media uploads and FCM background push are not configured.
- [ ] Account/data deletion and full localization are not verified.
- [ ] Production signing, Play listing, and real-device multi-account QA are not complete.

**Release decision: NOT READY for public launch.**

## Latest security follow-up (2026-12-25)
- Conversation creation now has a field allowlist and validates direct chats separately from groups. Group creator identity and owner role must match the authenticated creator; direct chats cannot carry group metadata.
- Emulator tests were added for valid and forged conversation creation cases. Firestore Rules CI runs #31 and #32 both passed. The broader query/multi-account matrix and manual review/publication are still required.
- Backend TypeScript compile CI now runs on `zuno-final-batch`; the first branch run passed.

- A manual signed-AAB workflow is prepared and documented in `android/docs/RELEASE_SIGNING.md`. It requires the owner to configure a private upload keystore through four GitHub Actions secrets. The workflow has not yet been run; no signed release artifact exists.

## Latest requested interface batch (2026-12-25)
- Added a branded first-entry/welcome screen before the login/register screen.
- Added a tappable profile avatar and display name at the far right of the home app bar; it opens the account profile tab.
- Added a central Settings screen with account, privacy/security, blocked users, support, app information, and sign-out sections.
- Added password change using Firebase Authentication re-authentication with the current password; password reset remains available from login.
- Added an opt-in Professional Mode preference and a creator dashboard with live post, follower, and reaction counts. These are basic in-app metrics, not monetization or ad-reach analytics.
- These UI changes are committed to `zuno-final-batch`; automated CI and device verification are still required. This does not close the outstanding privacy/rules, account deletion, media/push, localization, legal, signing, or Play Console release gates.


## Android build #103 verification — 2026-12-25
- GitHub Actions run #103 (ID `51742917533`) completed with conclusion `success` on commit `9a03169b6355bd28a6483ce3e5a293ddf74b8207`.
- Flutter dependency resolution, unit/widget tests, Dart/Flutter analysis, debug APK build, release-mode AAB validation build, and both artifact uploads all succeeded.
- Uploaded artifacts: `zuno-debug-apk` (artifact ID `17832109648`) and `zuno-release-validation-aab` (artifact ID `17832975349`). Both artifacts are temporary GitHub Actions outputs; the AAB is not a signed production bundle.
- Firestore Rules CI runs #31 and #32 remain the latest verified rules-emulator runs (both successful, 23 tests reported). Comparing their latest tested commit to the Android #103 commit shows no subsequent changes to `firestore.rules` or `firestore.rules.test.mjs`; this does not constitute a full multi-account/device test or Firebase deployment.
- The build confirms compilation and the repository's current automated Flutter tests only. It does not prove Firebase rules publication, owner bootstrap, real-device behavior, data deletion, media/push delivery, production signing, or Play compliance.
- Release decision remains **NOT READY for public launch** until the remaining release gates below are closed.


## Production signing diagnostic — 2026-12-25
- Inspected signed-release workflow run #2 (ID `51741019058`). The secret-presence validation passed, but decoding `ANDROID_KEYSTORE_BASE64` failed with `base64: invalid input`; Gradle signing, tests, signed AAB build, and artifact upload were skipped. The workflow cleaned up temporary signing files.
- This indicates the keystore Base64 secret is malformed, truncated, or contains unsupported characters/formatting; it does not establish that the alias/password values are correct. Do not paste any secret or keystore into chat. The owner must re-encode the original `.jks` file as one uninterrupted Base64 string and replace the GitHub secret, then rerun the signed-release workflow.


## Owner audit history implementation — 2026-12-25
- Added `android/lib/admin_audit_page.dart`, an owner-facing read-only screen showing the latest 100 administrative audit events, and linked it from the Super Admin dashboard.
- Added a Firestore Emulator test covering owner-only audit reads, append-only records, actor binding, and rejection of ordinary-user forged events.
- The new UI and test are committed to `zuno-final-batch`; Android build #105 and Firestore Rules CI must pass before treating this addition as verified.
- The screen relies on the existing `adminAudit` rules. It does not publish rules or create the first `admins/{uid}` owner document.


## Firebase-to-backend connection batch — 2026-12-25

- Added PostgreSQL `firebase_uid` mapping migration (`005_firebase_identity.sql`) while retaining existing UUID primary keys and relationships.
- Added Firebase Admin token verification with revoked-token checks and strict project/audience/issuer validation.
- Added `POST /api/auth/session` to create/link the server-side user record from a verified Firebase identity; protected API middleware now resolves the current role and status from PostgreSQL after verifying the Firebase ID token.
- Added Flutter API session client and a sign-in hook that synchronizes the backend session only when `ZUNO_API_BASE_URL` is configured. The app's default API URL remains empty until a real HTTPS deployment URL is available.
- Added Firebase UID mapping to the Supabase SQL bootstrap script and documented hosted PostgreSQL TLS configuration.
- Replaced the previous Render Blueprint's paid web/database plans with a free-only web API service. No Render Postgres database is declared; the plan is to use a separate Supabase Free PostgreSQL project.
- Backend CI run #40 (commit `9482fe9`) completed successfully. Android build run #51772079243 was pending at the last check; run #51772012804 remained in progress. Verify the final Android workflow result before treating the client integration as tested.
- Render Blueprint `exs-dcn4god9fdbs73cr4950` was created, but its initial plan failed with `need_payment_info`; no service or database was provisioned and no paid resource was created.
- Remaining external prerequisites: create a Supabase Free project and run `backend/database/supabase_setup.sql`; configure the Supabase Session Pooler connection string and Firebase service-account JSON directly in Render's Environment settings; resolve Render's payment-information gate without selecting a paid plan; then deploy and verify `/health` and authenticated `/api/auth/session`.
- Do not use Render Free Postgres for user data: its current free databases expire after 30 days. Supabase Free currently provides 500 MB Postgres but may pause projects after a week of low activity. Render Free web services sleep after 15 minutes without inbound traffic.
- This integration currently establishes identity and API authorization. Flutter social features still primarily use Firestore; full migration of feed, posts, comments, reports, media, and admin workflows to the backend remains a separate staged task.


## Update: Supabase Free Edge session integration (2026-12-25)
- Reused the existing Supabase project `txximsjxldrnepsfomur`.
- Created the initial nine backend tables; deployed `zuno-session` Edge Function (ACTIVE v1) for Firebase ID token validation and backend identity sync.
- Enabled RLS on all nine backend tables and revoked direct PUBLIC/anon/authenticated table and sequence privileges. Verified those public roles cannot SELECT the tables.
- Added repeatable migration `006_lock_down_public_tables.sql` to the backend migration runner and consolidated Supabase setup SQL.
- Android now defaults to the Supabase Edge Function endpoint and calls `/zuno-session` after Firebase login. This is not a full migration of the social API; social data remains Firestore-driven.
- Live authenticated function call has not been exercised with a real Firebase account in this environment. Do not claim end-to-end production readiness yet.
- Render's direct free-service creation was rejected with HTTP 402 requesting payment information; no service was created and no paid resource was provisioned.
- Outstanding release gates: verify current CI on latest branch head; authenticated Edge Function integration test; migrate/verify remaining backend routes if required; complete account deletion and privacy policy; establish Super Admin owner record; configure a valid Android upload keystore and produce a signed, verified AAB/APK; complete device testing and Play Console review.


- Latest Edge Function CI smoke test (run `51773676898`) passed: Deno type-check succeeded; live GET health returned `{"ok":true,"database":"reachable"}`; POST without a Firebase token returned HTTP 401 with `missing_firebase_token`. This verifies deployed function reachability, server-side database credentials, and rejection of unauthenticated requests; a real Firebase-user token flow still requires an authenticated app test.
