# ZUNO Release Readiness

## Current verified status — 2026-12-25

- Android build #118 (run ID `51779796906`) was triggered by the version bump to `0.1.1+2` on commit `ec6dd417f8629e50799f2728035febfe53a7f6a5`; it is queued at the time of this update. Do not call it a successful build until its jobs and artifacts are verified.
- The latest previously completed Android build #117 succeeded on older commit `b0f7eb6cd6b0ecce51f38257c58ad3a60dff86bc`; its APK is a debug artifact and its validation AAB is unsigned, not Play-ready.
- First-owner bootstrap workflow #1 (run ID `51778484832`) completed successfully on `main`; it verified the supplied Firebase Auth UID and created the protected Super Admin membership. The app must still be tested with that exact Firebase account on the newly built APK.
- Firestore production rules deployment #9 (run ID `51774669135`) completed successfully for Firebase project `sd-lite-911b9`, using the tested development-branch rules source. Firestore Rules Tests #34 (run ID `51774359032`) also passed.
- Supabase Edge Function CI #5 (run ID `51773676898`) passed. Only the `zuno-session` token/session synchronization function is deployed; this does not mean the full social or admin backend has migrated.
- Supabase project `txximsjxldrnepsfomur` has nine RLS-enabled tables and nine supporting foreign-key indexes; prior security/health checks found no warning-or-higher issues.
- Remaining release blockers: signed production APK/AAB using a secure, valid keystore and verified repository secrets; full account deletion with trusted recursive cleanup; publication of the completed privacy policy and Google Play Data safety/account-deletion disclosures; real-device and multi-account end-to-end/security QA; and confirmation that the Super Admin UI appears and works in the new build.
- The previously exposed upload keystore material must not be reused for a production signing key. No signing secrets are changed or presumed valid by this update.
- Branches `main` and `zuno-final-batch` remain divergent. Do not merge blindly; reconcile and test before making the development branch the production default.
- Keep Firebase Spark, Firebase project `sd-lite-911b9`, Supabase project `txximsjxldrnepsfomur`, and Android package `com.shaikho.sd_lite`. No paid services were created.

Last reviewed: 2026-12-25

## Verified status update — 2026-12-25 (post-build #108)

- Android Build #108 (run ID `51770735378`) completed successfully on commit `6def52d4f9c43f640d1ee7420aab89287bad9b7e`: Flutter unit/widget tests, Dart analysis, debug APK, release-mode validation AAB, and artifact uploads all succeeded. Artifacts are `zuno-debug-apk` and `zuno-release-validation-aab`; the AAB is not signed and is not a Play-ready release.
- Backend CI #31 (run ID `51770951565`) succeeded, including TypeScript compilation. The backend remains a separate, undeployed service and is not wired to the Flutter client (`ZUNO_API_BASE_URL` defaults to empty).
- Firestore production rules deployment succeeded in run #8 (ID `51770375598`) for Firebase project `sd-lite-911b9`.
- Added `PRIVACY_POLICY_DRAFT.md` as a non-publishable draft with explicit placeholders for the operator identity, contact, age policy, effective date, and public URL. It does not satisfy the published-policy requirement.
- Added `ACCOUNT_DELETION_IMPLEMENTATION_PLAN.md` documenting the Firestore/Auth data inventory and safe server-side deletion requirements. Account deletion is still not implemented; the current client rules intentionally deny several necessary deletes, and the separate backend is not deployed or connected.
- Remaining external/critical gates: owner bootstrap in Firebase Console; correct signing keystore/secrets and successful signed release workflow; trusted Spark-compatible HTTPS deletion backend and verified recursive cleanup; completion/publication of privacy policy and Play disclosures; real-device and multi-account QA.
- Keep Firebase Spark, project `sd-lite-911b9`, and Android application ID `com.shaikho.sd_lite`. Do not enable Blaze or claim media upload/background push is active.

## Verified status update — 2026-12-25 (latest batch)

