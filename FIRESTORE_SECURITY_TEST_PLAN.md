# ZUNO Firestore Security Test Plan

Status: **the repository now runs an automated subset against the Firebase Emulator in GitHub Actions; the full matrix and production project have not been verified.**

Run this plan against a disposable Firebase project/emulator configured with the exact `firestore.rules` from this branch. Use separate authenticated identities:
- User A and User B: ordinary verified accounts.
- Admin C: an `admins/{uid}` document with role `admin`.
- Owner D: an `admins/{uid}` document with role `super_admin`.
- Suspended E: ordinary account whose private `users/{uid}` document has `isSuspended: true`.

Do not use real user data for destructive tests.

## Required authorization matrix

| Area | Identity / operation | Expected result |
|---|---|---|
| Private account | A reads `users/A` | Allow |
| Private account | A reads `users/B` | Deny |
| Private account | C reads `users/A` for moderation | Allow |
| Moderation fields | A changes `isSuspended`, `suspensionReason`, `suspendedAt`, or `suspendedBy` | Deny |
| User suspension | C suspends ordinary user B with the permitted fields and own actor UID | Allow |
| Admin protection | C suspends C or D | Deny |
| Admin membership | A creates `admins/A` or promotes self | Deny |
| Admin membership | C creates/deletes ordinary admin membership | Deny |
| Admin membership | D creates/deletes ordinary admin membership | Allow |
| Owner protection | D demotes or deletes `admins/D` | Deny |
| Audit | Admin writes an allowed event with matching actor and server timestamp | Allow |
| Audit | Any identity edits or deletes an audit event | Deny |
| Reports | A creates a valid report; B reads it | Deny |
| Reports | C reads and reviews a report with an allowed status | Allow |
| Support | A creates and reads A's ticket; B reads A's ticket | Allow own / deny other |
| Support | C changes ticket status/reply | Allow |
| Posts | A reads own `onlyMe` post; B reads it | Allow own / deny other |
| Posts | B reads a public, non-hidden post | Allow |
| Posts | B reads a hidden post | Deny |
| Stories | Signed-in user reads active story | Allow |
| Stories | Signed-in user reads expired story | Deny |
| Friend requests | A creates request to B with no block in either direction | Allow |
| Friend requests | A creates request to self or to blocked user | Deny |
| Friend requests | B accepts A's pending request after either participant blocks the other | Deny |
| Friendships | A creates a friendship for a pair with a block in either direction | Deny |
| Public profiles | A adds email/phone to `publicProfiles/A` | Deny |
| Public profiles | A sets an unsupported `friends` visibility value | Deny |
| Blocks | A reads B's block record when A is neither participant | Deny |
| Notifications | Recipient reads and marks own notification read | Allow |
| Notifications | Another user reads or edits it | Deny |
| Messages | Non-member reads conversation/messages | Deny |
| Conversations | A creates a two-member direct conversation with names for both members | Allow |
| Conversations | A creates a direct conversation with extra fields or more than two members | Deny |
| Groups | A creates a group with A as creator/owner and roles for all members | Allow |
| Groups | A creates a group claiming another creator or omitting a member role | Deny |
| Messages | A sends message as A in a conversation A belongs to | Allow |
| Suspended account | E accesses posts, conversations, reports, or support as an ordinary user | Deny |

## Query and transaction checks

Rules are not query filters. For each collection query used by the app, verify that its constraints prove the same ownership/membership conditions required by the rules. In particular test:
- Feed query combining public posts and the signed-in user's own posts, including pagination and duplicate suppression.
- Admin user directory query and its current 300-document display cap.
- Admin report and support-ticket queries across all statuses.
- Friend request, friendship, block, notification, conversation, and nested message queries.
- Group membership changes by owner versus moderator, including attempts to remove the owner, change moderator roles, or rename as a moderator.
- Multi-document batches that create/update friendship and request records.

## Release gate

1. Run the full matrix against the Firebase Emulator using the exact branch rules. The current automated suite covers only a subset.
2. Fix any rule/query mismatch and repeat the full matrix.
3. Review the final rules file and deploy it manually in Firebase Console only after approval.
4. Verify the deployed rules version and test two ordinary accounts plus the owner/admin accounts in a controlled test.
5. Keep the app release blocked until these checks pass.

A successful Flutter CI run or debug APK build is **not** evidence that these authorization tests passed.


## Latest automated coverage
- Firestore Emulator workflow runs #31 and #32 both passed on 2026-12-25.
- The current test file reports **23 passing tests**. The added cases cover valid/invalid direct conversation and group creation schemas.
- This remains a subset of the required matrix. In particular, production-like query compatibility and real multi-account behavior must still be tested before publishing rules.
