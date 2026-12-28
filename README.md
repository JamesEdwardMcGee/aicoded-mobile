# AiCoded mobile

Capacitor shell for the AiCoded iOS and Android apps. It loads the live website **https://aicoded.co.uk** so app updates ship with the website. Accounts, chats, library, applets and sync are the same as the website.

The iOS app also has native Apple features: Siri and App Shortcuts, Home Screen / Lock Screen / StandBy widgets, Live Activities and Dynamic Island, Control Center controls, a Share Sheet extension, Handoff, Spotlight search, local reminder notifications, haptics and Universal Links.

## IDs and signing

| Item | Value | Where it is set |
| --- | --- | --- |
| iOS app bundle ID (existing App Store Connect record 6811132796, SKU `vela-ios`) | `com.jamesmcgee.vela` | `appId` in `capacitor.config.json`, `IOS_BUNDLE_ID` in both workflows, and `scripts/patch-ios.mjs` (Xcode project + `Info.plist`) |
| Widget extension bundle ID | `com.jamesmcgee.vela.widgets` | `scripts/patch-ios.mjs` |
| Share Sheet extension bundle ID | `com.jamesmcgee.vela.share` | `scripts/patch-ios.mjs` |
| App Group (all three targets) | `group.com.jamesmcgee.vela` | Entitlements written by `scripts/patch-ios.mjs` |
| Associated Domains (app target) | `applinks:aicoded.co.uk` | `App/App.entitlements` written by `scripts/patch-ios.mjs` |
| Android application ID | `com.jamesmcgee.vela` | Same `appId` in `capacitor.config.json` (Capacitor uses one app ID) |
| Apple Team ID | `UW9RHA37FH` | `IOS_TEAM_ID` in both workflows and `DEVELOPMENT_TEAM` in the Xcode project |
| Minimum iOS version | 17.0 | `IPHONEOS_DEPLOYMENT_TARGET` in the Xcode project (Control Center controls need iOS 18) |

Signing is automatic (`CODE_SIGN_STYLE = Automatic`, no manual `CODE_SIGN_IDENTITY`). The TestFlight workflow archives unsigned, then signs and uploads at export with the App Store Connect API key and `-allowProvisioningUpdates`; Xcode creates or reuses the distribution certificate and App Store profiles for the app and both extensions. The app group and associated-domains capabilities are in the entitlements files, so Xcode enables them on the App IDs during automatic signing. If the Apple Developer portal does not yet have the App Group `group.com.jamesmcgee.vela`, create it under Identifiers → App Groups (or let Xcode register it with the Admin API key), then rerun. See `docs/TESTFLIGHT.md`.

## Apple features

Native code lives in `native/apple/` and is copied into the generated Xcode project by `scripts/patch-ios.mjs` after `npx cap sync ios`. `ios/` is generated on every CI run and is not committed. The website side is in the main website repo (`src/lib/apple.ts`, `src/lib/deeplink.ts`, `src/agent/AppleSection.tsx`, `src/agent/AgentApp.tsx`); in a browser those calls are safe no-ops.

