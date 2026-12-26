// Adds the privacy texts, export-compliance answer and aicoded:// URL scheme to
// the Info.plist that `npx cap add ios` generates. Run after `npx cap add ios`
// and before `npx cap sync ios`.
import fs from 'node:fs'
import path from 'node:path'

const plistPath = path.join(process.cwd(), 'ios/App/App/Info.plist')
if (!fs.existsSync(plistPath)) {
  console.error('iOS project not found. Run `npx cap add ios` first.')
  process.exit(1)
}

let plist = fs.readFileSync(plistPath, 'utf8')

const entries = [
  ['NSMicrophoneUsageDescription', '<string>AiCoded uses the microphone when you tap the mic to dictate a prompt.</string>'],
  ['NSSpeechRecognitionUsageDescription', '<string>AiCoded turns speech into text when you use dictation.</string>'],
  ['NSPhotoLibraryUsageDescription', '<string>AiCoded lets you attach photos from your library to a chat.</string>'],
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
\t\t\t<string>uk.co.aicoded.app</string>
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
  fs.writeFileSync(plistPath, plist)
}

for (const needle of [
  '<key>NSMicrophoneUsageDescription</key>',
  '<key>NSSpeechRecognitionUsageDescription</key>',
  '<key>ITSAppUsesNonExemptEncryption</key>',
  '<key>CFBundleURLTypes</key>',
  '<string>aicoded</string>',
]) {
  if (!plist.includes(needle)) {
    console.error(`Info.plist is missing ${needle}`)
    process.exit(1)
  }
}
console.log('Info.plist patched: microphone, speech, photos, encryption answer, aicoded:// scheme')
