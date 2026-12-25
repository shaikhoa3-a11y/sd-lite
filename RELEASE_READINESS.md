# ZUNO Release Readiness

Last reviewed: 2026-12-25

This checklist distinguishes code already present from launch blockers that require external setup or real-device verification. A successful debug build is not a production release.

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
- Developer credit on the app loading screen and login screen.
- An in-app About page with developer attribution and a preliminary privacy notice.

## Launch blockers — must be completed before public release

### Critical: privacy and Firestore rules
- The repository source now separates public profile fields into `publicProfiles/{userId}` and restricts `users/{userId}` reads to the account owner. Phone, birthday, and alternate email remain in the private `users` document.
- People, friends, followers, blocked-user, search, messaging, and group-member lookups were migrated to `publicProfiles`.
- The project owner has confirmed publishing the current rules in Firebase Console. Any later rule changes committed to GitHub must also be reviewed and published before installing the matching build.
- Existing users are mirrored to `publicProfiles` when they next open the updated app. Users who have not opened it yet may not appear in people/search lists until they sign in and their public profile is created.
- Verify every query and test with at least two ordinary accounts before public launch.
- Stories are currently readable by all signed-in users; audience/privacy controls need a product decision and matching rules.
- Admin membership must be provisioned by the project owner in Firebase Console. Client-side admin self-promotion must remain impossible.
- Test access rules with at least two normal accounts, one blocked pair, and an admin account before release.

### Newly added profile fields
- Avatar and cover currently accept direct public HTTPS image URLs. Device-gallery upload is not implemented because Firebase Storage is unavailable on Spark and no external media provider is configured.
- Hobby selection is now a predefined multi-select list. Friend/follower/following counts are live Firestore query counts.
- Privacy preferences are saved, but profile visibility, friends-only feed filtering, friend-request restrictions, and mention permissions are not yet fully enforced end-to-end. Do not treat the preference controls as a complete privacy boundary until the rules and every relevant query/action are updated and tested.
- Group creator management exists, but separate moderator/admin roles and granular moderator permissions remain to be implemented.
- Friend/follower mention picker and mention notifications remain to be implemented.
### Media and notifications
- Firebase Storage is not available to this project on Spark. Do not enable Blaze to work around it.
- No external media provider has been connected or security-reviewed. Images/video for posts, stories, messages, avatars, and covers are therefore not launch-ready.
- FCM background push notifications and notification sounds are not configured or verified. Current notifications are Firestore in-app notifications only.
- Do not embed provider secrets or service-account credentials in the Android client.

### Product completeness and testing
- The current interface is Arabic-first; complete English translations and RTL/LTR verification are still required before claiming bilingual support.
- Presence is lifecycle-based and is not a guaranteed real-time heartbeat.
- Delivery/read indicators are Firestore state indicators and need multi-device/offline testing.
- Add and run automated tests; the current CI workflow runs static analysis and builds a debug APK, but does not provide a full functional/security test suite.
- Test registration, email verification, password reset, feed privacy, edits/deletes, comments/replies/reactions, friend requests, blocks, group membership, messages, notifications, reports, and admin actions on real devices.

### Legal and store release
- Publish a complete privacy policy at a public URL and provide a real support/contact address.
- Define and implement account/data deletion and data-retention procedures.
- Complete Google Play Data safety, content rating, app access, target SDK, store listing, screenshots, and developer account details.
- The public developer display name on Google Play is controlled by the Play Console developer account, not by the in-app credit.
- Configure a production signing key securely in GitHub Actions secrets or the chosen secure build environment. Never commit the keystore or passwords.
- Build, install, and verify a signed release APK/AAB. The existing CI artifact is a debug APK and is not suitable as the Play Store production artifact.

## Social-core repair pass — 2026-12-25

The following changes are present on branch `fix/social-core-ux-2026-12-25` and must pass the Android build before they are considered build-verified:

- The direct-message Firestore create rule now accepts either a bounded text message or a voice message with a bounded Base64 payload and a duration from 1 to 30 seconds. Text-message authorization remains intact.
- A Firestore Emulator CI workflow now tests story creation, voice-message creation, text-message creation, reactions, and denial of client-side owner self-promotion. The emulator authorization workflow passed on this branch.
- Post interaction summaries are tappable and open the people who liked or reacted to that post.
- The profile destination is placed at the far right in the Arabic bottom navigation and is also accessible from the app bar.
- The followers/following screen has been redesigned around the supplied Arabic reference: tabs, search, follower count, explanatory card, profile avatars, and friend-request actions.
- Story cards can show the author's profile image; story write errors now display the Firebase error code.
- Startup paints a branded loading screen while Firebase initializes; the persisted session check no longer performs a blocking network reload at every app start.
- Main navigation pages and their Firestore streams are retained across tab changes; feed and people lists are bounded to reduce initial query load.

Important: the emulator test proves the repository rules, not that those rules are already deployed to the live Firebase project. The updated `firestore.rules` must be deployed to `sd-lite-911b9` before the voice-message fix is active for users.

## Still not complete after this repair pass

- Device-gallery image/video upload for posts, stories, chats, profile and cover images still needs a configured, security-reviewed external media provider. Firebase Storage is intentionally not enabled on Spark.
- FCM background push notifications and notification sounds are not configured.
- Full English localization and a language selector remain incomplete.
- The owner dashboard still needs complete user/moderator management, issue handling, and statistics.
- Privacy enforcement, account/data deletion, legal disclosures, two-account device tests, and production signing remain release gates.

## Current release decision
**Not ready for public launch yet.** The social-core repair branch has emulator rule coverage, but the Android build, live rules deployment, media provider, FCM, English localization, admin completeness, legal requirements, and real-device end-to-end tests remain open. Signing remains deliberately deferred until these checks are complete.