- **Siri, Shortcuts and the Action Button** — App Intents in `AppIntents.swift`: “Ask AiCoded” answers aloud in Siri with a short reply from `/api/agent?op=quick-ask` using the account’s signed device token, without opening the app. “Ask AiCoded this”, “Ask AiCoded about this”, New Chat, Open Library, Open Applets, Check Daily Usage, Check Agent Status and Stop Agent are also registered in `AiCodedShortcuts`. New Chat/Library/Applets open the app and the website consumes the pending request from the app group, so they use the same account, models and history. Check Daily Usage reads the account-wide total for today from `op=usage-public` (summed across devices); Check Agent and Stop Agent call the live status endpoint directly.
- **Widgets** — `AiCodedWidgets.swift` and `AiCodedMoreWidgets.swift` (WidgetKit) have five widget kinds, each in Small, Medium, Large and Lock Screen/StandBy sizes where supported: **Agent Status** (running task, live timer, current step, context % bar and Stop button), **Today’s Usage** (total requests, tokens, input/output tokens, cost, top model and live context for today across every device), **Daily Summary** (what was worked on today and in the last seven days), **Ask AiCoded** (preset prompts that open `aicoded://ask?q=…`), and **AiCoded Recents** (recent chats with relative times, today and 7-day totals, reminders and quick links). Widgets read live status from `op=live-public` and today’s account total from `op=usage-public` with the signed device token in the `Authorization: Bearer` header (never in the URL). While an agent runs the timeline asks iOS to refresh about every 45 seconds; otherwise it refreshes every 15–30 minutes, and iOS chooses the exact time. With no push key, no APNs push is sent.
- **Live Activities and Dynamic Island** — shown while a reply streams or an agent runs (on the phone, or mirrored from the website/desktop app while the app is open): task, current step, a live elapsed timer, context % bar and a Stop button. The compact Dynamic Island shows the live timer; the expanded view shows the timer, context %, task and step. Ended with a final elapsed/context state for 8 seconds when the reply stops. `NSSupportsLiveActivities` is set in the app and widget property lists.
- **Live agent status across devices** — `src/lib/liveAgent.ts` (website) publishes a small status record with the signed-in cookie to `/api/agent?op=live-put` (stored in the account’s Supabase sync items as `live:agent`). The phone reads it with the signed device token in the `Authorization` header (`op=live-public`) and can request a stop (`op=live-stop`); the browser checks for a stop request on each 7-second heartbeat and aborts the run. Idle devices never publish an inactive record, so opening the iPhone app cannot overwrite a run on the computer. Records older than 120 seconds show as Offline; signing out clears the device token and the live cache.
- **Control Center controls (iOS 18+)** — New Chat and Ask AiCoded use `ControlIntents.swift`, compiled into both the app and widget extension targets. They save a pending action and return an `OpenURLIntent` for `https://aicoded.co.uk/new` or `/ask` (universal links listed in the AASA file), so the buttons actually open the app on the right screen.
- **Share Sheet** — `AiCodedShare/ShareViewController.swift`: share text or a link from Safari, Notes or any app; edit it and tap Ask AiCoded to open a new chat with the text in the composer.
- **Handoff** — `NSUserActivity` type `uk.co.aicoded.handoff` with the open chat’s `https://aicoded.co.uk/chat/<id>` URL. Handoff on another Apple device signed into the same Apple Account opens that chat in the AiCoded app (or the website).
- **Spotlight** — the app indexes up to 12 recent chat titles with CoreSpotlight; tapping a result opens `aicoded://chat/<id>`.
- **Local reminder alerts** — when the user turns on reminder alerts in Settings → Apple, up to 20 upcoming reminders are scheduled as local `UNUserNotificationCenter` notifications. No reminder alerts are scheduled until permission is granted.
- **Universal Links** — `https://aicoded.co.uk/chat/*`, `/library`, `/applets`, `/new`, `/ask`, `/share` and `/settings/apple` open the app via the Associated Domains entitlement and the website's `/.well-known/apple-app-site-association` (`UW9RHA37FH.com.jamesmcgee.vela`). Other http(s) links open in the phone browser.
- **Haptics** — light impact on starting a chat and success/error feedback when a reply finishes.

Privacy: the app group stores chat titles (first 12), active chat id/title, today’s request, token, cost and top-model totals, today and last-7-days chat digests, reminder titles and due times, the live agent status cache (short task title, step, model, timings and context counts), a signed device token used only to read live status, read usage and request a stop for this account, and any pending Siri prompt or shared text until the app consumes it. Chat messages, API keys and account passwords never go into the app group, widgets or Spotlight index; the signed live token never appears in widgets, Live Activities or Spotlight.

## URLs and links

