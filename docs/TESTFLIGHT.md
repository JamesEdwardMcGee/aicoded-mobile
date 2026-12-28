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

This repo builds for the existing record with **`com.jamesmcgee.vela`**, plus two embedded app extensions: **`com.jamesmcgee.vela.widgets`** (widgets, Live Activities, Control Center) and **`com.jamesmcgee.vela.share`** (Share Sheet). Do not create a new app record or a new version page. `capacitor.config.json`, the Xcode project, `Info.plist` and both iOS workflows use **`com.jamesmcgee.vela`**. Capacitor has one `appId`, so Android uses the same ID. `scripts/patch-ios.mjs` rewrites the generated Xcode project and `Info.plist` to that ID and adds the extension targets.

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
- Re-run of the same workflow run: the run number stays the same but the run attempt rises, so the workflow uses `200` + (`run number` + `100000 × (attempt − 1)`) (first run, second attempt → `200100001`). This prevents a duplicate build number.
- Always read the build number from the run log line `AiCoded version 1.5.0, build ...`.

What the workflow does:

- Generates the Xcode project, checks the committed `resources/icon.png`, and runs `npx @capacitor/assets generate --ios`. It verifies `AppIcon.appiconset/Contents.json` lists `AppIcon-512@2x.png` at 1024×1024, checks that file is 1024×1024 with no alpha, checks the Xcode project uses `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`, then runs `npx cap sync ios`.
- Runs `node scripts/patch-ios.mjs`, which copies the Swift sources from `native/apple/` into `ios/App/`, writes entitlements and extension property lists, patches the app `Info.plist`, and adds the `AiCodedWidgets` and `AiCodedShare` extension targets, bundle IDs, team, entitlements and Embed Foundation Extensions copy phase to `project.pbxproj`.
- Verifies `Info.plist`: bundle ID `com.jamesmcgee.vela`, URL scheme `aicoded`, `ITSAppUsesNonExemptEncryption = false`, microphone and speech recognition texts, `NSSupportsLiveActivities = true`, `NSUserActivityTypes = [uk.co.aicoded.handoff]`, no unused permission keys. It also verifies automatic signing, no manual `CODE_SIGN_IDENTITY`, 6 target build configurations (app + 2 extensions × Debug/Release), the App Group in all three entitlements files and Associated Domains in the app entitlements.
- Writes the `.p8` key from the secret to a private temporary file and validates it as a PEM private key.
- Archives the app unsigned (`CODE_SIGNING_ALLOWED=NO`) for `generic/platform=iOS`, so the archive step needs no development certificate, development profile or registered device. It does not pass `PRODUCT_BUNDLE_IDENTIFIER` on the command line, so each target keeps its own bundle ID.
- Checks the archived `.app`: bundle ID `com.jamesmcgee.vela`, marketing version, build number, Live Activities and Handoff keys, a compiled `AppIcon` inside `Assets.car`, and both embedded app extensions (`PlugIns/AiCodedWidgets.appex` with ID `com.jamesmcgee.vela.widgets`, `PlugIns/AiCodedShare.appex` with ID `com.jamesmcgee.vela.share`, versions and extension point identifiers).
- Signs and exports with `xcodebuild -exportArchive` using `ExportOptions.plist` (`method=app-store-connect`, `destination=upload`, `signingStyle=automatic`, `teamID=UW9RHA37FH`, `manageAppVersionAndBuildNumber=false`), `-allowProvisioningUpdates` and the App Store Connect API key, then uploads to App Store Connect. Xcode creates or reuses the cloud-managed Apple Distribution certificate and the App Store provisioning profiles for the app and both extensions during export.

Upload takes 10–20 minutes. App Store Connect emails you when processing finishes (usually 5–15 minutes). In TestFlight, open the build, answer the export-compliance question if asked (`ITSAppUsesNonExemptEncryption = false`; standard HTTPS/TLS only), add yourself under **Internal Testing**, install TestFlight on your iPhone, accept the invite and install AiCoded.

A tag push such as `ios-v1.5.1` also starts a build.

## 3. Signing and capabilities

