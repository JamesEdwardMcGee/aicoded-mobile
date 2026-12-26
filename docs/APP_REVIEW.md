# App Review notes and answers

Paste the review notes into **App Review Information** in App Store Connect. Never commit the demo password.

## Demo account

- Email: `appreview@aicoded.co.uk`
- Password: saved with the submission and in the private project file `appstore-demo-account.txt` (not in this repo). Created and tested on 2026-12-26. Keep this account active.

## App Review notes (suggested text)

> AiCoded requires a free account. Sign in with the demo account above. The app loads the live AiCoded service at aicoded.co.uk in a native iOS shell: home-screen icon, light and dark splash screens, safe areas, status bar that follows the theme, external links opened in Safari, `aicoded://` deep links, and microphone dictation.
>
> What to try:
> 1. Chat: start a new chat and send "Build a simple to-do list app with HTML and CSS". Open the preview, then open Library.
> 2. Applets: browse Applets. Publishing an applet runs a static safety scan and an AI safety review.
> 3. Cloud agents: sidebar → Cloud agents → start a task such as "Create hello.txt with the text Hello" and approve any action that asks for permission.
> 4. Dictation: tap the microphone in the message box and allow microphone access.
> 5. Delete account: Settings → Account → Delete account (type DELETE). Use a new test account if you want to finish the deletion so the demo account stays active.
>
> AI content: replies are private to the signed-in user. There is no social feed, no user-to-user messaging and no user blocking feature. Share links and published applets are created only by the user, can be removed by the owner, and published applets pass a static malware scan and AI safety review. Chat answers have no in-app report button; send reports to jamesmcgee668@gmail.com and content that breaks the rules is removed. No advertising trackers, no data selling.

The contact in App Store Connect is James McGee, your phone number and jamesmcgee668@gmail.com. That is fine; make sure the phone number is reachable during review and includes the country code.

## Native features and guideline 4.2

Native integration: new AiCoded app icon and light/dark splash, safe-area layout, status bar that follows the website theme, external links open in the system browser (not an in-app browser), `allowNavigation` limited to `aicoded.co.uk` and `*.aicoded.co.uk`, `aicoded://` deep links, microphone/speech-recognition dictation, shared accounts and cross-device sync with aicoded.co.uk.

Be honest about what the shell does: it loads the live website and is not a separate offline app. If App Review rejects under guideline 4.2 or 4.7, add native-only features or use the web app in Safari instead of disputing the rejection.

## Permissions

Only microphone and speech recognition are declared (`NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription`). Bluetooth, Health, camera, location, contacts, photos, motion, local network, Face ID and tracking permissions are removed. Export compliance: `ITSAppUsesNonExemptEncryption = false`; only standard HTTPS/TLS is used.

## AI content and moderation

- AI replies are private; no public feed and no user-to-user contact. No blocking feature is needed because users cannot contact each other.
- Published applets pass a static malware/safety scan and AI safety review, run sandboxed with a strict Content-Security-Policy and no network access, and can be unpublished or deleted by the maker.
- Share links are read-only, optional, and can be deleted by the owner at any time.
- There is no in-app report button for AI chat replies. Reports go to jamesmcgee668@gmail.com; offending shared links or applets are removed and accounts that break the rules can be closed. This is a known gap against guideline 1.2 for AI content apps; consider adding a Report button before the next submission.

## App Privacy (App Store Connect answers)

All data below is used for **App Functionality** only and **not for tracking**. No third-party advertising or analytics SDK is included.

| Data type | Collect? | Linked to user? | Tracking? | Covers |
| --- | --- | --- | --- | --- |
| Contact Info → Email Address | Yes | Yes | No | Account email, sign-in, sync. |
| Contact Info → Name | Yes | Yes | No | Optional display name (defaults to the part before @ in the email). |
| User Content → Other User Content | Yes | Yes | No | Prompts, chats, generated code, library items, applets, share-link text, cloud project files, team notes, task results, uploaded text/code files. |
| User Content → Photos or Videos | Yes | Yes | No | Only images the user chooses to upload to a cloud agent project (PNG, JPEG, WebP, GIF). No photo-library access. |
| User Content → Customer Support | Yes, only if the user emails support | No (unless sent from the signed-in email) | No | Support emails to jamesmcgee668@gmail.com. |
| Audio Data | Yes | No | No | Dictation audio is sent in real time to the speech service (browser/OS speech or Groq with the user's key); AiCoded does not store it. |
| Identifiers → User ID | Yes | Yes | No | Account ID, session cookie, hashed public API key ID; cloud agent data uses a hashed account id. |
| Usage Data → Product Interaction | Yes | Yes | No | Daily message/review counts and limits, applet open counts, cloud agent task/step counts and timestamps, account activity log (sign-ins, sync, invites, deletions). |
| Crash Data, Performance Data, Other Diagnostic Data | No | — | — | No crash-reporting or performance-analytics SDK in the app. |
| Coarse Location, Precise Location, Contacts, Health, Financial Info, Purchases, Browsing History, Search History, Advertising Data | No | — | — | Not collected. |

Remove Vela's old entries: coarse location, performance data, other diagnostic data and "other data". Keep email, user ID and product interaction only after matching them to the rows above.

Prompts and attachments go to the AI provider selected for the request (for example OpenRouter, or a provider key the user adds). Hosting, database, file storage and sync use Vercel, Cloudflare and Supabase as service providers. See https://aicoded.co.uk/trust?tab=privacy.

## Age rating

With external links opening in the system browser, the app has **no unrestricted web access** (no in-app browser, no arbitrary URL bar; Agent mode web search runs server-side and external links leave the app). Suggested answers are in `store/APP_STORE_FIELDS.md`: AI chat can produce mature content, so rate the sensitive-content topics as infrequent/mild rather than none; that gives 13+ (12+ in some older regions), with Brazil A10 and Vietnam 12+; check the final result in App Store Connect.

Also declare: User-Generated Content = Yes (share links and published applets can be seen by others; no social feed), Messaging and Chat = No (AI only, not between people), Social Media = No, Advertising = No, Unrestricted Web Access = No, Shared Location = No, Dating and Relationships = No, Contests = No, Gambling = No, Loot Boxes = No, Age Assurance = No.