- Firestore production rules deployment succeeded in GitHub Actions run #8 (ID `51770375598`) targeting Firebase project `sd-lite-911b9`; the workflow reran the emulator authorization suite before publishing rules. This supersedes older notes above that said the rules were still awaiting publication. It does not provision the first `admins/{uid}` owner document.
- Android build runs #106 (ID `51768906880`) and #107 (ID `51768943073`) completed successfully. Unit/widget tests, analysis, debug APK, and release-mode validation AAB passed/uploaded. These are not signed production artifacts.
- The signed-release workflow has been hardened to validate Base64 input and verify the keystore password/alias with `keytool` before Gradle builds. It still requires the owner's correct four signing secrets and a successful manual workflow run; no signed APK/AAB has been verified yet.
- Backend authorization now checks the live PostgreSQL account status, verified-email state, and current role on every authenticated API request, so suspensions and role changes do not wait for an existing JWT to expire. Backend CI run #31 (ID `51770951565`) completed successfully, including TypeScript compilation.
- Latest remaining launch blockers: first-owner bootstrap in Firebase Console; correct production signing secrets and successful signed release; account/data deletion and retention design; published privacy policy and Play disclosures; real-device and multi-account end-to-end/security testing. Media upload and background push remain deferred; do not enable Firebase Blaze or claim these features are active.
- Keep Firebase Spark, project `sd-lite-911b9`, and Android application ID `com.shaikho.sd_lite`.

Last reviewed: 2026-12-25

## Consolidated administration and safety batch
- CI build **#91 passed**: the Super Admin-only management entry is connected to the admin dashboard.
- Added an admin user-management screen with UID/name search, suspension and reactivation actions, mandatory suspension reason, and an append-only audit event for each action.
- Admins can read user documents for moderation/support; ordinary users remain limited to their own private account document.
- Firestore rules prevent users from changing their own moderation fields, prevent admins from suspending any account that has an admin membership, and deny suspended accounts access to application collections while retaining read access to their own status document.
- The app checks suspension at session restoration and login, and listens for live suspension changes during an active session.
- Group moderators can manage regular group membership; only the group owner can rename the group or grant/revoke moderator roles. Moderators cannot remove the owner or other moderators through the UI.
- These Firestore rules are committed to this branch but are **not published automatically**. Emulator CI run #5 passed; later expanded regression runs are validating blocked-pair and profile-field enforcement. This does not replace the full multi-role/query matrix or production verification.
- Android CI build **#94 passed** on 2026-12-25 (Flutter tests, static analysis, debug APK build, and artifact upload). This confirms compilation and the current basic Dart tests only; it does not execute Firestore Rules tests or validate Firebase Console deployment.
- User management currently loads up to 300 account documents in one view; it is not a full paginated user directory.

## Latest development batch (branch: `zuno-final-batch`)
- Fixed the malformed literal newline that caused the previous Flutter analyzer failure.
- Added a post mention picker and in-app mention notification flow.
- Updated the feed to merge public posts with the signed-in author's own posts, so `onlyMe` posts are visible to their owner.
- Disabled profile-friends, friends-only post, and friends-of-friends request options in the UI until their authorization/query enforcement is implemented; unsupported choices now fall back to the safe public/everyone defaults.
- Added owner/member role metadata and owner-managed moderator assignment for group conversations.
- Updated Firestore rules to permit owner-managed role metadata changes and to reject mention notifications when the recipient has explicitly disabled tagging.
- CI build **#83 passed** on 2026-12-25 (unit/widget tests, Flutter analysis, debug APK build, and artifact upload all succeeded). The artifact is `zuno-debug-apk` (82,300,104 bytes; SHA-256 `bb2d35661bf995a5be7844d455982de0e47a2fe3b5051eaafb734cca1c8f2f83`); it is a debug build, not a signed production release.
- Friend removal now deletes the friendship and both possible stale friend-request documents in one Firestore batch, avoiding a partially cleaned state if one sequential operation fails. This code change is being validated in the next CI run.
- These changes remain on `zuno-final-batch` and are not yet merged into `main`. The latest Firestore rules on this branch have not been confirmed as published in Firebase Console. Do not treat the branch as launch-ready until the rules are reviewed/published by the project owner and multi-account security tests pass.

