// Sets the iOS bundle ID, adds the privacy texts, export-compliance answer and
// aicoded:// URL scheme to the Info.plist and Xcode project that `npx cap add
// ios` generates. Run after `npx cap add ios` and before `npx cap sync ios`.
//
// The iOS bundle ID comes from IOS_BUNDLE_ID (default com.jamesmcgee.vela).
// capacitor.config.json keeps appId uk.co.aicoded.app for Android; npx cap add
// ios copies that appId into the Xcode project, so this script rewrites it.
import fs from 'node:fs'
import path from 'node:path'

const IOS_BUNDLE_ID = process.env.IOS_BUNDLE_ID || 'com.jamesmcgee.vela'
if (!/^[A-Za-z0-9.-]+$/.test(IOS_BUNDLE_ID)) {
  console.error(`IOS_BUNDLE_ID is not a valid bundle ID: ${IOS_BUNDLE_ID}`)
  process.exit(1)
}

const iosApp = path.join(process.cwd(), 'ios/App')
const plistPath = path.join(iosApp, 'App/Info.plist')
const projectPath = path.join(iosApp, 'App.xcodeproj/project.pbxproj')
if (!fs.existsSync(plistPath) || !fs.existsSync(projectPath)) {
  console.error('iOS project not found. Run `npx cap add ios` first.')
  process.exit(1)
}

let plist = fs.readFileSync(plistPath, 'utf8')

const entries = [
  ['NSMicrophoneUsageDescription', '<string>AiCoded uses the microphone when you tap the mic to dictate a prompt.</string>'],
  ['NSSpeechRecognitionUsageDescription', '<string>AiCoded turns speech into text when you use dictation.</string>'],
  ['ITSAppUsesNonExemptEncryption', '<false/>'],
]

let added = ''
for (const [key, value] of entries) {
  if (plist.includes(`<key>${key}</key>`)) continue
  added += `\t<key>${key}</key>\n\t${value}\n`
}
if (!plist.includes('<key>CFBundleDisplayName</key>')) {
  added += '\t<key>CFBundleDisplayName</key>\n\t<string>AiCoded</string>\n'
}
if (!plist.includes('<key>CFBundleURLTypes</key>')) {
  added += `\t<key>CFBundleURLTypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>CFBundleURLName</key>
\t\t\t<string>${IOS_BUNDLE_ID}</string>
\t\t\t<key>CFBundleURLSchemes</key>
\t\t\t<array>
\t\t\t\t<string>aicoded</string>
\t\t\t</array>
\t\t</dict>
\t</array>
`
}

if (added) {
  const next = plist.replace(/(\s*<\/dict>\s*<\/plist>\s*)$/, `\n${added}$1`)
  if (next === plist) {
    console.error('Could not find the end of the Info.plist dictionary.')
    process.exit(1)
  }
  plist = next
}

// Set the display name and the URL scheme identifier to AiCoded / the iOS bundle ID.
plist = plist.replace(
  /(<key>CFBundleDisplayName<\/key>\s*<string>)[^<]*(<\/string>)/,
  '$1AiCoded$2',
)
plist = plist.replace(
  /(<key>CFBundleURLName<\/key>\s*<string>)[^<]*(<\/string>)/,
  `$1${IOS_BUNDLE_ID}$2`,
)
fs.writeFileSync(plistPath, plist)

let project = fs.readFileSync(projectPath, 'utf8')
project = project.replace(/uk\.co\.aicoded\.app/g, IOS_BUNDLE_ID)
fs.writeFileSync(projectPath, project)

for (const needle of [
  '<key>NSMicrophoneUsageDescription</key>',
  '<key>NSSpeechRecognitionUsageDescription</key>',
  '<key>ITSAppUsesNonExemptEncryption</key>',
  '<key>CFBundleURLTypes</key>',
  '<key>CFBundleDisplayName</key>',
  '<string>AiCoded</string>',
  '<string>aicoded</string>',
  `<string>${IOS_BUNDLE_ID}</string>`,
]) {
  if (!plist.includes(needle)) {
    console.error(`Info.plist is missing ${needle}`)
    process.exit(1)
  }
}
if (plist.includes('uk.co.aicoded.app')) {
  console.error('Info.plist still mentions uk.co.aicoded.app')
  process.exit(1)
}
if (!project.includes(`PRODUCT_BUNDLE_IDENTIFIER = ${IOS_BUNDLE_ID};`)) {
  console.error(`Xcode project is missing PRODUCT_BUNDLE_IDENTIFIER = ${IOS_BUNDLE_ID};`)
  process.exit(1)
}
if (project.includes('uk.co.aicoded.app')) {
  console.error('Xcode project still mentions uk.co.aicoded.app')
  process.exit(1)
}
console.log(`iOS project patched: bundle ID ${IOS_BUNDLE_ID}, microphone, speech, encryption answer, aicoded:// scheme`)
