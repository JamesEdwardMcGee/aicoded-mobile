# TestFlight setup and release runbook

The App Store Connect record already exists. Its fixed details come from an older app record and **cannot be edited**:

| Field | Value |
| --- | --- |
| Apple ID | `6811132796` |
| Bundle ID | `com.jamesmcgee.vela` |
| SKU | `vela-ios` |
| Team ID | `UW9RHA37FH` |
| Existing TestFlight versions | 1.0.0 to 1.4.0; highest known build 12 (1.4.0, expired) |
| Current version page | 1.5.0 (already filled in App Store Connect) |

This repo builds for the existing record with **`com.jamesmcgee.vela`**. Do not create a new app record or a new version page. `capacitor.config.json`, the Xcode project, `Info.plist` and both iOS workflows use **`com.jamesmcgee.vela`**. Capacitor has one `appId`, so Android uses the same ID. `scripts/patch-ios.mjs` rewrites the generated Xcode project and `Info.plist` to that ID.

No Apple key goes in this repository. Put the `.p8` file in GitHub Actions secrets only. The workflow never prints secret values.

## 1. GitHub secrets

Repository **Settings → Secrets and variables → Actions → New repository secret**:

| Secret name | Value |
| --- | --- |
| `APPLE_TEAM_ID` | `UW9RHA37FH` |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID under Users and Access → Integrations → App Store Connect API → Team Keys |
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID of a **Team** App Store Connect API key with the **Admin** role |
| `APP_STORE_CONNECT_API_KEY` | The `.p8` file contents, base64 encoded (plain `.p8` text is also accepted) |

On a Mac: `base64 -i AuthKey_XXXXXXXXXX.p8 | pbcopy`.

The workflow checks that all four secrets exist and that `APPLE_TEAM_ID` is `UW9RHA37FH`. Pending agreements, tax and banking details in App Store Connect can still block the upload.

## 2. Run the workflow

1. Open **Actions → Build and upload to TestFlight → Run workflow**.
2. Branch: `main`.
3. **Marketing version**: type **`1.5.0`** (the default). It must be above `1.4.0`; the workflow stops on `1.4.0` or lower. The `1.5.0` version page is already filled; attach the new build to it when you submit.
4. Click **Run workflow**.

Build number:

- Normal run: **`200` + the workflow run number** (run 1 → `2001`, run 2 → `2002`, and so on). It is a plain integer above 12.
- This workflow already has four failed runs (runs 1–4, from earlier commits). The next run is run **5**, so it uses build **`2005`**.
- Re-run of the same workflow run: the run number stays the same but the run attempt rises, so the workflow uses `200` + (`run number` + `100000 × (attempt − 1)`) (first run, second attempt → `200100001`). This prevents a duplicate build number.
- Always read the build number from the run log line `AiCoded version 1.5.0, build ...`.

What the workflow does:

- Generates the Xcode project, checks the committed `resources/icon.png`, and runs `npx @capacitor/assets generate --ios`. It verifies `AppIcon.appiconset/Contents.json` lists `AppIcon-512@2x.png` at 1024×1024, checks that file is 1024×1024 with no alpha, and checks the Xcode project uses `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.
- Patches `Info.plist` and the Xcode project: bundle ID `com.jamesmcgee.vela`, `DEVELOPMENT_TEAM = UW9RHA37FH`, `CODE_SIGN_STYLE = Automatic`, `CFBundleURLName` = `com.jamesmcgee.vela`, URL scheme `aicoded`, `ITSAppUsesNonExemptEncryption = false`, microphone and speech recognition texts, display name AiCoded, and no unused permission keys.
- Writes the `.p8` key from the secret to a private temporary file and validates it as a PEM private key.
- Archives the app unsigned (`CODE_SIGNING_ALLOWED=NO`) for `generic/platform=iOS`, so the archive step needs no development certificate, development profile or registered device.
- Checks the archived `.app`: bundle ID `com.jamesmcgee.vela`, marketing version, build number, and a compiled `AppIcon` inside `Assets.car`.
- Signs and exports with `xcodebuild -exportArchive` using `ExportOptions.plist` (`method=app-store-connect`, `destination=upload`, `signingStyle=automatic`, `teamID=UW9RHA37FH`, `manageAppVersionAndBuildNumber=false`), `-allowProvisioningUpdates` and the App Store Connect API key, then uploads to App Store Connect. Xcode creates or reuses the cloud-managed Apple Distribution certificate and the App Store provisioning profile for `com.jamesmcgee.vela` during export.

Upload takes 10–20 minutes. App Store Connect emails you when processing finishes (usually 5–15 minutes). In TestFlight, open the build, answer the export-compliance question if asked (`ITSAppUsesNonExemptEncryption = false`; standard HTTPS/TLS only), add yourself under **Internal Testing**, install TestFlight on your iPhone, accept the invite and install AiCoded.

A tag push such as `ios-v1.5.1` also starts a build.

## 3. Signing and capabilities

- Automatic signing: the Xcode project sets `DEVELOPMENT_TEAM = UW9RHA37FH` and `CODE_SIGN_STYLE = Automatic`, with no manual `CODE_SIGN_IDENTITY` override. `xcodebuild archive` runs unsigned (`CODE_SIGNING_ALLOWED=NO`), so archiving needs no development certificate or registered device.
- Distribution signing happens once at export: `-exportArchive` passes `ExportOptions.plist` (`signingStyle=automatic`, `teamID=UW9RHA37FH`), `-allowProvisioningUpdates` and the API key flags. With a **Team API key with Admin access**, Xcode creates or reuses the cloud-managed Apple Distribution certificate and the App Store provisioning profile for `com.jamesmcgee.vela`. An Individual key cannot use provisioning endpoints.
- `ExportOptions.plist` has no `provisioningProfiles` entry. That entry is for manual signing only.
- No extra capability or entitlement is needed for the current app. Microphone and speech recognition need only their usage strings. Push Notifications, Associated Domains, Sign in with Apple and Wallet are not used.

## 4. After a build

- Website changes need no new build: the app loads `https://aicoded.co.uk`.
- Shell changes (icon, splash, permissions, plugins, `capacitor.config.json`, workflows) need a new run. Raise the marketing version above the last one (for example `1.5.1`); the build number rises on its own.
- TestFlight builds expire after 90 days. Run again to refresh.

