# App Review notes

Paste the relevant text into **App Review Information** in App Store Connect when the build is submitted.

## Demo account

Create a free AiCoded account before submitting and put the email and password in the **Sign-in required** fields. Do not use a personal account.

Suggested note for the reviewer:

> AiCoded requires a free account. Use the demo account above. Tap **Settings → Account → Delete account** to test account deletion; it removes the login and all synced data immediately. The app loads the live AiCoded service at aicoded.co.uk in a native iOS shell. Website updates ship instantly without an app update.

## What the app does

AiCoded is an AI coding and app-building assistant. Users chat with an AI agent that can write code, build small web apps and applets, save them to a library, and sync chats and settings across devices. The iOS app is the native shell for the same service as the website: same account, same data, same features.

Native iOS integration:

- Home-screen app with a custom icon and light/dark splash screen.
- Safe-area layout, status bar that matches the website theme, and native splash screen.
- Links to third-party sites open in the system browser so the app stays on AiCoded.
- `aicoded://` deep links open the matching screen (for example `aicoded://library`).
- Microphone, speech recognition and photo library are used only when the user chooses dictation or attaches an image.

## App privacy answers (suggested)

Data linked to the user (used for app functionality only, not tracking):

- Contact info: email address, optional display name.
- User content: prompts, chats, generated code, saved library items and applets, uploaded images and optional vault entries.
- Identifiers: account ID and session cookies.
- Usage data: basic request and sync timestamps needed to operate the service.

Data not collected by the native shell: location, contacts, browsing history, advertising identifiers, purchases.

Third-party processing: prompts are sent to the AI model provider selected for the request so the service can answer, and account/sync data is stored with the service's hosting and database providers. See the privacy page: https://aicoded.co.uk/trust?tab=privacy.

## Export compliance

`Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`. The app only uses standard HTTPS/TLS.

## Guideline 4.2 note

If the reviewer asks about minimum functionality, explain that the app is the owner's own service in a native shell with native icon, splash, browser handoff, deep links and shared cross-device sync, and that the same service is the website at aicoded.co.uk.
