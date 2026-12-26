# TestFlight setup and release runbook

The App Store Connect record already exists. Its fixed details come from an older app record and **cannot be edited**:

| Field | Value |
| --- | --- |
| Apple ID | `6811132796` |
| Bundle ID | `com.jamesmcgee.vela` |
| SKU | `vela-ios` |
| Team ID | `UW9RHA37FH` |
| Existing TestFlight versions | 1.0.0 to 1.4.0; highest known build 12 (1.4.0, expired) |
| Current version page | 1.2.0 with build 9 (Prepare for Submission) |

The JEMA Software Ltd entity was pending and showed an Agreement Update dialog, so a new app record could not be created. This repo builds for the existing record with **`com.jamesmcgee.vela`**.

Do not create a new app record. Do not change `appId` in `capacitor.config.json`: Android still uses `uk.co.aicoded.app`. iOS reads `IOS_BUNDLE_ID=com.jamesmcgee.vela`; `scripts/patch-ios.mjs` rewrites the generated Xcode project and `Info.plist` to that ID.

No Apple key goes in this repository. Put the `.p8` file in GitHub Actions secrets only.

## 1. GitHub secrets

Repository **Settings → Secrets and variables → Actions → New repository secret**:

| Secret name | Value |
| --- | --- |
| `APPLE_TEAM_ID` | `UW9RHA37FH` |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID under Users and Access → Integrations → App Store Connect API → Team Keys |
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID of an App Store Connect API key (Admin access lets the runner create signing certificates and profiles) |
| `APP_STORE_CONNECT_API_KEY` | The `.p8` file contents, base64 encoded (plain `.p8` text is also accepted) |

On a Mac: `base64 -i AuthKey_XXXXXXXXXX.p8 | pbcopy`.

Pending agreements, tax and banking details in App Store Connect can still block the upload.

## 2. Run the workflow

1. Open **Actions → Build and upload to TestFlight → Run workflow**.
2. Branch: `main`.
3. **Marketing version**: type **`1.5.0`** (the default). It must be above `1.4.0`; the workflow stops on `1.4.0` or lower. The existing App Store version page stays `1.2.0`; attach the new build to that page when you submit.
4. Click **Run workflow**. The build number is **`200` + (GitHub run number − 1)**: the first run is `200`, the next run `201`, and so on. Every run is above build 12.

What the workflow does:

- Generates the Xcode project, turns the new AiCoded orb icon into the iOS `AppIcon` set (checked as 1024×1024 with no transparency), patches `Info.plist`, and sets `com.jamesmcgee.vela` in every build setting.
- Syncs Capacitor and checks the Xcode project has no `uk.co.aicoded.app`, `CFBundleURLName` is `com.jamesmcgee.vela`, the `aicoded` URL scheme is kept, `ITSAppUsesNonExemptEncryption = false`, and both permission texts say AiCoded.
- Archives with `DEVELOPMENT_TEAM=UW9RHA37FH`, `PRODUCT_BUNDLE_IDENTIFIER=com.jamesmcgee.vela`, `MARKETING_VERSION=1.5.0`, `CURRENT_PROJECT_VERSION=200` on the first run, +1 each run.
- Checks the archived app's bundle ID, version and build before export, then exports and uploads to App Store Connect.

Upload takes 10–20 minutes. App Store Connect emails you when processing finishes (usually 5–15 minutes). In TestFlight, open the build, answer the export-compliance question if asked (`ITSAppUsesNonExemptEncryption = false`; standard HTTPS/TLS only), add yourself under **Internal Testing**, install TestFlight on your iPhone, accept the invite and install AiCoded.

A tag push such as `ios-v1.5.1` also starts a build.

## 3. After a build

- Website changes need no new build: the app loads `https://aicoded.co.uk`.
- Shell changes (icon, splash, permissions, plugins, `capacitor.config.json`, workflows) need a new run. Raise the marketing version above the last one (for example `1.5.1`); the build number rises on its own.
- TestFlight builds expire after 90 days. Run again to refresh.
- Before App Review, fill in App Information, the version page, App Privacy, Age Rating, Test Information and App Compliance from `store/listing.md`, `store/APP_STORE_FIELDS.md` and `docs/APP_REVIEW.md`.

## App icon

The icon is the new AiCoded orb: white square (`#ffffff`), dark circle (`#18181b`, centre 512,512, radius 480), two light eyes (`#f4f4f5`), 1024×1024, square, no rounded corners, no transparency.

- `resources/icon.png` is the master icon committed in this repo: 1024×1024 PNG, white background, no alpha, no rounded corners.
- `store/app-icon-1024.svg` is the vector drawing of the same orb geometry.
- `scripts/make-assets.mjs` checks `resources/icon.png` (1024×1024, no alpha) and copies it to `store/app-icon-1024.png` and `assets/icon-only.png`.
- `npx @capacitor/assets generate --ios` writes `ios/App/App/Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha). The workflow fails if that file is missing, is not 1024×1024, or has transparency.
- The website uses the same icon (`/app-icon-1024.png` and `/app-icon.svg`).

To change the icon later, replace `resources/icon.png` (1024×1024, full-bleed white background, no rounded corners, no alpha), update `store/app-icon-1024.svg` to match, and run the workflow.

## Permissions and app identity

`scripts/patch-ios.mjs` keeps only the permissions the app uses:

- Microphone: `NSMicrophoneUsageDescription` — "AiCoded uses the microphone when you tap the mic to dictate a prompt."
- Speech recognition: `NSSpeechRecognitionUsageDescription` — "AiCoded turns speech into text when you use dictation."

Unused permission keys (Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID, tracking) are removed if a template ever includes them. Display name is AiCoded; `CFBundleURLName` is `com.jamesmcgee.vela`; `aicoded://` deep links are kept.

## Troubleshooting

- **Missing GitHub secrets**: add the four secrets above and rerun.
- **Signing certificate or profile error**: use an App Store Connect API key with Admin access; confirm `APPLE_TEAM_ID` is `UW9RHA37FH` and the App Store Connect record uses `com.jamesmcgee.vela`.
- **Agreement or entity error**: finish pending agreements, tax and banking details in App Store Connect.
- **Version rejected**: type `1.5.0` or higher in the workflow input.
- **Duplicate build number**: rerun the workflow; a new run gets a new build number (`201`, `202`, ...).
- **New Xcode version fails**: read the last 40 lines of the `Archive, export and upload to TestFlight` step.

## Deep links and web URLs

- `capacitor.config.json` loads `https://aicoded.co.uk`. `allowNavigation` allows only `aicoded.co.uk` and `*.aicoded.co.uk`. Other http(s) links open in the system browser (Safari), not in an in-app browser.
- `aicoded://` deep links work today (for example `aicoded://library`), with `CFBundleURLName` set to `com.jamesmcgee.vela`.
- Android declares https app links for `aicoded.co.uk`; they verify once `https://aicoded.co.uk/.well-known/assetlinks.json` lists the Android signing-key fingerprint.
- iOS universal links (`https://aicoded.co.uk/...` opening the app) are **not enabled**: no Associated Domains entitlement is added, so https links open in Safari. To enable them later, add the Associated Domains capability (`applinks:aicoded.co.uk`) for `com.jamesmcgee.vela` and publish `https://aicoded.co.uk/.well-known/apple-app-site-association` with `appIDs: ["UW9RHA37FH.com.jamesmcgee.vela"]`.
