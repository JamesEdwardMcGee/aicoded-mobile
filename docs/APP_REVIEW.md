# App Review notes

Use these answers in **App Review Information** and **Review Notes** in App Store Connect. The canonical field sheet is `store/APP_STORE_FIELDS.md`; keep both in sync.

## Demo account

- **Sign-in required:** Yes
- **Email:** `appreview@aicoded.co.uk`
- **Password:** type it yourself from the private file kept outside this repository (`appstore-demo-account.txt`). Never commit it.

The account exists, the email is confirmed, sign-in works, and an agent is configured so the reviewer can send a prompt immediately. Do not delete this account. Account deletion works the same way on any account and was tested with a separate throwaway account.

Suggested **Review Notes**:

> AiCoded is a free AI coding and app-building assistant. Sign in with the demo account above. The app loads the owner's own service at https://aicoded.co.uk in a native iOS shell: the same account, data and features as the website, plus native icon, splash screen, safe areas, status bar, deep links and dictation permissions.
>
> What to try:
> 1. Tap **New chat**, type "Build a tip calculator as a web app", and send. The agent replies and shows a live preview. Open the preview, then find the project in **Library**.
> 2. Open **Settings → Account** to see profile settings. Account deletion is at **Settings → Account → Delete account** (type `DELETE`). Please do not delete the demo account; deletion was verified with a throwaway account and works the same way on any account.
> 3. Optional: create a free account with your own email to test account deletion end to end.
> 4. Any external web link opens in the system browser (Safari), not inside the app.
>
> Free messages are provided through free AI models; users may also add their own API keys. AI output can be wrong or unsuitable; users can report content or problems to jamesmcgee668@gmail.com. There is no user-to-user chat or social feed. No payment, purchase or subscription is required.

## What the app does

AiCoded is a free AI coding and app-building assistant for iPhone and iPad. It is a Capacitor shell around the owner's own service at https://aicoded.co.uk; website updates ship without an app update.

- Chat with an AI agent that plans, searches the web and builds web apps and applets, with live HTML previews, a library of saved projects, prompt queue, token usage and dictation.
- Free AI models (OpenCode Zen and OpenRouter free models) and bring-your-own API keys (OpenAI, Google Gemini, Anthropic, xAI Grok and others).
- Signed-in accounts get free messages every day; guests can try a few times before signing in.
- Connect tools and MCP servers.
- Sync chats, settings, applets, library items and the key vault across phone, tablet and computer.
- Sign in is email and password only. There is no Sign in with Apple, Google or other third-party login.
- Account deletion is inside the app: **Settings → Account → Delete account**.

Native iOS integration (for guideline 4.2 questions):

- Home-screen app with the new AiCoded icon (1024×1024, no alpha) and native splash screen.
- Safe-area layout, status bar that follows the website theme, and native splash hiding after load.
- External http(s) links open in the system browser (Safari), not in an in-app browser.
- `aicoded://` deep links open the matching screen (for example `aicoded://library`) via `@capacitor/app`.
- Microphone and speech recognition are used only when the user chooses dictation.
- Plugins: `@capacitor/core`, `@capacitor/ios`, `@capacitor/app`, `@capacitor/splash-screen`, `@capacitor/status-bar`. The unused in-app browser plugin was removed.
- Cross-device sync through the user's AiCoded account.

The app is not a generic website wrapper or browser: it is the owner's own service in a native shell with native lifecycle handling, deep links, dictation permissions, icon, splash and sync. If the reviewer raises guideline 4.2, explain this and point to the native features above.

## App privacy answers (App Store Connect)

No analytics SDK, no crash-reporting SDK and no advertising SDK. No data is used for tracking. No data is sold or shared with data brokers. Service providers (hosting, database, AI model providers) process data only to run the service.

| Data type | Linked to the user? | Used for tracking? | Purpose |
| --- | --- | --- | --- |
| Email Address | Yes | No | App Functionality (account and sign-in) |
| Name | Yes | No | App Functionality (optional display name) |
| Other User Content | Yes | No | App Functionality (prompts, chats, generated code, saved library items and applets, vault entries, attached text or code files) |
| Photos or Videos | Yes | No | App Functionality (only images the user chooses to attach or upload) |
| Audio Data | No | No | App Functionality (dictation audio is processed for speech-to-text in real time and is not stored by AiCoded) |
| Customer Support | No | No | App Functionality (support emails you send; not linked to app activity) |
| User ID | Yes | No | App Functionality (account ID and session) |
| Product Interaction | Yes | No | App Functionality (request and sync timestamps, feature use needed to run the service) |

Remove Vela's old entries: coarse location, performance data, other diagnostic data, other data. Data not collected by AiCoded: precise or coarse location, contacts, browsing history, advertising identifiers, purchases, health and fitness data, financial info, search history, sensitive info.

Third-party processing: prompts go to the selected AI model provider to produce a reply; account and sync data are stored with the service's hosting and database providers (Supabase, Vercel, Cloudflare). See https://aicoded.co.uk/trust?tab=privacy.

## Age rating

Suggested result: **13+** (12+ on older iOS versions), Vietnam 12+, Brazil A12, Korea 12+.

Key questionnaire answers:

- User-Generated Content: **Yes** (published applets and share links).
- Messaging and Chat: **No** (AI chat only, no user-to-user chat).
- Social Media: **No** (no feed, follows, likes or comments; if the Applets gallery with open counts is treated as a discovery feed, answer Yes instead, which gives Brazil A16, Vietnam 16+, Korea 15+).
- Unrestricted Web Access: **No** (external links open in Safari; Agent web search is server-side; no in-app browser).
- Shared Location: **No**. Dating: **No**. Advertising: **No**. Contests: **No**. Gambling: **No**. Loot Boxes: **No**. Parental Controls/Age Assurance: **No**.
- Content descriptors: Profanity/Crude Humor, Horror/Fear, Suggestive/Sexual content, Cartoon or Fantasy Violence, Realistic Violence, Weapons, Medical/Treatment Information, Alcohol/Tobacco/Drug Use = **Infrequent/Mild**. Prolonged graphic violence = **None**. Wellness Topics = **Yes** (Infrequent/Mild). Simulated Gambling = **None**.

Not legal advice: answer the questionnaire truthfully for the current app content. See `store/APP_STORE_FIELDS.md` section E for details.

## Export compliance and signing

`Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`. The app only uses standard HTTPS/TLS. No special capability or entitlement is enabled. The TestFlight workflow archives unsigned and uses automatic distribution signing at export with team `UW9RHA37FH` and bundle ID `com.jamesmcgee.vela`.

## AI content and moderation

AI output is generated by third-party models. The service does not publish AI content to other users automatically; users choose what to save or share. There is no in-app report or block button for AI output yet (a gap under guideline 1.2); users can report harmful output to jamesmcgee668@gmail.com and the owner reviews reports. Do not claim an in-app reporting button exists. Add a Report button before submission if possible.

## App Review contact

James McGee, jamesmcgee668@gmail.com. Add a phone number that is reachable during review.
