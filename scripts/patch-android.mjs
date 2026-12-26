// Adds microphone access, verified https://aicoded.co.uk app links and the
// aicoded:// deep-link scheme to the Android project that `npx cap add android`
// generates. Run after `npx cap add android` and before `npx cap sync android`.
import fs from 'node:fs'
import path from 'node:path'

const manifestPath = path.join(process.cwd(), 'android/app/src/main/AndroidManifest.xml')
if (!fs.existsSync(manifestPath)) {
  console.error('Android project not found. Run `npx cap add android` first.')
  process.exit(1)
}

let xml = fs.readFileSync(manifestPath, 'utf8')

function ensurePermission(name) {
  if (xml.includes(`android:name="${name}"`)) return
  xml = xml.replace(/<application\b/, `    <uses-permission android:name="${name}" />\n    <application`)
}

ensurePermission('android.permission.INTERNET')
ensurePermission('android.permission.RECORD_AUDIO')

const deepLinks = `
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="aicoded.co.uk" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="aicoded" />
            </intent-filter>`

if (!xml.includes('android:host="aicoded.co.uk"')) {
  const before = xml
  xml = xml.replace(/(<activity\b[^>]*android:name="\.MainActivity"[\s\S]*?)(\s*<\/activity>)/, `$1${deepLinks}$2`)
  if (xml === before) {
    console.error('Could not find MainActivity in AndroidManifest.xml.')
    process.exit(1)
  }
}

fs.writeFileSync(manifestPath, xml)
const activity = xml.match(/<activity\b[^>]*android:name="\.MainActivity"[\s\S]*?<\/activity>/)?.[0] || ''
if (!activity.includes('android:host="aicoded.co.uk"') || !activity.includes('android:scheme="aicoded"')) {
  console.error('Deep link filters were not added to MainActivity.')
  process.exit(1)
}
if (!xml.includes('android.permission.RECORD_AUDIO')) {
  console.error('Microphone permission was not added.')
  process.exit(1)
}
console.log('Android manifest patched: microphone, https://aicoded.co.uk app links, aicoded:// scheme')