- App URL: `https://aicoded.co.uk`
- `allowNavigation`: `aicoded.co.uk`, `*.aicoded.co.uk` only. Other http(s) links open in the phone browser (Safari / Chrome), not in an in-app browser.
- App deep links: `aicoded://` with `CFBundleURLName` = `com.jamesmcgee.vela`. Routes: `aicoded://new`, `aicoded://ask?q=...`, `aicoded://chat/<id>`, `aicoded://library`, `aicoded://applets`, `aicoded://share`, `aicoded://settings/apple`. The website also accepts `?prompt=`, `?new=1` and `/settings/apple` for widget, Siri and notification links.
- Universal Links: `https://aicoded.co.uk/.well-known/apple-app-site-association` (JSON, no redirects) lists `UW9RHA37FH.com.jamesmcgee.vela` for `/chat/*`, `/library`, `/applets`, `/new`, `/ask`, `/share` and `/settings/apple`.
- Android https app links need `/.well-known/assetlinks.json` on the site.
- No URL or asset in this repo points to Vela or any host other than `aicoded.co.uk`.

## App icon

The app icon is the new AiCoded orb: white square (`#ffffff`), dark circle (`#18181b`, centre 512,512, radius 480), two light eyes (`#f4f4f5`), 1024×1024, square, no rounded corners and no transparency. The same icon is used on the website.

- `resources/icon.png` is the committed master: 1024×1024 PNG, square, RGB, no alpha channel. `store/app-icon-1024.svg` is the vector reference.
- `node scripts/make-assets.mjs` checks the PNG (format, size, no alpha) and copies it to `assets/icon-only.png`, plus splash and Android foreground images.
- `npx @capacitor/assets generate --ios` produces `ios/App/App/Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha). The workflows check the `AppIcon.appiconset` files and the compiled `AppIcon` in the built `Assets.car`.

## Permissions, entitlements and export compliance

Only microphone and speech recognition usage strings are declared for dictation:

- `NSMicrophoneUsageDescription`: "AiCoded uses the microphone when you tap the mic to dictate a prompt."
- `NSSpeechRecognitionUsageDescription`: "AiCoded turns speech into text when you use dictation."

Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID, reminders, calendars, HomeKit, Apple Music and tracking permission keys are removed. Local reminder notifications use `UNUserNotificationCenter` and ask for notification permission in Settings → Apple features; they need no usage string. `Info.plist` sets `ITSAppUsesNonExemptEncryption = false` (HTTPS/TLS only), `NSSupportsLiveActivities = true` and `NSUserActivityTypes = [uk.co.aicoded.handoff]`. Entitlements files add the App Group to the app, widgets and Share Sheet, and Associated Domains to the app.

## Scripts

- `npm run add:ios` / `npm run add:android` — generate the native project (folders are ignored by git).
- `npm run assets:source` — run `scripts/make-assets.mjs`.
- `npm run assets` — make assets and run `@capacitor/assets generate`.
- `npm run patch:ios` — patch `Info.plist`, write entitlements, copy `native/apple/` Swift sources and add the widget and Share Sheet targets to the Xcode project (`IOS_BUNDLE_ID`, `APPLE_TEAM_ID`/`IOS_TEAM_ID`; defaults `com.jamesmcgee.vela` and `UW9RHA37FH`). Run after `npx cap sync ios`.
- `npm run patch:android` — Android permissions and deep links.
- `npm run sync` — `npx cap sync`.

The iOS workflows run `npx cap add ios` → assets → `npx cap sync ios` → `node scripts/patch-ios.mjs` → checks → build/archive. Do not run `cap sync ios` after `patch-ios.mjs` without running the patch again if Capacitor updates native files.

## TestFlight

Follow `docs/TESTFLIGHT.md`. In short: the four Apple secrets (`APPLE_TEAM_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_KEY`) are already set. Run **Actions → Build and upload to TestFlight → Run workflow** on `main` with marketing version **`1.5.0`**. The build number is `200` + the workflow run number; read the preflight log line `AiCoded version 1.5.0, build ...` for the exact number. A re-run of the same workflow run gets a higher unique number. The `1.5.0` version page is already filled in App Store Connect; attach the new build to it when you submit. Do not create a new app record.

No secrets, keys, cookies or passwords are stored in this repository. TestFlight secrets live in GitHub Actions secrets. The demo account password is kept outside the repo.

## Review and listing docs

- `docs/APP_REVIEW.md` — App Review notes, native features, moderation, privacy answers.
- `store/APP_STORE_FIELDS.md` — filled App Store Connect field sheet.
- `store/listing.md` — App Store listing text.
