# AiCoded mobile

Capacitor shell for the AiCoded iOS and Android apps. It loads the live website **https://aicoded.co.uk** so app updates ship with the website. Accounts, chats, library, applets and sync are the same as the website.

## IDs and signing

| Item | Value | Where it is set |
| --- | --- | --- |
| iOS bundle ID (existing App Store Connect record 6811132796, SKU `vela-ios`) | `com.jamesmcgee.vela` | `appId` in `capacitor.config.json`, `IOS_BUNDLE_ID` in both workflows, and `scripts/patch-ios.mjs` (Xcode project + `Info.plist`) |
| Android application ID | `com.jamesmcgee.vela` | Same `appId` in `capacitor.config.json` (Capacitor uses one app ID) |
| Apple Team ID | `UW9RHA37FH` | `IOS_TEAM_ID` in both workflows and `DEVELOPMENT_TEAM` in the Xcode project |

Signing is automatic (`CODE_SIGN_STYLE = Automatic`). The TestFlight workflow archives unsigned, then signs and uploads at export with the App Store Connect API key and `-allowProvisioningUpdates`; Xcode creates or reuses the distribution certificate and App Store profile at export, so no manual profile or registered device is needed. The current app needs no extra capability or entitlement.

## URLs and links

- App URL: `https://aicoded.co.uk`
- `allowNavigation`: `aicoded.co.uk`, `*.aicoded.co.uk` only. Other http(s) links open in the phone browser (Safari / Chrome), not in an in-app browser.
- Deep links: `aicoded://` (for example `aicoded://library`) with `CFBundleURLName` = `com.jamesmcgee.vela` on iOS.
- iOS universal links are not enabled. Android https app links need `/.well-known/assetlinks.json` on the site.
- No URL or asset in this repo points to Vela or any host other than `aicoded.co.uk`.

## App icon

The app icon is the new AiCoded orb: white square (`#ffffff`), dark circle (`#18181b`, centre 512,512, radius 480), two light eyes (`#f4f4f5`), 1024×1024, square, no rounded corners and no transparency. The same icon is used on the website.

- `resources/icon.png` is the committed master: 1024×1024 PNG, square, RGB, no alpha channel. `store/app-icon-1024.svg` is the vector reference.
- `node scripts/make-assets.mjs` checks the PNG (format, size, no alpha) and copies it to `assets/icon-only.png`, plus splash and Android foreground images.
- `npx @capacitor/assets generate --ios` produces `ios/App/App/Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha). The workflows check the `AppIcon.appiconset` files and the compiled `AppIcon` in the built `Assets.car`.

## Permissions and export compliance

Only microphone and speech recognition are declared for dictation:

- `NSMicrophoneUsageDescription`: "AiCoded uses the microphone when you tap the mic to dictate a prompt."
- `NSSpeechRecognitionUsageDescription`: "AiCoded turns speech into text when you use dictation."

Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID and tracking permission keys are removed. `Info.plist` sets `ITSAppUsesNonExemptEncryption = false` (HTTPS/TLS only).

## Scripts

- `npm run add:ios` / `npm run add:android` — generate the native project (folders are ignored by git).
- `npm run assets:source` — run `scripts/make-assets.mjs`.
- `npm run assets` — make assets and run `@capacitor/assets generate`.
- `npm run patch:ios` — patch `Info.plist` and the Xcode project (`IOS_BUNDLE_ID`, `APPLE_TEAM_ID`; defaults `com.jamesmcgee.vela` and `UW9RHA37FH`).
- `npm run patch:android` — Android permissions and deep links.
- `npm run sync` — `npx cap sync`.

## TestFlight

Follow `docs/TESTFLIGHT.md`. In short: the four Apple secrets (`APPLE_TEAM_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_KEY`) are already set. Run **Actions → Build and upload to TestFlight → Run workflow** on `main` with marketing version **`1.5.0`**. The build number is `200` + the workflow run number. The next run is workflow run **5**, so it uses build **`2005`** (runs 1–4 were earlier failed runs); read the preflight log for the exact number. A re-run of the same workflow run gets a higher unique number. The `1.5.0` version page is already filled in App Store Connect; attach the build to it when you submit. Do not create a new app record.

No secrets, keys, cookies or passwords are stored in this repository. TestFlight secrets live in GitHub Actions secrets. The demo account password is kept outside the repo.

## Review and listing docs

- `docs/APP_REVIEW.md` — App Review notes, native features, moderation, privacy answers.
- `store/APP_STORE_FIELDS.md` — filled App Store Connect field sheet.
- `store/listing.md` — App Store listing text.
