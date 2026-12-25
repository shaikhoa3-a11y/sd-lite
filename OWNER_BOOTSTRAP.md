# ZUNO first-owner bootstrap (Firebase Spark)

**Status:** Prepared procedure; the owner membership has NOT been created yet.

The first owner must be bootstrapped once in the existing Firebase project `sd-lite-911b9`. Firestore Security Rules deliberately do not permit a client to promote itself. Deploying rules does not create an owner record.

## Required account

1. Create or sign in to the intended owner account in the ZUNO Android app using an email address controlled by the project operator.
2. Complete Firebase email verification.
3. In Firebase Console, open **Authentication → Users** and locate that exact verified account.
4. Copy its Firebase **UID**. Do not use the email address as the document ID.

## Create the owner membership

In Firebase Console, open **Firestore Database → Data** for project `sd-lite-911b9`.

Create a collection named `admins`, then create a document whose document ID is the exact UID copied above. Add these fields:

| Field | Type | Value |
|---|---|---|
| `uid` | string | The same Firebase UID |
| `role` | string | `super_admin` |
| `createdAt` | timestamp | Current server-side time |
| `createdBy` | string | `bootstrap` |

Do not create an owner document for an email address, a guessed UID, or an account that has not been verified. Do not add the owner by calling the mobile app's admin-management screen: that screen can only add ordinary `admin` members and is intentionally gated by an existing owner.

## Verify

1. Sign out of ZUNO on the owner device and sign back in.
2. Confirm the account can open the owner-only **إدارة المشرفين** and **سجل التدقيق** screens.
3. Confirm an ordinary test account cannot read the `admins` collection or open owner-only controls.
4. Add a second, disposable test account as an ordinary admin and verify it cannot create another admin, promote itself, or remove/demote the owner.
5. Keep the owner UID and any service credentials private. Never put Firebase service-account JSON, private keys, or passwords in this repository or in chat.

## Recovery and protection

- Keep at least one independently controlled owner account as a recovery path before removing any other administrator.
- The Firestore rules protect a `super_admin` record from client deletion or demotion. If ownership must be transferred, use a separately reviewed, authenticated operator procedure; do not edit the role casually.
- This procedure creates the Firestore authorization record only. It does not create a Supabase `owner` role or deploy a backend service.

## Release status

The owner bootstrap remains a release task until the actual UID is supplied by Firebase Authentication and the verification steps above are completed. No owner account has been guessed or silently promoted by this document.