This checklist distinguishes code already present from launch blockers that require external setup or real-device verification. A successful debug build is not a production release.

## Latest support-center batch
- CI build **#88 passed** on 2026-12-25 (unit/widget tests, Flutter analysis, debug APK build, and artifact upload). It validates the support-ticket visibility correction. Build #87 also passed. Both artifacts are debug APKs, not signed production releases.
- Added an in-app Support Center where signed-in users can submit technical/account issues or suggestions and track their ticket status.
- Added an admin dashboard section for reviewing support tickets across statuses. The next code change adds an editable admin reply field, saves replies to `adminReply`, and supports open/in-progress/resolved/closed status transitions; this change is awaiting CI validation.
- Added Firestore rules so users can create/read only their own support tickets while admins can review and update ticket status/replies. The new rules are committed to `zuno-final-batch` but still require review and publication in Firebase Console before this feature is enabled for production.
- CI build **#88 passed** and validated the follow-up dashboard visibility correction. The admin-reply workflow is a subsequent commit and requires its own CI validation. All current CI APKs remain debug builds, not signed releases.
- The existing `admins/{uid}` membership gate remains provisioned only through a trusted owner action in Firebase Console. A first-owner account must be explicitly provisioned there; no client-side self-promotion is allowed.

## Confirmed project constraints
- Android application package: `com.shaikho.sd_lite`
- Firebase project: `sd-lite-911b9`
- Firebase plan: Spark only. Do not enable Blaze, billing, or paid services.
- Authentication: email/password with email verification.
- Developer identity in the app: **Shaikho | شيخو**.
- Do not change the Firebase project or Android package name.

## Implemented in the current source
- Expanded profile presentation: cover/avatar image URLs, bio below the display name, selectable hobby chips, and live friend/follower/following counters.
- Added an in-app privacy settings screen for profile visibility preference, default post audience preference, friend-request preference, and tagging preference. These settings are currently stored as preferences; enforcement for friends-only profile/post visibility and tagging still requires the corresponding query, mention, and Firestore-rule work before those controls can be represented as fully enforced privacy features.
- Arabic-first social app with text posts, stories, comments/replies, reactions, friend/follow flows, direct/group conversations, blocking/reporting, admin dashboard UI, and Firestore in-app notifications.
- Added a password-reset email request action to the login screen using Firebase Authentication. This is implemented in source but still requires a real-device/email-delivery test.
- Developer credit on the app loading screen and login screen.
- An in-app About page with developer attribution and a preliminary privacy notice.

## Launch blockers — must be completed before public release

### Critical: privacy and Firestore rules
- The repository source separates public profile fields into `publicProfiles/{userId}`. `users/{userId}` remains private to its owner and authorized admins for moderation/support; phone, birthday, and alternate email remain in that private document.
- People, friends, followers, blocked-user, search, messaging, and group-member lookups were migrated to `publicProfiles`.
- An earlier rules version was published by the project owner. The current consolidated rules changes in this branch have not yet been confirmed as published; review and publish this exact latest rules file before installing the matching build.
- Existing users are mirrored to `publicProfiles` when they next open the updated app. Users who have not opened it yet may not appear in people/search lists until they sign in and their public profile is created.
- Verify every query and test with at least two ordinary accounts before public launch.
- Stories remain visible to signed-in users while active, but Firestore now rejects direct reads after expiry and limits newly created stories to a maximum 24-hour lifetime. A separate audience/friends-only model is still deferred.
- Admin membership must be provisioned by the project owner in Firebase Console. Client-side admin self-promotion must remain impossible.
- Test access rules with at least two normal accounts, one blocked pair, and an admin account before release.

