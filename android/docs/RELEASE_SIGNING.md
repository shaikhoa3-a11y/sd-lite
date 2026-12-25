# ZUNO Android release signing

The repository now includes a manual GitHub Actions workflow at
`.github/workflows/release-android.yml`. It builds a signed Android App Bundle
(`.aab`) and release APK only after the owner configures an upload keystore and four repository
Actions secrets.

## One-time owner setup

1. On a trusted computer with JDK installed, generate a private upload keystore:

   ```bash
   keytool -genkeypair -v -keystore zuno-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias zuno-upload
   ```

2. Keep `zuno-upload.jks` and its passwords in a secure offline backup. Never
   commit the keystore, paste it into chat, or add it to the Android app.

3. Base64-encode the keystore file without changing its bytes. On Linux:

   ```bash
   base64 -w 0 zuno-upload.jks
   ```

   On macOS:

   ```bash
   base64 < zuno-upload.jks | tr -d '\n'
   ```

   On Windows PowerShell:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("zuno-upload.jks"))
   ```

4. In GitHub, open **Settings → Secrets and variables → Actions → New repository
   secret** and add these exact secret names:

   - `ANDROID_KEYSTORE_BASE64`: the complete base64 output.
   - `ANDROID_KEY_ALIAS`: the alias used when generating the keystore.
   - `ANDROID_KEY_PASSWORD`: that key's password.
   - `ANDROID_STORE_PASSWORD`: the keystore password.

5. Run **Actions → Build signed ZUNO Android release → Run workflow** on
   `zuno-final-batch`. The workflow reruns Flutter tests and analysis, builds both signed release formats,
   verifies the AAB/APK signatures, and uploads `zuno-release-aab` and
   `zuno-release-apk`.

Before Gradle starts, the workflow validates the Base64 encoding, decodes the keystore in the temporary runner, and checks the configured store password and alias with `keytool`. If this preflight fails, update the repository secrets locally in GitHub; never share the keystore or passwords in chat.

## Safety and release notes

- These secrets are never written into the repository. The workflow creates
  temporary signing files only inside its ephemeral GitHub runner and removes
  them after the build.
- Keep an independent secure backup of the keystore. Losing the upload key can
  complicate future Play updates.
- The workflow is prepared but has not been executed because the owner has not
  yet supplied/configured the signing secrets.
- A successful signed build still does not replace Play Console app-signing setup,
  Data safety declarations, privacy policy, store listing, or real-device QA.
- Keep Firebase on Spark; this signing process does not enable billing or paid
  Firebase services.
