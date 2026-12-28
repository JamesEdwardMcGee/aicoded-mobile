# App Review notes

Use these answers in **App Review Information** and **Review Notes** in App Store Connect. The canonical field sheet is `store/APP_STORE_FIELDS.md`; keep both in sync.

## Demo account

- **Sign-in required:** Yes
- **Email:** `appreview@aicoded.co.uk`
- **Password:** type it yourself from the private file kept outside this repository (`appstore-demo-account.txt`). Never commit it.

The account exists, the email is confirmed, sign-in works, and an agent is configured so the reviewer can send a prompt immediately. Do not delete this account. Account deletion works the same way on any account and was tested with a separate throwaway account.

Suggested **Review Notes**:

> AiCoded is a free AI coding and app-building assistant. Sign in with the demo account above. The app loads the owner's own service at https://aicoded.co.uk in a native iOS shell: the same account, data and features as the website, plus native Apple features: Siri and App Shortcuts, widgets, Live Activities and Dynamic Island, Control Center controls, a Share Sheet extension, Handoff, Spotlight, local reminder alerts, haptics and Universal Links.
>
> What to try:
> 1. Tap **New chat**, type "Build a tip calculator as a web app", and send. The agent replies and shows a live preview; a Live Activity with the reply progress, live timer, context % and Stop button appears on the Lock Screen and in the Dynamic Island. Open the preview, then find the project in **Library**.
> 2. Open **Settings → Apple features** to see the available features and steps. Turn on **Reminder alerts** there if you want local reminder notifications (optional). Tap **Reload widgets** to refresh the widgets.
> 3. Add a widget from the Home Screen, Lock Screen or StandBy gallery: **Agent Status** (a grey box with the task, live timer, current step, context % and Stop button), **Today & Context** (today's requests/tokens and context %) or **AiCoded Recents** (recent chats, reminders and quick links). Sign in on the website or desktop app and start a task to see live status in the grey Agent Status widget, Siri and the Live Activity.
> 4. Say to Siri: "Hey Siri, ask AiCoded this" (or "ask AiCoded about this") and give a prompt when Siri asks; also try "Hey Siri, ask AiCoded", "check AiCoded agent", "stop AiCoded agent", "New chat in AiCoded", "Open AiCoded Library" and "Check AiCoded usage". You can also use the Shortcuts app. On iOS 18 you can also add the New Chat and Ask AiCoded Control Center controls.
> 5. Share text or a link from Safari or Notes to **AiCoded** using the Share Sheet, edit it and tap **Ask AiCoded** to open a new chat with that text.
> 6. Search Spotlight for an AiCoded chat title to open it; open `https://aicoded.co.uk/library` or an `aicoded://` link to test Universal Links and deep links. With another Apple device signed into the same Apple Account and Handoff enabled, continue the open chat from the Dock or App Switcher.
> 7. Open **Settings → Account** to see profile settings. Account deletion is at **Settings → Account → Delete account** (type `DELETE`). Please do not delete the demo account; deletion was verified with a throwaway account and works the same way on any account.
> 8. Optional: create a free account with your own email to test account deletion end to end.
> 9. Any other external web link opens in the system browser (Safari), not inside the app.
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

- Home-screen app with the new AiCoded icon (1024×1024, no alpha), native splash screen, safe-area layout and status bar that follows the website theme. Minimum iOS version is 17.0.
- **Siri, Shortcuts and the Action Button**: App Intents and App Shortcuts for Ask AiCoded (with a prompt, including “Ask AiCoded this” and “Ask AiCoded about this”), New Chat, Open Library, Open Applets, Check Daily Usage, Check Agent Status and Stop Agent. Ask/New Chat/Library/Applets open the app and hand the prompt or action to the website through the app group; Check/Stop Agent call the live status endpoint directly.
- **Widgets**: WidgetKit Small, Medium and Large Home Screen widgets, Lock Screen inline/rectangular/circular widgets and StandBy, in three kinds: **Agent Status** (grey box with task, live timer, step, context % bar and Stop button), **Today & Context** (today's requests/tokens and context %) and **AiCoded Recents** (up to 12 recent chat titles, reminders and quick links). The Agent Status widget refreshes about every 45 seconds while an agent runs (iOS sets the exact timing) and shows Offline when no update arrives for 120 seconds.
- **Live Activities and Dynamic Island**: ActivityKit shows the task, current step, live elapsed timer, context % bar and Stop button while a reply streams or an agent runs, then ends with a final state. The compact Dynamic Island shows the timer; expanded shows timer, context %, task and step. The open app can mirror a run from the website or desktop app.
- **Control Center controls (iOS 18+)**: New Chat and Ask AiCoded controls.
- **Share Sheet extension**: share text or a link from Safari, Notes or other apps, edit it, and open it in a new AiCoded chat.
- **Handoff**: `NSUserActivity` type `uk.co.aicoded.handoff` with the open chat URL continues the chat on another Apple device signed into the same Apple Account.
- **Spotlight**: up to 12 recent chat titles are indexed with CoreSpotlight; tapping a result opens that chat.
- **Local reminder alerts**: optional `UNUserNotificationCenter` notifications for up to 20 upcoming reminders, enabled only by the user in Settings → Apple features. No reminder alert is scheduled before permission is granted.
- **Haptics**: light impact when starting a chat; success/error feedback when a reply finishes.
- **Universal Links and deep links**: `https://aicoded.co.uk/chat/*`, `/library` and `/applets` open in the app via Associated Domains and the site's `apple-app-site-association`; `aicoded://new`, `aicoded://ask?q=`, `aicoded://chat/<id>`, `aicoded://library`, `aicoded://applets`, `aicoded://share` and `aicoded://settings/apple` also work. Other external http(s) links open in the system browser (Safari), not in an in-app browser.
- Microphone and speech recognition are used only when the user chooses dictation.
- Plugins: `@capacitor/core`, `@capacitor/ios`, `@capacitor/app`, `@capacitor/splash-screen`, `@capacitor/status-bar`, plus the app's own `AppleFeaturesPlugin` (widgets, Live Activities, Spotlight, Handoff, notification permission/scheduling, haptics and pending Siri/Share requests). The unused in-app browser plugin was removed.
- Cross-device sync through the user's AiCoded account.
- Privacy: the app group stores chat titles (first 12), active chat id/title, today's request and token counts, reminder titles and due times, the live agent status cache (short task title, step, model, timings and context counts), a signed device token used only to read live status and request a stop for this account, and any pending Siri prompt or shared text until the app consumes it. Chat messages, API keys and account passwords are not stored in the app group, widgets or Spotlight index; the signed live token never appears in widgets, Live Activities or Spotlight.

The app is not a generic website wrapper or browser: it is the owner's own service in a native shell with native lifecycle handling, Siri and App Intents, widgets, Live Activities, Control Center, Share Sheet, Handoff, Spotlight, local notifications, haptics, Universal Links, dictation permissions, icon, splash and sync. If the reviewer raises guideline 4.2, explain this and point to the native features above.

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

`Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`. The app only uses standard HTTPS/TLS. `Info.plist` also sets `NSSupportsLiveActivities = true` and `NSUserActivityTypes = [uk.co.aicoded.handoff]`. Entitlements: the app (`com.jamesmcgee.vela`) has App Group `group.com.jamesmcgee.vela` and Associated Domains `applinks:aicoded.co.uk`; the widget (`com.jamesmcgee.vela.widgets`) and Share Sheet (`com.jamesmcgee.vela.share`) extensions each have the same App Group. Microphone and speech recognition use only their usage strings; notification permission is requested in the app. No other capabilities are used. The TestFlight workflow archives unsigned and uses automatic distribution signing at export with team `UW9RHA37FH` and bundle IDs `com.jamesmcgee.vela`, `com.jamesmcgee.vela.widgets` and `com.jamesmcgee.vela.share`.

## AI content and moderation

AI output is generated by third-party models. The service does not publish AI content to other users automatically; users choose what to save or share. There is no in-app report or block button for AI output yet (a gap under guideline 1.2); users can report harmful output to jamesmcgee668@gmail.com and the owner reviews reports. Do not claim an in-app reporting button exists. Add a Report button before submission if possible.

## App Review contact

James McGee, jamesmcgee668@gmail.com. Add a phone number that is reachable during review.
