# Playground for Android

Lives in `mobile/android` of the playground repo; run Gradle and Bubblewrap from this folder. CI is
`.github/workflows/android.yml` at the repo root, and runs only when this folder changes.

The Android app for [YVJ's Playground](https://iamyvj.github.io/playground/): a Trusted Web Activity
(TWA) made with Google's [Bubblewrap](https://github.com/GoogleChromeLabs/bubblewrap) 1.28.1. It opens
the live site in Chrome, full screen, so every game and tool behaves exactly as it does in the
browser, and a new project shows up with no app update.

- **Package ID:** `io.github.iamyvj.playground`
- **Opens:** `https://iamyvj.github.io/playground/?app=android` (the whole `iamyvj.github.io` origin
  is trusted). The `app=android` marker tells the page to leave out games too mature for the app's
  rating; see "Mature games in the apps" in the [main README](../../README.md). Keep it in `startUrl`.
- **Target API:** 36 (Android 16), as Google Play requires since 31 Aug 2026. Min API 24.

The Gradle project is Bubblewrap's output, generated from `twa-manifest.json`. Change the manifest,
not the generated files, then regenerate with `bubblewrap update`.

## One-time setup

1. Make the upload key (keep the file and both passwords in a password manager; losing it means
   asking Play support to reset the upload key):

       keytool -genkeypair -v -keystore android.keystore -alias android \
         -keyalg RSA -keysize 2048 -validity 10000

2. Add four repository secrets (Settings > Secrets and variables > Actions):
   `SIGNING_KEYSTORE_BASE64` (`base64 -w0 android.keystore`), `SIGNING_STORE_PASSWORD`,
   `SIGNING_KEY_ALIAS` (`android`) and `SIGNING_KEY_PASSWORD`.

3. Push. The **Build Android app** workflow uploads `app-release-bundle.aab` (for Play) and
   `app-release-signed.apk` (for your phone). Without the secrets it still builds, and its debug
   APK can be installed to try the app.

## Making it full screen (Digital Asset Links)

Until the site vouches for the app, the TWA shows a browser address bar.

1. In Play Console, create the app, turn on Play App Signing and upload the `.aab` to internal
   testing. Copy the **app signing** SHA-256 from Test and release > App integrity.
2. Get the upload key's SHA-256: `keytool -list -v -keystore android.keystore -alias android`.
3. Add both and write the file:

       bubblewrap fingerprint add <PLAY_APP_SIGNING_SHA256>
       bubblewrap fingerprint add <UPLOAD_KEY_SHA256>
       bubblewrap fingerprint generateAssetLinks

4. Commit the generated `assetlinks.json` to `.well-known/` in the IamYVJ/iamyvj.github.io repo
   (it already has `.nojekyll`, so the folder is served), then check it at
   `https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://iamyvj.github.io&relation=delegate_permission/common.handle_all_urls`.

## Releasing

Personal Play accounts made after 13 Nov 2023 must run a closed test with at least 12 testers
opted in for 14 days in a row before production. Fill the listing, the Data safety form and the
content rating questionnaire; the privacy policy is
`https://iamyvj.github.io/playground/privacy.html`. Before each upload run `bubblewrap update`,
which raises `appVersionCode` in `twa-manifest.json` and regenerates the project; commit both.

Once a year, run `bubblewrap update` for the new target API level, rebuild and upload.