### Newly added profile fields
- Avatar and cover currently accept direct public HTTPS image URLs. Device-gallery upload is not implemented because Firebase Storage is unavailable on Spark and no external media provider is configured.
- Hobby selection is now a predefined multi-select list. Friend/follower/following counts are live Firestore query counts.
- Privacy preferences are saved. Profile visibility is deliberately restricted to public in both the current UI and Firestore rules; friends-only profiles, friends-only posts, and friends-of-friends requests remain disabled until their authorization and query enforcement are implemented. The rules reject unsupported private profile values.
- Group creation stores owner/member roles. The owner can assign or revoke moderator roles and rename the group. Moderators can manage regular group membership and remove group messages; they cannot change roles or rename the group. Message editing remains sender-only. Join approvals and broader moderation controls remain unimplemented.
- Post composer now includes a picker for up to 10 public profiles that allow tagging, stores mention IDs/names on the post, and sends Firestore in-app mention notifications. This is a first implementation; test with multiple accounts and verify the target profile's `allowTagging` setting. Mention names are displayed as labels, not yet navigable profile links.
### Media and notifications
- Firebase Storage is not available to this project on Spark. Do not enable Blaze to work around it.
- No external media provider has been connected or security-reviewed. Images/video for posts, stories, messages, avatars, and covers are therefore not launch-ready.
- FCM background push notifications and notification sounds are not configured or verified. Current notifications are Firestore in-app notifications only.
- Do not embed provider secrets or service-account credentials in the Android client.

### Product completeness and testing
- The current interface is Arabic-first; complete English translations and RTL/LTR verification are still required before claiming bilingual support.
- Presence is lifecycle-based and is not a guaranteed real-time heartbeat.
- Delivery/read indicators are Firestore state indicators and need multi-device/offline testing.
- CI now runs the repository's unit/widget tests, static analysis, and a debug APK build. The current tests cover basic relative-time formatting and reaction-ID invariants only; they do not provide a full functional/security test suite.
- Test registration, email verification, password reset, feed privacy, edits/deletes, comments/replies/reactions, friend requests, blocks, group membership, messages, notifications, reports, and admin actions on real devices.

### Legal and store release
- Publish a complete privacy policy at a public URL and provide a real support/contact address.
- Define and implement account/data deletion and data-retention procedures.
- Complete Google Play Data safety, content rating, app access, target SDK, store listing, screenshots, and developer account details.
- The public developer display name on Google Play is controlled by the Play Console developer account, not by the in-app credit.
- Configure a production signing key securely in GitHub Actions secrets or the chosen secure build environment. Never commit the keystore or passwords.
- Build, install, and verify a signed release APK/AAB. The existing CI artifact is a debug APK and is not suitable as the Play Store production artifact.

## Current release decision
**Not ready for public launch yet.** The developer attribution has been added in-app, but the privacy exposure, media/push configuration, localization, legal requirements, production signing, and end-to-end tests remain open. Keep Firebase on Spark and do not represent a debug APK as a production release.

## Super Admin security foundation (new)
- Added a protected `super_admin` role check and a Super Admin-only admin-membership page. The first owner account must still be bootstrapped manually by the project owner in Firebase Console.
- Existing admin memberships remain recognized for compatibility; only a super admin can list/manage admin membership documents. Client-side self-promotion is denied, and super-admin documents cannot be demoted or deleted through client rules.
- Added admin user suspension/reactivation with audit events. Admin accounts are protected from being suspended through this UI/rules path. Suspended users are denied access to app collections by Firestore rules.
- Added append-only `adminAudit` rules for admin membership and user status actions. These changes still require multi-account Firestore Rules tests and review.
- The complete current ruleset is committed to `zuno-final-batch` but is NOT automatically published to Firebase. Review and publish it in Firebase Console only after the full ruleset is tested. Do not treat this as a production-ready moderation system until that verification is complete.


## Current CI confirmation
- Latest workflow run checked: **#94 — success** (commit `959b08723f194c244f082a8e7cd24df048a9c9ef`). It ran Flutter unit/widget tests, Dart analysis, and produced a debug APK artifact.
- The run does not prove that Firestore rules compile/deploy, that Firebase queries satisfy rules, or that multi-account authorization behaves correctly. Those checks remain release gates.
- No newer workflow run was present when this checklist was refreshed.
- The first `admins/{uid}` owner document remains a manual Firebase Console bootstrap. Do not install a matching app build before the exact rules and app version have been reviewed together.


