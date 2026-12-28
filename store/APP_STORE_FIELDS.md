# App Store Connect field sheet (AiCoded 1.5.0)

The App Store Connect side is already filled: version page **1.5.0**, TestFlight test information, App Privacy and age rating. Run the workflow with marketing version **1.5.0**; the build number is `200` + the workflow run number (the workflow run log shows the exact number; a re-run of the same run gets a higher unique number). Attach that build to the existing **1.5.0** version page. Replace `200N` below with the real build number.

## A. Version page (1.5.0, already filled)

- **Promotional Text (170 max):** Describe what you want. AiCoded writes the code, builds web apps and applets, and keeps your chats in sync across your phone and computer.
- **Description:** Use the Description in `store/listing.md` (it matches the current app: chat, Agent mode web search, previews, library, applets, cloud agents, key vault, dictation, sync).
- **Keywords (100 max):** coding,code,assistant,developer,website,python,javascript,html,css,agent,programming,learn
- **Support URL:** https://aicoded.co.uk/trust?tab=faq
- **Marketing URL:** https://aicoded.co.uk
- **Copyright:** 2026 JEMA Software Ltd (use 2026 James McGee only if you own the copyright personally; listing.md said 2026 AiCoded, which is not a legal owner).
- **What to Test:** AiCoded 1.5.0 (build 200N — match the build shown in TestFlight). Test: 1) sign in with the demo account and send "Build a simple to-do list app with HTML and CSS", open the preview and Library; 2) open Applets and try a published applet; 3) sidebar → Cloud agents → start a short task and approve any action; 4) tap the mic and try dictation; 5) Settings → Apple features: say "Hey Siri, ask AiCoded this" and give a prompt when Siri asks (also try "check AiCoded agent" and "stop AiCoded agent"), add the grey Agent Status widget and see the task, live timer, step and context % (start a task on aicoded.co.uk or the desktop app signed in to the same account to test cross-device status), add the Today & Context and Recents widgets, check the Live Activity/Dynamic Island timer, context % and Stop button while a reply streams, share text from Safari to AiCoded, search Spotlight for a chat and turn on reminder alerts; 6) Settings → Account → Delete account (use a new test account). Send feedback to jamesmcgee668@gmail.com with device model and iOS version.

## B. App Review Information

- **Sign-in required:** Yes.
- **Demo email:** appreview@aicoded.co.uk (do not put the password in the repo or chat; type the password from the private file `appstore-demo-account.txt`). Account exists and was tested on 2026-12-26. Keep it active.
- **Review notes:** Paste the notes in `docs/APP_REVIEW.md` (includes steps for Siri, widgets, Live Activities, Share Sheet, Handoff, Spotlight, reminders and Universal Links).
- **Contact:** James McGee, your phone number (include country code, reachable during review), jamesmcgee668@gmail.com — fine.

## C. TestFlight → Test Information

- **Beta App Description:** AiCoded is an AI coding and app-building assistant for iPhone and iPad. Chat with an AI agent that plans, writes and fixes code, builds web apps and applets, previews them, and syncs chats and projects with aicoded.co.uk. Try Agent mode with web search, Library, Applets, Cloud agents, dictation and account sync. Send feedback to jamesmcgee668@gmail.com. AI answers can be wrong; do not share secrets you would not send to an AI provider.
- **Feedback Email:** jamesmcgee668@gmail.com
- **Marketing URL:** https://aicoded.co.uk
- **Privacy Policy URL:** https://aicoded.co.uk/trust?tab=privacy
- **Beta App Review Contact:** James McGee, your phone, jamesmcgee668@gmail.com
- **Beta App Review Sign-in:** Yes; demo email appreview@aicoded.co.uk and its password.

## D. App Privacy

Remove Vela's old entries (coarse location, performance data, other diagnostic data, other data). Enter these, all **App Functionality only, not tracking**:

| Data type | Collect | Linked | Tracking |
| --- | --- | --- | --- |
| Contact Info → Email Address | Yes | Yes | No |
| Contact Info → Name | Yes | Yes | No |
| User Content → Other User Content | Yes | Yes | No |
| User Content → Photos or Videos (only images the user chooses to upload) | Yes | Yes | No |
| User Content → Customer Support (support emails only) | Yes | No | No |
| Audio Data (dictation audio sent to speech service, not stored) | Yes | No | No |
| Identifiers → User ID | Yes | Yes | No |
| Usage Data → Product Interaction | Yes | Yes | No |
| Crash Data, Performance Data, Other Diagnostic Data, Coarse Location, Contacts, Health, Purchases, Browsing/Search History, Advertising Data | No | — | — |