## App icon

The icon is the new AiCoded orb: white square (`#ffffff`), dark circle (`#18181b`, centre 512,512, radius 480), two light eyes (`#f4f4f5`), 1024×1024, square, no rounded corners, no transparency.

- `resources/icon.png` is the committed master: 1024×1024 PNG, RGB, no alpha channel.
- `store/app-icon-1024.svg` is the vector reference for the same drawing.
- `scripts/make-assets.mjs` fails unless the committed PNG is a 1024×1024 PNG with no alpha, then copies it to `assets/icon-only.png` and creates the splash and Android foreground sources.
- `npx @capacitor/assets generate --ios` writes `ios/App/App/Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha).
- The workflow fails if the icon set is missing or wrong, or if the archived app has no `AppIcon` entry in `Assets.car`.
- The website uses the same icon (`/app-icon-1024.png` and `/app-icon.svg`).

To change the icon later, replace `resources/icon.png` (keep it 1024×1024 RGB with no alpha) and update the SVG reference. Then run the workflow.

## Permissions and app identity

`scripts/patch-ios.mjs` keeps only the permissions the app uses:

- Microphone: `NSMicrophoneUsageDescription` — "AiCoded uses the microphone when you tap the mic to dictate a prompt."
- Speech recognition: `NSSpeechRecognitionUsageDescription` — "AiCoded turns speech into text when you use dictation."

Unused permission keys (Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID, tracking) are removed if a template ever includes them. Display name is AiCoded; `CFBundleURLName` is `com.jamesmcgee.vela`; `aicoded://` deep links are kept.

## Troubleshooting

- **Missing GitHub secrets**: add the four secrets above and rerun.
- **Signing certificate or profile error**: the archive is unsigned, so signing errors come from the export step. Use a Team App Store Connect API key with Admin access; confirm `APPLE_TEAM_ID` is `UW9RHA37FH` and the App Store Connect record uses `com.jamesmcgee.vela`.
- **Agreement or entity error**: finish pending agreements, tax and banking details in App Store Connect.
- **Version rejected**: type `1.5.0` or higher in the workflow input.
- **Duplicate build number**: do not edit the workflow number. A new workflow run has a new run number; a re-run of the same run has a new attempt and gets a higher build number. If a build number was already uploaded outside this workflow, run the workflow again (new run number).
- **New Xcode version fails**: read the last 40 lines of the `Archive, export and upload to TestFlight` step.

## Deep links and web URLs

- `capacitor.config.json` loads `https://aicoded.co.uk`. `allowNavigation` allows only `aicoded.co.uk` and `*.aicoded.co.uk`. Other http(s) links open in the system browser (Safari), not in an in-app browser.
- `aicoded://` deep links work today (for example `aicoded://library`), with `CFBundleURLName` set to `com.jamesmcgee.vela`.
- Android declares https app links for `aicoded.co.uk`; they verify once `https://aicoded.co.uk/.well-known/assetlinks.json` lists the Android signing-key fingerprint.
- iOS universal links (`https://aicoded.co.uk/...` opening the app) are **not enabled**: no Associated Domains entitlement is added, so https links open in Safari. To enable them later, add the Associated Domains capability (`applinks:aicoded.co.uk`) for `com.jamesmcgee.vela` and publish `https://aicoded.co.uk/.well-known/apple-app-site-association` with `appIDs: ["UW9RHA37FH.com.jamesmcgee.vela"]`.