- Automatic signing: the Xcode project sets `DEVELOPMENT_TEAM = UW9RHA37FH` and `CODE_SIGN_STYLE = Automatic` for the app and both extensions, with no manual `CODE_SIGN_IDENTITY` override. `xcodebuild archive` runs unsigned (`CODE_SIGNING_ALLOWED=NO`), so archiving needs no development certificate or registered device.
- Distribution signing happens once at export: `-exportArchive` passes `ExportOptions.plist` (`signingStyle=automatic`, `teamID=UW9RHA37FH`), `-allowProvisioningUpdates` and the API key flags. With a **Team API key with Admin access**, Xcode creates or reuses the cloud-managed Apple Distribution certificate and the App Store provisioning profiles. An Individual key cannot use provisioning endpoints.
- `ExportOptions.plist` has no `provisioningProfiles` entry. That entry is for manual signing only.
- Entitlements:
  - App (`com.jamesmcgee.vela`): App Group `group.com.jamesmcgee.vela`, Associated Domains `applinks:aicoded.co.uk`.
  - Widgets (`com.jamesmcgee.vela.widgets`): App Group `group.com.jamesmcgee.vela`.
  - Share Sheet (`com.jamesmcgee.vela.share`): App Group `group.com.jamesmcgee.vela`.
- App Groups and Associated Domains are capabilities on the App IDs. Automatic signing attempts to register the App Group, the extension bundle IDs and the capabilities with the Admin API key. If export fails with a provisioning or entitlement error (for example “Provisioning profile doesn't include the application-groups entitlement” or “doesn't include the associated-domains entitlement”):
  1. In Apple Developer → Certificates, Identifiers & Profiles → Identifiers → App Groups, create `group.com.jamesmcgee.vela` if it is missing.
  2. In Identifiers → App IDs, open `com.jamesmcgee.vela` and enable **App Groups** (`group.com.jamesmcgee.vela`) and **Associated Domains**. Create `com.jamesmcgee.vela.widgets` and `com.jamesmcgee.vela.share` if they do not exist and enable **App Groups** on both, then rerun the workflow.
- Microphone and speech recognition need only their usage strings. Notification permission is requested in the app (Settings → Apple features) with `UNUserNotificationCenter`; no permission string is needed. Push Notifications, Sign in with Apple and Wallet are not used.
- Universal Links need the Associated Domains entitlement plus `https://aicoded.co.uk/.well-known/apple-app-site-association` with `UW9RHA37FH.com.jamesmcgee.vela`. That file and the `Content-Type: application/json` header are part of the website.

## 4. After a build

- Website changes need no new build: the app loads `https://aicoded.co.uk`. Siri, widget, Live Activity, Share Sheet, Spotlight, Handoff and reminder behaviour is implemented in the website (`src/lib/apple.ts`, `src/lib/deeplink.ts`, `src/agent/AgentApp.tsx`) and in the native shell (`native/apple/`).
- Shell changes (icon, splash, permissions, plugins, entitlements, Swift sources under `native/apple/`, `scripts/patch-ios.mjs`, `capacitor.config.json`, workflows) need a new run. Raise the marketing version above the last one (for example `1.5.1`); the build number rises on its own.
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

## Apple features in the native shell

| Feature | Native file(s) | How it works |
| --- | --- | --- |
| Siri, App Shortcuts, Action Button | `native/apple/AppIntents.swift` | Ask AiCoded answers aloud in Siri with a short reply from `op=quick-ask` using the account’s signed device token, without opening the app. Navigation intents save a pending action in the app group and open the app. Check Daily Usage reads the account-wide total for today from `op=usage-public`; Check Agent and Stop Agent call the live status endpoint directly. |
| Widgets (Agent Status, Today’s Usage, Daily Summary, Ask AiCoded, AiCoded Recents; Small, Medium, Large, Lock Screen, StandBy) | `native/apple/AiCodedWidgets.swift`, `AiCodedMoreWidgets.swift`, `Shared.swift` | WidgetKit shows the grey Agent Status widget, today’s account-wide requests/tokens/input/output/cost/top model with context %, today and 7-day summaries, preset “Ask AiCoded” prompts, and recent chats/reminders/quick actions. Usage and Summary widgets fetch `op=usage-public` with the signed device token; timelines refresh about every 45 s while an agent runs and 15–30 minutes otherwise (iOS chooses the exact time). |
| Live Activities and Dynamic Island | `native/apple/LiveActivityAttributes.swift`, `AiCodedWidgets.swift`, `AppleFeaturesPlugin.swift` | ActivityKit starts/updates/ends an activity with task, step, live elapsed timer, context % bar and Stop button. The Dynamic Island shows the timer in the compact view and timer + context % when expanded. The open app mirrors a run from the website or desktop app. |
| Live status sync (website/desktop → phone) | `src/lib/liveAgent.ts` (website), `server/live.js` (website), `Shared.swift` | Browser publishes live status to `/api/agent?op=live-put`; widgets/Siri read it with a signed token (`op=live-public`) and can request a stop (`op=live-stop`). The browser checks for stop requests on each 7-second heartbeat. No APNs push key is used. |
| Control Center (iOS 18+) | `native/apple/ControlIntents.swift`, `AiCodedWidgets.swift` | New Chat and Ask AiCoded intents are compiled into both the app and widget extension targets, save a pending action, and return `OpenURLIntent` for `https://aicoded.co.uk/new` or `/ask`. |
| Share Sheet | `native/apple/ShareViewController.swift` | Reads shared text or links, lets the user edit, saves pending share text and opens `aicoded://share`. |
| Handoff | `App.swift`, `AppleFeaturesPlugin.swift` | `NSUserActivity` `uk.co.aicoded.handoff` with the chat URL; continues on another Apple device. |
| Spotlight | `AppleFeaturesPlugin.swift` | Indexes up to 12 chat titles with CoreSpotlight; opens `aicoded://chat/<id>`. |
| Local reminder alerts | `AppleFeaturesPlugin.swift` | Schedules up to 20 upcoming `UNUserNotificationCenter` alerts only after the user enables them in Settings → Apple. |
| Widget token and reloads | `AppleFeaturesPlugin.swift` | `setLiveConfig` saves the signed device token from the signed-in website into the app group and reloads widgets; `reloadWidgets` reloads all timelines from Settings → Apple. |
| Haptics | `AppleFeaturesPlugin.swift` | Light impact when starting; success/error notification feedback when a reply finishes. |
| Universal Links | `App.entitlements`, `App.swift`, website AASA | `https://aicoded.co.uk/chat/*`, `/library`, `/applets`, `/new`, `/ask`, `/share`, `/settings/apple` open the app. |

