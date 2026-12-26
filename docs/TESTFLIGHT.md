# TestFlight setup

Do these steps once the Apple Developer account is available. Nothing here puts an Apple key in the repository: the `.p8` file goes into GitHub Actions secrets only.

## 1. Apple Developer and App Store Connect

The iOS app record already exists in App Store Connect: name **AiCoded**, Apple ID **6811132796**, SKU **`vela-ios`**, bundle ID **`com.jamesmcgee.vela`**, team ID **`UW9RHA37FH`**. Check the bundle ID matches before uploading.

For a new record, or to check the identifiers:

1. Sign in at [developer.apple.com](https://developer.apple.com/account) and note the **Team ID** (10 characters) under Membership details.
2. In [App Store Connect](https://appstoreconnect.apple.com) open **Apps** and click **+ → New App** if the record is missing.
   - Platform: **iOS**
   - Name: **AiCoded**
   - Primary language: **English (U.K.)**
   - Bundle ID: **`com.jamesmcgee.vela`** (choose it from the list; register it under Certificates, Identifiers & Profiles → Identifiers if it is missing)
   - SKU: **`vela-ios`**
   - User access: **Full Access**
3. Accept any pending agreements in Business and Agreements, Tax and Banking. Uploads fail while an agreement is pending.

The display name, bundle ID, privacy texts and export-compliance answer come from `scripts/patch-ios.mjs` and `capacitor.config.json`, so no Xcode editing is needed on your Mac. The iOS workflows set `IOS_BUNDLE_ID=com.jamesmcgee.vela`, and `scripts/patch-ios.mjs` writes it into `Info.plist` and the Xcode project. Android keeps appId `uk.co.aicoded.app` in `capacitor.config.json`.

## 2. Create an App Store Connect API key

1. In App Store Connect open **Users and Access → Integrations → App Store Connect API**.
2. Open the **Team Keys** tab and click **+**.
3. Name it `AiCoded GitHub TestFlight` and give it **Admin** access. Admin lets the build machine create signing certificates and provisioning profiles automatically.
4. Click **Generate**, then **Download API Key**. Apple only lets you download the `.p8` file once. Save it safely; do not commit it.
5. Note the **Key ID** on the key row and the **Issuer ID** above the table.

## 3. Add four GitHub secrets

Open the GitHub repo `JamesEdwardMcGee/aicoded-mobile` → **Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret name | Value |
| --- | --- |
| `APPLE_TEAM_ID` | The 10-character Team ID from step 1 |
| `APP_STORE_CONNECT_ISSUER_ID` | The Issuer ID from step 2 |
| `APP_STORE_CONNECT_API_KEY_ID` | The Key ID from step 2 |
| `APP_STORE_CONNECT_API_KEY` | The contents of the `.p8` file, base64 encoded |

To base64 encode the key on a Mac:

```bash
base64 -i AuthKey_XXXXXXXXXX.p8 | pbcopy
```

Paste that into `APP_STORE_CONNECT_API_KEY`. The workflow also accepts the plain `.p8` text if you prefer.

## 4. Run the workflow

1. Open the repo's **Actions** tab → **Build and upload to TestFlight** → **Run workflow**.
2. Leave the version as `1.5.0` for the first build and run it.
3. The workflow checks the secrets, generates the Xcode project, adds the icon and splash screens from `resources/icon.png`, sets the bundle ID `com.jamesmcgee.vela`, patches `Info.plist`, archives the app with automatic signing and uploads it to App Store Connect. The build number is a plain integer: the first run gets **200**, the next run **201**, and so on (`BUILD_BASE` 200 + run number − 1). Re-running the same workflow run keeps the same build number; start a new run to upload another build.
4. Watch the run. The upload step can take 10–20 minutes. When it finishes, App Store Connect emails you that processing is complete (usually 5–15 minutes later).
5. In App Store Connect → **TestFlight**, open the build, answer any export-compliance question (the app already declares `ITSAppUsesNonExemptEncryption = false`), and add yourself under **Internal Testing**. Install **TestFlight** from the App Store on your iPhone, accept the invite, and install AiCoded.
6. In App Store Connect open the app → **Distribution** → **+ Version or Platform** → **iOS**. Enter version **1.5.0** (the same number as the workflow input), fill in the version page from `store/listing.md`, add the demo account under App Review Information from `docs/APP_REVIEW.md`, and attach the processed build.

You can also trigger a build by pushing a tag such as `ios-v1.5.1`.

## 5. After the first build

- Website changes need no new build: the app loads the live site and updates immediately. Sync between devices happens automatically while both are open.
- Shell changes (icon, splash, permissions, plugins, `capacitor.config.json`) need a new workflow run. Increase the version in the workflow input (for example `1.5.1`); the build number increases on its own.
- TestFlight builds expire after 90 days. Start a new workflow run to refresh.
- Before submitting to App Review, fill in the App Information and version page using `store/listing.md` and paste the notes from `docs/APP_REVIEW.md`.

## Troubleshooting

- **"Missing GitHub secrets"**: add the four secrets in step 3 and rerun.
- **"No signing certificate / profile"**: use an API key with **Admin** access, confirm `APPLE_TEAM_ID` is correct, and check the bundle ID `com.jamesmcgee.vela` exists and matches the App Store Connect app record.
- **"The provided entity is missing" or agreement errors**: finish pending agreements, tax and banking details in App Store Connect.
- **Upload rejected for a duplicate build number**: start a new workflow run; each run gets the next build number. Re-running an old run keeps its build number.
- **Build fails on a new Xcode version**: open the run log and check the last 40 lines of the `Archive and upload to TestFlight` step.

## Optional: open https://aicoded.co.uk links in the app

The `aicoded://` scheme works today (for example `aicoded://library`). To make regular `https://aicoded.co.uk` links open in the app instead of Safari, add these files on the website after the Apple Team ID is known:

- `https://aicoded.co.uk/.well-known/apple-app-site-association` with `appIDs: ["<TEAM_ID>.com.jamesmcgee.vela"]` and the paths you want to open in the app.
- `https://aicoded.co.uk/.well-known/assetlinks.json` with the SHA-256 fingerprint of the Android signing key.

Android already declares `autoVerify` app links for `aicoded.co.uk`; verification only succeeds once `assetlinks.json` exists.
