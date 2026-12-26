# App Review notes

Paste the relevant text into **App Review Information** in App Store Connect when the build is submitted.

## Demo account

Use the AiCoded demo account prepared for App Review:

- Email: `jamesmcgee668+appreview@gmail.com`
- Password: enter it in the App Store Connect **Sign-in required** fields (the password is not stored in this repository)

Suggested note for the reviewer:

> AiCoded requires a free account. Use the demo account above. Tap **Settings → Account → Delete account** to test account deletion; it removes the login and all synced data immediately, including the demo account itself. The app loads the live AiCoded service at aicoded.co.uk in a native iOS shell. Website updates ship instantly without an app update.

## What the app does

AiCoded is a free AI coding and app-building assistant for iPhone and iPad. It is the same service as aicoded.co.uk in a native shell: same account, same data, same features.

- Free AI models (OpenCode Zen and OpenRouter free models) and bring-your-own API keys (OpenAI, Google Gemini, Anthropic, xAI Grok and others).
- Signed-in accounts get free messages every day; guests can try the app a few times before signing in.
- Chat with an AI agent that plans, searches the web and builds web apps and applets, with live HTML previews, a library of saved projects, prompt queue, token usage and dictation.
- Connect tools and MCP servers.
- Sync chats, settings, applets, library items and the key vault across phone, tablet and computer.

Native iOS integration:

- Home-screen app with a custom icon and light/dark splash screen.
- Safe-area layout, status bar that matches the website theme, and native splash screen.
- Links to external websites open in an in-app Safari view (`@capacitor/browser`, SFSafariViewController).
- `aicoded://` deep links open the matching screen (for example `aicoded://library`).
- Microphone and speech recognition are used only when the user chooses dictation.

## App privacy answers (App Store Connect)

App Privacy questionnaire answers:

| Data type | Linked to the user? | Used for tracking? | Purpose |
| --- | --- | --- | --- |
| Email address | Yes | No | App functionality (account and sign-in) |
| Name | Yes | No | App functionality (optional display name) |
| Other User Content | Yes | No | App functionality (prompts, chats, generated code, saved library items and applets, vault entries, attached text or code files) |
| User ID | Yes | No | App functionality (account ID and session) |
| Other Usage Data | Yes | No | App functionality (request and sync timestamps) |

Data not collected by the native shell: location, contacts, browsing history, advertising identifiers, purchases, photos, health and fitness data.

Third-party processing: prompts are sent to the AI model provider selected for the request so the service can answer, and account/sync data is stored with the service's hosting and database providers. See the privacy page: https://aicoded.co.uk/trust?tab=privacy.

## Age rating

Suggested: **16+**. The app is not a general-purpose browser, but external links open in an in-app Safari view, and the AI can generate text on any topic. In App Store Connect, answer **Yes** to the in-app browser / unrestricted web access question, and pick 16+ for that reason.

## Export compliance

`Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`. The app only uses standard HTTPS/TLS.

## Guideline 4.2 note

If the reviewer asks about minimum functionality, explain that the app is the owner's own service in a native shell with native icon, splash, browser handoff, deep links and shared cross-device sync, and that the same service is the website at aicoded.co.uk. The iOS bundle ID is `com.jamesmcgee.vela`.
