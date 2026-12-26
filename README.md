# AiCoded mobile

Capacitor shell for the AiCoded iOS and Android apps. It loads the live website **https://aicoded.co.uk** so app updates ship with the website. Accounts, chats, library, applets and sync are the same as the website.

## IDs

| Platform | Bundle / application ID | Where it is set |
| --- | --- | --- |
| iOS (existing App Store Connect record 6811132796, SKU `vela-ios`) | `com.jamesmcgee.vela` | `IOS_BUNDLE_ID` env in `.github/workflows/ios-testflight.yml` and `ios.yml`, applied by `scripts/patch-ios.mjs` |
| Android | `uk.co.aicoded.app` | `appId` in `capacitor.config.json` (do not change) |

Apple Team ID: `UW9RHA37FH`.

## URLs and links

- App URL: `https://aicoded.co.uk`
- `allowNavigation`: `aicoded.co.uk`, `*.aicoded.co.uk` only. Other http(s) links open in the phone browser (Safari / Chrome), not in an in-app browser.
- Deep links: `aicoded://` (for example `aicoded://library`) with `CFBundleURLName` = `com.jamesmcgee.vela` on iOS.
- iOS universal links are not enabled. Android https app links need `/.well-known/assetlinks.json` on the site.
- No URL or asset in this repo points to Vela or any host other than `aicoded.co.uk`.

## App icon

The app icon is the new AiCoded orb: white square (`#ffffff`), dark circle (`#18181b`, centre 512,512, radius 480), two light eyes (`#f4f4f5`), 1024×1024, square, no rounded corners and no transparency. The same icon is used on the website.

- `resources/icon.png` is the master icon stored in the repo (1024×1024 PNG, white background, no alpha, no rounded corners); `store/app-icon-1024.svg` is the vector drawing of the same orb.
- `node scripts/make-assets.mjs` checks `resources/icon.png` and copies it to `store/app-icon-1024.png` and `assets/icon-only.png`, plus splash and Android foreground images.
- `npx @capacitor/assets generate --ios` produces `ios/App/App/Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha). The workflows check this.

## Permissions

Only microphone and speech recognition are declared (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`) for dictation. Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID and tracking permissions are removed. `ITSAppUsesNonExemptEncryption = false` (HTTPS/TLS only).

## Scripts

- `npm run add:ios` / `npm run add:android` — generate the native project (folders are ignored by git).
- `npm run assets:source` — run `scripts/make-assets.mjs`.
- `npm run assets` — make assets and run `@capacitor/assets generate`.
- `npm run patch:ios` — patch `Info.plist` and set the iOS bundle ID (`IOS_BUNDLE_ID`, default `com.jamesmcgee.vela`).
- `npm run patch:android` — Android permissions and deep links.
- `npm run sync` — `npx cap sync`.

## TestFlight

Follow `docs/TESTFLIGHT.md`. In short: add the four Apple secrets (`APPLE_TEAM_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_KEY`), then run **Actions → Build and upload to TestFlight → Run workflow** on `main` with marketing version **`1.5.0`**. The build number is `200` on the first run, then +1 each run (plain integer above 12). Attach the new build to the existing `1.2.0` version page; do not create a new app record.

No secrets, keys, cookies or passwords are stored in this repository. TestFlight secrets live in GitHub Actions secrets. The demo account password is kept outside the repo.

## Review and listing docs

- `docs/APP_REVIEW.md` — App Review notes, native features, moderation, privacy answers.
- `store/APP_STORE_FIELDS.md` — filled App Store Connect field sheet.
- `store/listing.md` — App Store listing text.