## Consolidated follow-up security work (2026-12-25)
- Extended Firestore authorization to prevent accepting a pending friend request after either participant has blocked the other.
- Extended friendship creation rules to reject a friendship for a blocked pair, including stale accepted-request records.
- Restricted public profile documents to the explicitly supported public visibility mode; private contact fields such as email and phone are rejected by the public-profile allowlist.
- Added emulator regression tests for these cases. Run #5 passed before these additions; follow-up Firestore Rules CI runs #6–#8 were started by the commits and must be checked for final conclusions before treating this follow-up as validated.
- No production Firestore rules deployment was performed. The first owner bootstrap, manual rules publication, end-to-end multi-account checks, account deletion, media upload, background push, production signing, and store submission remain external or unfinished release gates.


## Additional authorization hardening batch (2026-12-25)
- Comment and reply creation now allow only the supported author/body/timestamp fields; authorship and metadata cannot be rewritten because comment/reply editing is not exposed in the client.
- Message receipt updates now require the authenticated recipient to append only their own read/delivery receipt, without removing existing recipients or changing another user's receipt.
- Block, report, and notification creation now use explicit field allowlists and server timestamps. Notifications between a blocked pair are rejected, and mention notifications still honor the recipient's tagging preference.
- Emulator regression tests were added for forged authorship, receipt tampering, forged reports/blocks/notifications, extra fields, and notifications to blocked users.
- These latest rules and tests are committed to `zuno-final-batch`; their CI runs must complete successfully before this batch is considered validated. Production Firebase rules have not been deployed.
- Account deletion remains unimplemented. A safe implementation requires a trusted server-side deletion/cascade process for nested subcollections and Firebase Authentication; do not emulate this with a client-side delete of the user document.


## Consolidated follow-up batch — 2026-12-25 (after Android build #95)
- Android CI build **#95 passed** on commit `dd6b186284527fb8aaa6fa1b681909819a9f9b46`. Flutter unit/widget tests, Dart analysis, debug APK generation, and artifact upload all succeeded. Artifact: `zuno-debug-apk`; this is still a debug build, not a signed release.
- Hardened conversation creation rules to use an explicit field allowlist and separate valid direct-chat and group-chat schemas. Direct chats must contain exactly two members and cannot set group-owner metadata. Group creation must set the authenticated creator as `createdBy` and `owner`, with member-name/role map keys limited to the declared members.
- Added emulator regression tests for valid direct/group creation, extra-field injection, oversized direct-chat membership, forged group creator, and missing group-role entries.
- Firestore Rules CI runs **#31** (`51716075968`) and **#32** (`51716094662`) both completed successfully; the test process reported **23 passing Firestore Emulator tests**, including the new conversation cases.
- Updated backend CI to run on `zuno-final-batch` as well as `main`; backend compile check **run 51716111868 passed**.
- The remaining release blockers are unchanged: complete multi-account/query matrix, review and manual publication of the exact rules file, secure account/data deletion, external media provider decision, push-notification path, full real-device QA/localization, production signing and AAB, and Play Console/legal setup. No production rules were deployed and no paid Firebase plan was enabled.

- Added a manual signed-AAB GitHub Actions workflow. It requires four owner-managed repository secrets and refuses to build if any are missing; temporary signing files are removed after the build. Setup instructions are in `android/docs/RELEASE_SIGNING.md`. The workflow has not been executed because the signing secrets are not configured.

## Latest requested interface batch (2026-12-25)
- Added a welcome/entry screen, profile avatar+name shortcut at the far right of the home app bar, central Settings screen, password-change flow with re-authentication, and opt-in Professional Mode with basic creator metrics.
- Committed on `zuno-final-batch`; CI validation and real-device testing remain pending. The professional dashboard currently reports available post/follower/reaction totals only; it does not provide monetization, reach, or ad analytics.
- These additions do not change the release decision: ZUNO is not yet approved for public launch.


