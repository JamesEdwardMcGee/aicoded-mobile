// Creates the app icon PNG and the other image sources that
// @capacitor/assets turns into app icons and splash screens.
// The icon is the AiCoded orb: white square, dark orb, two light eyes,
// no rounded corners and no transparency (same icon as the website).
import fs from 'node:fs'
import sharp from 'sharp'

const outDir = 'assets'
fs.mkdirSync(outDir, { recursive: true })
fs.mkdirSync('store', { recursive: true })

const iconSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" fill="#ffffff"/>
  <circle cx="512" cy="512" r="480" fill="#18181b"/>
  <rect x="340.16" y="388.16" width="51.84" height="174.72" rx="25.92" fill="#f4f4f5"/>
  <rect x="632" y="388.16" width="51.84" height="174.72" rx="25.92" fill="#f4f4f5"/>
</svg>`

// The master 1024x1024 PNG: RGB with no alpha channel.
const master = sharp(Buffer.from(iconSvg))
  .flatten({ background: '#ffffff' })
  .removeAlpha()
  .png({ compressionLevel: 9 })
await master.toFile('store/app-icon-1024.png')
await sharp('store/app-icon-1024.png').toFile(`${outDir}/icon-only.png`)

const meta = await sharp(`${outDir}/icon-only.png`).metadata()
if (meta.width !== 1024 || meta.height !== 1024 || meta.hasAlpha) {
  console.error(`Icon must be 1024x1024 with no alpha (got ${meta.width}x${meta.height}, alpha=${meta.hasAlpha}).`)
  process.exit(1)
}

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

console.log('Created store/app-icon-1024.png (1024x1024 RGB, no alpha) and assets/ icon + splash sources')
