# ZUNO Privacy Policy — publication draft

**Status:** Draft only. This document is not a published policy and must not be linked from Google Play until the placeholders are completed and the operator has reviewed it.

**Effective date:** [Insert date]  
**Service operator / legal name:** [Insert responsible person or legal entity]  
**Privacy contact:** [Insert monitored support email or public contact URL]  
**Public policy URL:** [Publish this document at a stable public HTTPS URL before release]

## 1. Scope and service

ZUNO is an Arabic-first social application. The current Android client uses Firebase Authentication for email-and-password sign-in and Firestore for application data. The app supports profiles, posts, stories, comments and replies, reactions, follows and friend requests, blocking, direct and group conversations, in-app notifications, reports, and support tickets. Some features and privacy controls remain limited; the app must not be represented as offering audience controls that are not enforced by the service.

## 2. Information processed

Depending on the features a person uses, ZUNO may process:
- Account information: Firebase user identifier, email address, display name, and authentication/account status.
- Profile information: display name or nickname, biography, selected hobbies, profile and cover image URLs, and profile preferences.
- User content: posts, stories, comments, replies, reactions, and messages sent in direct or group conversations.
- Social graph and safety information: friend requests, friendships, follows, blocks, group membership and roles.
- Service activity: in-app notifications, report submissions, support tickets and replies, and administrative moderation/audit records.
- Information a person chooses to include in private account fields, such as phone number, birthday, or alternate email, if those fields are supplied in the app.

Do not enter highly sensitive personal information into public profile fields or public posts.

## 3. Purposes

Information is used to create and secure accounts, display profiles and user content, deliver social and messaging features, operate groups, provide in-app notifications, respond to support requests, investigate reports, moderate abuse, protect the service, and maintain administrative accountability.

## 4. Visibility and choices

Public profile information and posts marked public may be visible to signed-in users. Private account documents are restricted by the current Firestore rules to the account owner and authorized administrators for moderation/support purposes. Direct and group messages are intended for conversation members. Reports, support tickets, and administrative records have restricted access.

The current app does not implement every possible audience setting. Friends-only profile visibility, friends-only post visibility, and friends-of-friends request controls are not supported as fully enforced privacy modes. Do not rely on those modes being available. Profile image and cover fields currently accept HTTPS image URLs; device-gallery media upload is not implemented. Firebase Storage and background push notifications are not configured for this project.

## 5. Service providers and sharing

The current client relies on Google Firebase Authentication and Cloud Firestore to provide account and database functionality. ZUNO does not intentionally sell personal information. Information may be disclosed when required by law, to protect users or the service, or to service providers necessary to operate the app. Any additional media, analytics, advertising, or push-notification provider must be added to this section before that provider is enabled.

## 6. Retention and deletion

Information is retained while needed to operate the account, provide the service, resolve safety/support matters, comply with legal obligations, and preserve required security records. Exact retention periods must be set by the operator before publication.

**Account deletion is not yet implemented as a complete, verified self-service process.** Do not promise immediate or automatic deletion until a trusted deletion service covers Firebase Authentication and all owned Firestore documents and nested subcollections, with a documented treatment for messages shared with other people, reports, support tickets, and audit records. Before public launch, publish a working deletion-request route and complete the implementation and end-to-end tests.

To request help with deletion before that process is available, contact: [Insert monitored privacy/support contact]. Do not publish this draft until that contact is operational.

## 7. Security

ZUNO uses Firebase Authentication and Firestore Security Rules to restrict access to account and application data. No online service can guarantee absolute security. Users should choose a strong, unique password and protect access to their devices and email accounts.

## 8. Children

[The operator must specify the intended minimum age, age-screening approach, and whether the service is directed to children before publication. Do not guess or publish this section unchanged.]

## 9. Changes

This policy may be updated as the service changes. The published policy must show its effective date and a way to contact the operator about privacy questions.

## 10. Contact

Privacy questions and requests: [Insert legal operator name and monitored email or public contact URL].