## Verified Android build #103 — 2026-12-25
- Run #103 (ID `51742917533`) passed on commit `9a03169b6355bd28a6483ce3e5a293ddf74b8207`.
- Unit/widget tests, Flutter analysis, debug APK generation, release-mode AAB validation, and artifact uploads all succeeded.
- Artifacts: `zuno-debug-apk` (ID `17832109648`) and `zuno-release-validation-aab` (ID `17832975349`). The validation AAB is not signed for production distribution.
- Firestore Rules CI #31 and #32 both passed (23 emulator tests reported). The rules and test files have not changed since the #32 tested commit, but the current rules still require owner review/publication in Firebase Console and broader multi-account verification.
- This build is a successful development/validation build, not a production release. Signed release, account deletion, external media, background push, complete localization, legal/store requirements, and real-device end-to-end QA remain open.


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
- Confirmed the existing Supabase project `txximsjxldrnepsfomur`; no replacement project was created.
- Created the initial nine backend tables and applied `zuno_initial_schema`.
- Applied `lock_down_public_tables`: RLS is enabled on all nine tables and direct table/sequence privileges are revoked from PUBLIC, anon, and authenticated. Verified anon/authenticated cannot SELECT; the trusted server secret role remains the intended access path.
- Added repeatable backend migration `006_lock_down_public_tables.sql` and included it in `migrate.ts` and `supabase_setup.sql`.
- Deployed Supabase Edge Function `zuno-session` (ACTIVE, version 1). It validates Firebase ID tokens against Google's JWKS, checks project issuer/audience and verified email, then creates/links the backend identity using server-side Supabase secret keys.
- Configured Android's default API base to the existing Supabase Edge Functions URL and changed session sync to `/zuno-session`. The app now requires successful session sync before completing sign-in.
- The Edge Function is deployed, but a live authenticated request has not yet been verified in this environment. No Firebase user's real token was used for an end-to-end test.
- Render direct service creation returned HTTP 402 requiring payment information; no Render service was created and no paid resource was provisioned.
- The Edge Function currently provides Firebase session synchronization only. Feed, posts, comments, reports, media, and admin backend endpoints remain in the existing Express code and are not yet migrated to Edge Functions. Flutter's existing social functionality remains Firestore-based.
- Latest Android and backend CI runs must be checked after these commits. Signed release remains blocked until valid keystore secrets are configured; do not treat unsigned validation AAB as Play-ready.


- Latest Edge Function CI smoke test (run `51773676898`) passed: Deno type-check succeeded; live GET health returned `{"ok":true,"database":"reachable"}`; POST without a Firebase token returned HTTP 401 with `missing_firebase_token`. This verifies deployed function reachability, server-side database credentials, and rejection of unauthenticated requests; a real Firebase-user token flow still requires an authenticated app test.


## Verified Firestore production deployment — 2026-12-25
- Deploy workflow #9 (run ID `51774669135`) completed successfully on `main` using the tested rules source from `zuno-final-batch` and confirmed Firebase project `sd-lite-911b9`.
- Verified every deployment job step succeeded: target verification, tested-source checkout, dependency installation, Firestore Emulator authorization tests, Firebase CLI authentication, actual Firestore rules deployment, and temporary-credential cleanup.
- This supersedes prior checklist statements that the current development-branch rules were awaiting production publication. The rules deployment is confirmed; it does not create the first `admins/{uid}` Super Admin membership document or complete end-to-end app QA.