Minimum iOS version is 17.0. Control Center controls appear on iOS 18 and later. The app group holds only titles, counts and pending text; it does not hold chat messages, API keys or account tokens.

## Permissions and app identity

`scripts/patch-ios.mjs` keeps only the permissions the app uses:

- Microphone: `NSMicrophoneUsageDescription` — "AiCoded uses the microphone when you tap the mic to dictate a prompt."
- Speech recognition: `NSSpeechRecognitionUsageDescription` — "AiCoded turns speech into text when you use dictation."

Unused permission keys (Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID, calendars, reminders usage strings, HomeKit, Apple Music, tracking) are removed if a template ever includes them. Display name is AiCoded; `CFBundleURLName` is `com.jamesmcgee.vela`; `aicoded://` deep links are kept; `NSSupportsLiveActivities = true` and `NSUserActivityTypes = [uk.co.aicoded.handoff]` are added.

## Troubleshooting

- **Missing GitHub secrets**: add the four secrets above and rerun.
- **Signing certificate or profile error**: the archive is unsigned, so signing errors come from the export step. Use a Team App Store Connect API key with Admin access; confirm `APPLE_TEAM_ID` is `UW9RHA37FH` and the App Store Connect record uses `com.jamesmcgee.vela`. For entitlement errors, follow section 3 to register the App Group and enable capabilities.
- **Agreement or entity error**: finish pending agreements, tax and banking details in App Store Connect.
- **Version rejected**: type `1.5.0` or higher in the workflow input.
- **Duplicate build number**: do not edit the workflow number. A new workflow run has a new run number; a re-run of the same run has a new attempt and gets a higher build number. If a build number was already uploaded outside this workflow, run the workflow again (new run number).
- **New Xcode version fails**: read the last 40 lines of the `Archive, export and upload to TestFlight` step.
- **Siri phrases or widgets missing on a device**: install a build that includes the extensions, open the app once, then check Settings → Apple in the app for the enable steps. Siri and widget suggestions can take a few minutes to refresh.

## Deep links and web URLs

- `capacitor.config.json` loads `https://aicoded.co.uk`. `allowNavigation` allows only `aicoded.co.uk` and `*.aicoded.co.uk`. Other http(s) links open in the system browser (Safari), not in an in-app browser.
- `aicoded://` deep links: `aicoded://new`, `aicoded://ask?q=...`, `aicoded://chat/<id>`, `aicoded://library`, `aicoded://applets`, `aicoded://share`, `aicoded://settings/apple`, with `CFBundleURLName` set to `com.jamesmcgee.vela`.
- Universal Links are enabled for `aicoded.co.uk`: `https://aicoded.co.uk/.well-known/apple-app-site-association` lists `UW9RHA37FH.com.jamesmcgee.vela` for `/chat/*`, `/library`, `/applets`, `/new`, `/ask`, `/share` and `/settings/apple`. The website serves the file with `Content-Type: application/json`. If Universal Links stop working after a site change, check that the file is still reachable at that exact path with no redirect and that the Associated Domains entitlement is in the signed build.
- Android declares https app links for `aicoded.co.uk`; they verify once `https://aicoded.co.uk/.well-known/assetlinks.json` lists the Android signing-key fingerprint.
