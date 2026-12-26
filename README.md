# AiCoded Mobile

Android and iOS app for [AiCoded](https://aicoded.co.uk). It is a thin
[Capacitor](https://capacitorjs.com) shell that loads https://aicoded.co.uk, so
the app updates at the same moment as the website: there is no second copy of
the app code to keep in sync.

## What you get

- **Android APK**: built by GitHub Actions on every push to `main`. Open the
  **Actions** tab, pick the newest **Build Android APK** run and download the
  `aicoded-android-debug` artifact (`app-debug.apk`). Install it on a phone with
  "install unknown apps" allowed. It is a debug build, not a Play Store release.
- **iOS**: start the **Generate iOS project** workflow by hand. It creates the
  Xcode project and checks that the simulator build compiles. A real iPhone
  build needs a Mac with Xcode and your Apple signing team.

## Updates

Nothing to rebuild for normal updates. The app loads the live website, so a new
release on aicoded.co.uk shows up the next time the app opens or reloads. Only a
change to the native shell (app icon, name, permissions, Capacitor version)
needs a new build.

## Limits

- The app needs the internet. It does not keep an offline copy of the site
  inside the app.
- It is not on Google Play or the App Store yet.
- Files from the device use the normal file picker on phones; the folder picker
  in Workspaces needs desktop Chrome or Edge.

## Build locally

Needs Node 24+, Java 21 and the Android SDK.

```bash
npm install
npx cap add android
npx cap sync android
cd android && ./gradlew assembleDebug
```

The APK is at `android/app/build/outputs/apk/debug/app-debug.apk`.
