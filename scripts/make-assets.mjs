// Creates the PNG source images that @capacitor/assets turns into app icons and
// splash screens. The app icon comes from store/app-icon-1024.png: one opaque
// 1024x1024 PNG (white square, dark orb, two light eyes, no rounded corners and
// no transparency), the same AiCoded icon used on the website.
import fs from 'node:fs'
import sharp from 'sharp'

const outDir = 'assets'
fs.mkdirSync(outDir, { recursive: true })

const iconSource = 'store/app-icon-1024.png'
if (!fs.existsSync(iconSource)) {
  console.error(`Missing ${iconSource}. Put the 1024x1024 AiCoded app icon there first.`)
  process.exit(1)
}
const meta = await sharp(iconSource).metadata()
if (meta.width !== 1024 || meta.height !== 1024) {
  console.error(`${iconSource} must be 1024x1024 (found ${meta.width}x${meta.height}).`)
  process.exit(1)
}

// Always flatten onto white and drop the alpha channel, so Apple never gets
// transparency in the AppIcon set.
await sharp(iconSource)
  .flatten({ background: '#ffffff' })
  .removeAlpha()
  .png({ compressionLevel: 9 })
  .toFile(`${outDir}/icon-only.png`)

// Android adaptive icon foreground (the launcher masks and scales this) and
// splash screens keep the same orb face and colours.
const foregroundSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><circle cx="512" cy="512" r="252" fill="#18181b"/><rect x="431" y="397" width="29" height="97" rx="14.5" fill="#f4f4f5"/><rect x="564" y="397" width="29" height="97" rx="14.5" fill="#f4f4f5"/></svg>`
const backgroundSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><rect width="1024" height="1024" fill="#ffffff"/></svg>`
const orb = (body, eye) => `
  <circle cx="512" cy="512" r="404" fill="${body}"/>
  <rect x="378" y="324" width="46" height="156" rx="23" fill="${eye}"/>
  <rect x="600" y="324" width="46" height="156" rx="23" fill="${eye}"/>`
const splashSvg = (bg, body, eye) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="2732" height="2732" viewBox="0 0 2732 2732"><rect width="2732" height="2732" fill="${bg}"/><g transform="translate(854 854)">${orb(body, eye)}</g></svg>`

const png = (svg, file) =>
  sharp(Buffer.from(svg))
    .png({ palette: true, colours: 16, compressionLevel: 9, effort: 10 })
    .toFile(`${outDir}/${file}`)

await png(foregroundSvg, 'icon-foreground.png')
await png(backgroundSvg, 'icon-background.png')
await png(splashSvg('#ffffff', '#18181b', '#f4f4f5'), 'splash.png')
await png(splashSvg('#0b0b0f', '#f4f4f5', '#09090b'), 'splash-dark.png')

console.log('Created icon and splash source images in assets/ (icon-only.png from store/app-icon-1024.png)')
