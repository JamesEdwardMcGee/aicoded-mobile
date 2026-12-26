# AiCoded Mobile

The AiCoded app for iPhone, iPad and Android. It is a Capacitor shell around the live website at [aicoded.co.uk](https://aicoded.co.uk), so it has the same screens, chats, tools, applets, library, settings, account and login as the website.

## How it fits together

| Part | Where it lives | What it does |
| --- | --- | --- |
| Website / PWA | [returx.com](https://github.com/JamesEdwardMcGee/returx.com) (public site: [aicoded.co.uk](https://aicoded.co.uk)) | The full AiCoded app. Runs as a website and as an installable computer/phone PWA. |
| Mobile app | This repo | Capacitor shell for iOS and Android. Loads the live website and adds native icon, splash screen, status bar, safe areas, external browser links and deep links. |
| Desktop app | [aicoded-desktop](https://github.com/JamesEdwardMcGee/aicoded-desktop) | Electron wrapper that installs AiCoded as a desktop app. |
| Browser extension | [aicoded-extensions](https://github.com/JamesEdwardMcGee/aicoded-extensions) | Browser extension companion. |

### Updates automatically

The app does not ship a copy of the website code. It opens `https://aicoded.co.uk` in a native WebView. When a new website version is deployed, the app picks it up on the next load without an App Store release. Native shell changes (icons, permissions, plugins, plist) need a new build from this repo.

### One account, one login, one set of data

There is one login for the website, the PWA, the desktop app and the mobile app.

- Sign in with the same email and password in the app and on the website.
- Accounts and sync data are handled by the AiCoded account service (Cloudflare Worker + D1) and mirrored to the AiCoded Supabase project: Supabase Auth users, `aicoded_profiles`, `aicoded_sync_items` and `aicoded_vault_items`.
- Sync covers chats, settings, applets, library items and the key vault. The client pulls every few seconds and on focus or reconnect, so a change on the phone appears on the website within about 8 seconds (and the other way round).
- Supabase is a mirror for dashboards and oversight, not a second sign-in route. The Worker + D1 service remains the source of truth: changing a password directly in the Supabase dashboard does not change the website login.
- Deleting an account removes the user, sync rows, vault rows and Supabase mirror rows together.

The Supabase keys stay on the server (Vercel environment variables). None are stored in this repo or in the app binary.

### Native additions

- App icon, adaptive Android icon, light and dark splash screens.
- Status bar style follows the website theme; safe-area padding on notched phones.
- Links to other websites open in the system browser (`@capacitor/browser`), so the app stays on AiCoded.
- Deep links: `aicoded://` works now. `https://aicoded.co.uk` app links are declared for Android and a URL scheme is declared for iOS; see [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md) for the domain-association files needed to make https links open in the app.
- Offline fallback page with a retry button when the device has no connection.
- Microphone and speech-recognition permission texts are ready for App Review.

## Project layout

```
capacitor.config.json    appId uk.co.aicoded.app (kept for Android), live URL and plugin settings
resources/icon.png       1024x1024 app icon: white square, dark orb, two eyes, no transparency
www/                     tiny local fallback + offline page
scripts/make-assets.mjs  copies the icon and draws the foreground and splash PNG sources with sharp
scripts/patch-android.mjs adds microphone permission, app links, aicoded:// scheme
scripts/patch-ios.mjs     sets the iOS bundle ID (com.jamesmcgee.vela) and Info.plist privacy texts, encryption answer, aicoded:// scheme
.github/workflows/       Android APK, iOS simulator check, TestFlight upload
docs/TESTFLIGHT.md       Apple steps (to do when the Apple account is connected)
docs/APP_REVIEW.md       App Review notes and privacy answers
store/listing.md         App Store text, keywords and URLs
```

The `ios/`, `android/`, `assets/` (generated PNG sources) and `node_modules/` folders are generated in CI and ignored by git. `resources/icon.png` is the committed icon source; the website icons use the same orb geometry.

The iOS bundle ID is `com.jamesmcgee.vela` (App Store Connect Apple ID `6811132796`, SKU `vela-ios`). Both iOS workflows set `IOS_BUNDLE_ID=com.jamesmcgee.vela`, and `scripts/patch-ios.mjs` applies it to the Xcode project and `Info.plist`; Android keeps `uk.co.aicoded.app`. The app version is `1.5.0`, and the TestFlight workflow starts at build `200` on its first run and goes up by one per run.

## Workflows

| Workflow | Runner | Result |
| --- | --- | --- |
| Build Android APK | ubuntu-latest | Debug APK artifact `aicoded-android-debug` |
| Build iOS simulator | macos-latest | Simulator build, boot and launch check, plus Xcode project artifact |
| Build and upload to TestFlight | macos-latest | Signed archive uploaded to TestFlight (needs Apple secrets) |

Run them from the **Actions** tab. The first two run on every push to `main`.

## Run locally

```bash
npm install
node scripts/make-assets.mjs
npx cap add android
npx @capacitor/assets generate --android
node scripts/patch-android.mjs
npx cap sync android
cd android && ./gradlew assembleDebug
```

For iOS on a Mac, replace `android` with `ios` and use `node scripts/patch-ios.mjs`. Then open `ios/App/App.xcodeproj`.

## TestFlight

The **Build and upload to TestFlight** workflow is ready. It needs four GitHub secrets from the Apple account: `APPLE_TEAM_ID`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID` and `APP_STORE_CONNECT_API_KEY`. Run it with marketing version `1.5.0`; the first run uploads build `200`. Step-by-step instructions are in [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md).

## Limits to know

- The app needs a network connection to load the website. The offline page is only a fallback.
- The first TestFlight upload has not been run yet.
- Android release signing for Google Play is not set up yet; the workflow builds a debug APK for testing.
- Web push notifications are not enabled inside the native shell.
