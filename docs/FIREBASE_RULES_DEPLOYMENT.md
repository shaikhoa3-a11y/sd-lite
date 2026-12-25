# ZUNO Firestore Rules Deployment

The current tested rules are in `firestore.rules` and are selected by `firebase.json`.
The deployment workflow is manual-only and is pinned to Firebase project `sd-lite-911b9`; it never enables billing or changes the Firebase plan.

## One-time owner setup

1. In Google Cloud Console for project `sd-lite-911b9`, create or select a service account dedicated to rules deployment.
2. Grant only the permissions needed to deploy Firebase Security Rules (the Firebase Rules Admin role, plus any project-read permission the Firebase CLI requires).
3. Create a JSON key for that service account.
4. In GitHub, open **Settings → Secrets and variables → Actions → New repository secret**.
5. Add a secret named `FIREBASE_SERVICE_ACCOUNT_JSON` and paste the complete JSON key contents into GitHub's secret field. Do not commit the key and do not paste it into ChatGPT.
6. Open **Actions → Deploy ZUNO Firestore Rules → Run workflow**, select branch `zuno-final-batch`, and enter exactly `sd-lite-911b9` in the confirmation field.

The workflow runs the Firestore Emulator authorization suite again before deployment. It rejects a service-account JSON whose `project_id` is not `sd-lite-911b9`, deploys only `firestore.rules`, and removes the temporary credential file even if deployment fails.

## Important

- A successful emulator test is not a production deployment. Treat rules as published only after the workflow reports success and Firebase Console shows the active rules release.
- Keep Firebase on the Spark plan. Do not enable Blaze or billing.
- The workflow is committed to `zuno-final-batch`; the current connected GitHub tools can commit files and inspect Actions, but cannot create repository secrets or dispatch a workflow. The project owner must perform the one-time secret setup and click **Run workflow**.
