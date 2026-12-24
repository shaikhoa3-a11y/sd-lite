# ZUNO — Consolidated Launch Plan

Target app version: 0.2.0 (release number to be assigned when implementation is complete)

## Product constraints
- Android first; Arabic RTL and English LTR.
- Keep Firebase on the free Spark plan. Never enable Blaze/billing or request a payment method without the owner's explicit approval.
- Email/password authentication and email-only verification; no SMS.
- No fake media uploads. Firebase Storage is not part of the free Spark scope, so image/video uploads remain deferred until a genuinely free and reliable storage option is selected.
- Do not expose a Friends-only audience until friendship-based post authorization is implemented and tested.
- Build and test the consolidated release before asking the owner to install it.

## Scope for the consolidated version

### A. Core social experience
- Finish post lifecycle: create, edit, delete, public/private visibility, timestamps, reactions, comments, nested replies, and share actions.
- Make search results actionable: open a selected public post and open a selected user's profile or chat.
- Finish text stories: create, view, delete, and enforce expiry at 24 hours.
- Complete friend requests, acceptance/rejection, friend list, unfriend, follow/unfollow, followers/following lists.
- Complete notifications for friend activity, follows, post reactions, comments/replies, and messages; mark read and avoid duplicate notifications.

### B. Messaging and presence
- Complete one-to-one and group text conversations.
- Support group owner controls: rename group, add/remove members, and validate membership.
- Support message edit/delete, sent/delivered/read states, and reliable per-user read tracking.
- Improve presence and last-seen behavior; clearly avoid claiming real-time accuracy if the backend cannot guarantee it.
- Add block controls and prevent blocked users from starting new conversations or sending new messages.

### C. Safety and administration
- Add user and post reporting with reason, reporter, target, timestamp, and review status.
- Add owner-only moderation tools for reviewing reports and taking moderation actions.
- Establish an explicit, secure owner/admin authorization mechanism before enabling admin actions. Never trust a client-side admin flag writable by ordinary users.
- Add account blocking and ensure blocked relationships are enforced by both UI and Firestore rules.
- Review Firestore rules against every query and write path; test unauthorized reads/writes and ownership boundaries.

### D. Profile and media readiness
- Complete editable text profile fields (display name, nickname, bio, birthday, alternate email, phone, hobbies).
- Prepare profile/cover image UI only when a free, reliable upload/storage provider is selected and secured.
- Do not ship nonfunctional image-picker/upload controls or store local-only image paths as if they were shared media.

### E. UX, reliability, and release
- Polish Arabic/English strings, RTL/LTR layout, loading/empty/error states, and navigation.
- Add validation, duplicate-submit protection, pagination/limits for growing lists, and graceful offline/error behavior.
- Verify Android permissions, app identity, versioning, and release build configuration.
- Run static analysis and a complete end-to-end test pass before distributing the APK.
- Prepare Google Play listing, privacy policy, data safety disclosures, and signing/release configuration separately from the debug APK.

## Acceptance checklist
- [ ] Email registration, verification, login persistence, logout, and password reset work.
- [ ] Users can create/edit/delete posts and the selected audience is enforced by Firestore rules.
- [ ] Reactions, comments, replies, and share actions work and notify the correct recipient.
- [ ] Stories expire after 24 hours and can be deleted by their owner.
- [ ] Friend requests, friends, follow lists, and notifications work across two separate test accounts.
- [ ] Search opens the correct person and post.
- [ ] One-to-one and group messages work across multiple accounts; read/delivery states are permission-safe.
- [ ] Blocking prevents contact in both directions; reporting creates a reviewable moderation record.
- [ ] Only the configured owner/admin can access moderation actions.
- [ ] Firestore rules reject cross-user profile edits, unauthorized post edits/deletes, unauthorized message writes, and unauthorized moderation actions.
- [ ] No paid Firebase plan or billing dependency is introduced.
- [ ] Debug build succeeds, release build is checked, and APK is smoke-tested on Android.

## Implementation notes for the consolidated build

- The current app already contains text posts, edit/delete, public/private audience, reactions, comments/replies, text stories, friend requests, follow lists, search, text direct/group chats, and in-app notifications.
- The consolidated work adds an owner-gated report moderation screen, soft-hiding reported posts, and a blocked-users screen with unblock support.
- Admin membership is intentionally not self-service: Firestore rules recognize only a document at `admins/{userUid}`. The client cannot create or edit this collection. After signing in, copy the account UID from Profile and have the project owner create a document with that exact UID in Firestore Console. This is the trusted manual owner bootstrap; never create admin status from a normal client write.

### One-time owner setup (required before opening the moderation dashboard)
1. Sign in to ZUNO and open **حسابي**; tap **معرّف حسابك** to copy the UID.
2. In Firebase Console, open Firestore Database → Data and create collection `admins`.
3. Create a document whose document ID is the copied UID. Add a string field `role` with value `owner` (optional metadata; document existence is the permission check).
4. Open the repository's `firestore.rules`, copy the complete file into Firestore Database → Rules, and Publish.
5. Reopen ZUNO. The **لوحة إدارة ZUNO** entry appears in the profile for that UID.

Only trusted project owners should create documents in `admins`. Do not add a public registration flow or allow client writes to this collection.
- The Firestore rules file in this repository must be published in Firebase Console before the moderation screen and tightened group-management rules can be used. No billing or Blaze upgrade is needed for this manual setup.
- The current Android workflow runs `flutter analyze` before creating the debug APK. A successful CI build does not replace two-account functional testing or a production signing review.

## Remaining release gates (do not mark complete prematurely)

- English translations and a user-facing language selector are not yet implemented across the hard-coded Arabic UI.
- Photo/video/avatar/cover uploads remain deferred; no media storage provider has been approved or integrated.
- FCM push delivery is not enabled; current notifications are Firestore in-app records only.
- Presence is based on app lifecycle events and is not guaranteed real-time.
- Account suspension/deletion, custom moderator roles, and a full user moderation workflow require trusted server-side administration; the current dashboard reviews reports and can hide posts only.
- A production keystore, signed release APK/AAB, privacy policy, Google Play data-safety disclosures, and device-based end-to-end testing are still required before public launch.

## Explicitly deferred unless a free provider is validated
- Photo/video uploads for posts, stories, avatars, and cover images.
- Push delivery guarantees that require additional backend infrastructure.
- Production launch until security review, privacy disclosures, signing, and device testing are complete.

## Implementation rule
This is a consolidated target, not a promise that all items are already implemented. Each feature must be coded, covered by compatible Firestore rules, and verified in the build before it is marked complete. If a dependency cannot be met on the free plan, it stays visibly deferred rather than being simulated.