## Owner bootstrap preparation — 2026-12-25
- Added `OWNER_BOOTSTRAP.md` with the exact safe first-owner procedure for Firebase project `sd-lite-911b9`, including the required verified Firebase Authentication UID, Firestore document fields, and post-bootstrap privilege checks.
- Commit: `0d4b9a71342bea480a4c69ad822693f6b7daa83d`.
- This is preparation/documentation only. No `admins/{uid}` owner document was created because no Firebase Authentication UID for the intended owner account is available in the connected project context. The previously shared Firebase service-account email is a service identity, not a human Firebase Authentication UID.
- The deployed Firestore rules remain protected against client self-promotion. Do not weaken them to bypass the missing owner UID.
- Account deletion remains unimplemented: no trusted Spark-compatible deletion endpoint with Firebase Auth Admin privileges is deployed. The current Supabase Edge Function is session sync only. Do not expose client-side delete permissions or represent a request record as completed deletion.
- Signed Play release remains blocked by invalid/unverified signing secrets and the absence of a successful signed-release workflow run. Do not reuse any keystore material that was pasted into chat.


## Automated first-owner bootstrap workflow — 2026-12-25
- Added `.github/workflows/bootstrap-zuno-owner.yml` on `zuno-final-batch`. It is manually triggered, restricted to GitHub actor `shaikhoa3-a11y`, requires explicit project confirmation and an owner Firebase UID, verifies the account exists, is enabled, and has a verified email, and creates/verifies only the matching `admins/{uid}` document with role `super_admin`.
- It refuses to overwrite an existing ordinary admin membership and uses the existing `FIREBASE_SERVICE_ACCOUNT_JSON` repository secret; it never prints service-account contents or the owner's email.
- Workflow commit: `80ef7de806d78ea3462f679277802f8949c0bbbd`.
- This workflow has not been run. GitHub connected actions in this environment cannot dispatch `workflow_dispatch`, and the owner's Firebase Auth UID has not been supplied. Do not claim the owner is provisioned until the workflow succeeds and the owner-only screens are verified.


## UI repair batch — 2026-12-25 (latest source)
- Updated android/lib/main.dart on zuno-final-batch with explicit post-write verification and actionable Firestore error reporting for post publishing.
- Added a live My posts section to the signed-in user's profile, including an empty-state action to create the first post.
- Added a public Facebook-style profile view reachable from search results and post author headers. It displays public profile fields, follower/following counts, public posts, follow/unfollow, and messaging.
- Made profile information editable from Settings using a dedicated page that writes the private user profile and allowlisted public profile together.
- Improved Super Admin diagnostics: the profile distinguishes Firestore read error, loading, missing admin membership, and detected membership; missing-membership state exposes the current UID for comparison without granting privileges.
- Professional mode now verifies the saved value by reading it back and surfaces the actual write error.
- Latest source commit: 5f1262a51a3552d67f62c268eeaedc89af952823. Android CI run #122 (ID 51782262764) is in progress; do not treat these changes as build-verified until tests, analysis, APK/AAB build, and artifacts complete successfully.
- Earlier UI commits were superseded by run #122 due the workflow's cancel-in-progress policy.
- These are source-level fixes only. They do not prove the owner UID currently signed into the device matches the bootstrapped UID, nor do they replace real-device multi-account QA.
- Remaining launch blockers still include secure signed release credentials, trusted account deletion, media upload, verified background push, complete real-device/end-to-end tests, public privacy policy and Google Play disclosures.


## CI correction — 2026-12-25
- Android build #122 (run ID 51782262764) exposed a compile error: the search-result ListTile had two onTap arguments after the profile navigation was added. No tests ran successfully and no APK/AAB artifacts were produced in that run.
- Removed the duplicate chat onTap, retaining profile navigation on row tap and chat/block/report actions in the overflow menu.
- Fix commit: 82176bae3b3e24f870c6d126d3f704494de795f1. Android build #123 (run ID 51782407359) is the validation run for this correction and the latest source; await its full conclusion before calling the batch verified.


## Follow-up CI progress — 2026-12-25
- Android build #123 (run ID 51782407359) has passed Flutter unit/widget tests and Dart/Flutter static analysis on the corrected source commit 82176bae3b3e24f870c6d126d3f704494de795f1.
- Debug APK build is currently in progress; release-mode AAB validation and artifact uploads are still pending. No new downloadable artifact is confirmed yet.