## E. Age Rating

- **In-App Controls:** Parental Controls No; Age Assurance No.
- **Capabilities:** Advertising No; Messaging and Chat No (AI only, no user-to-user chat); User-Generated Content **Yes** (published applets and share links); Social Media **No** (no feed/follow/likes/comments; if you treat the Applets gallery with open counts as a discovery feed, answer Yes instead: Brazil A16, Vietnam 16+, Korea 15+); Unrestricted Web Access **No** (external links open in Safari; Agent web search is server-side); Shared Location No; Dating and Relationships No; Contests No; Gambling No; Loot Boxes No.
- **Content descriptors:** Profanity or Crude Humor — Infrequent/Mild; Horror/Fear Themes — Infrequent/Mild; Mature or Suggestive Themes — Infrequent/Mild; Sexual Content and Nudity — Infrequent/Mild; Cartoon or Fantasy Violence — Infrequent/Mild; Realistic Violence — Infrequent/Mild; Prolonged Graphic or Sadistic Realistic Violence — None; Guns or Other Weapons — Infrequent/Mild; Medical or Treatment Information — Infrequent/Mild; Alcohol, Tobacco or Drug Use — Infrequent/Mild; Wellness Topics — Yes (Infrequent/Mild); Simulated Gambling — None; Contests — None.
- **Expected result:** 13+ (12+ on older iOS), Vietnam 12+, Brazil A12, Korea 12+. Confirm what App Store Connect shows after saving.

## F. App Information

- **Subtitle:** Build apps with AI chat (confirmed, 23 characters).
- **Categories:** Developer Tools (primary), Productivity (secondary) — confirmed.
- **Content Rights:** Answer **Yes, it contains third-party content** only if the app shows content you did not create or have rights to. The app shows AI model output (OpenAI/Google/Anthropic/xAI/Groq/OpenRouter etc. under their terms), open-source libraries (React, Capacitor, Tailwind, icons), and user-published applets. You must decide this legal answer yourself; the app itself contains third-party open-source software under MIT/Apache licences.

## G. App Compliance

- **China mainland:** Recommended: remove China mainland from Availability (currently 175 countries include it). Without CAC filing/security assessment, you cannot truthfully answer Yes to AI-generated content and security assessment; removing it makes those declarations not applicable. If you keep China, you need a CAC LLM/algorithm filing number and a security assessment report. You decide.
- **DSA:** Non-trader is correct: AiCoded is free with no purchases or subscriptions. Users can bring their own provider API keys, which they buy from the provider outside the app; the app sells nothing.

## H. Pricing and Availability

- Free app, no in-app purchases, no subscriptions, no paid features. Keep base country UK and 175 countries (or remove China mainland per G).

## I. Accessibility

- Leave unset unless you test on a device. Optional labels: Reduced Motion may be safe (website respects prefers-reduced-motion); do not claim VoiceOver, Voice Control, Larger Text, Sufficient Contrast, Captions or Audio Descriptions without testing. Dark mode is not one of the nutrition labels.

## J. Screenshots (6.9-inch iPhone)

Need 1320×2868 PNGs (or 1290×2796 / 1320×2868 accepted). Easiest on a Mac:
1. Run the app in Xcode on an iPhone 17 Pro Max (or iPhone 16 Pro Max) simulator, or open https://aicoded.co.uk in Safari with Responsive Design Mode set to 440×956 at 3x.
2. Sign in, open a chat with a built applet/preview, Library, and Cloud agents. Take 3–5 screenshots: Xcode simulator Command+S; Safari: right-click → Inspect → Elements → right-click page → Capture Screenshot, or macOS Screenshot app (Shift+Command+4) on the simulator window, then resize to 1320×2868.
3. In Preview, set Tools → Adjust Size to 1320×2868 (turn off scale proportionally only if needed; keep pixels). Remove the simulator bezel; do not add text or misleading UI.
4. Upload in App Store Connect → 1.5.0 version page → App Previews and Screenshots → 6.9-inch display. Up to 10; 3–5 is enough.

## K. App Icon

The new AiCoded icon is in every build from the TestFlight workflow after these commits. `resources/icon.png` is the committed 1024×1024 square PNG with no alpha channel and no rounded corners. The workflow checks that `@capacitor/assets generate --ios` writes `AppIcon.appiconset/AppIcon-512@2x.png` (1024×1024, no alpha) and that the archived app has an `AppIcon` entry in its compiled `Assets.car`. It appears in App Store Connect after build 200N finishes processing. The same icon is on the website: `/icon-180.png`, `/icon-192.png`, `/icon-512.png`, `/app-icon-1024.png` and `/app-icon.svg`.
