// Creates the PNG source images that @capacitor/assets turns into app icons and
// splash screens. The app icon is resources/icon.png: one 1024x1024 square PNG
// with a white background, the dark orb and two light eyes, and no transparency.
// The website icons use the same orb geometry.
import fs from 'node:fs'
import path from 'node:path'
import sharp from 'sharp'

const outDir = 'assets'
const iconSource = path.join('resources', 'icon.png')

if (!fs.existsSync(iconSource)) {
  console.error('Missing resources/icon.png (1024x1024 PNG, no transparency).')
  process.exit(1)
}

const meta = await sharp(iconSource).metadata()
if (meta.width !== 1024 || meta.height !== 1024) {
  console.error(`resources/icon.png must be 1024x1024, got ${meta.width}x${meta.height}.`)
  process.exit(1)
}
if (meta.hasAlpha) {
  console.error('resources/icon.png must not have transparency (no alpha channel).')
  process.exit(1)
}

fs.mkdirSync(outDir, { recursive: true })
fs.mkdirSync('store', { recursive: true })
// resources/icon.png is the master: copy it to store/ and to the path
// @capacitor/assets reads for the iOS AppIcon set.
fs.copyFileSync(iconSource, 'store/app-icon-1024.png')
fs.copyFileSync(iconSource, path.join(outDir, 'icon-only.png'))

// Orb geometry from the icon, in its 1024 space: orb radius 480, eyes 51.84 x 174.72.
const orb = (body, eye) => `
  <circle cx="512" cy="512" r="480" fill="${body}"/>
  <rect x="340.16" y="388.16" width="51.84" height="174.72" rx="25.92" fill="${eye}"/>
  <rect x="632" y="388.16" width="51.84" height="174.72" rx="25.92" fill="${eye}"/>`

// Android adaptive icon foreground: the same orb at 52.5% scale, on transparency.
const foregroundSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><circle cx="512" cy="512" r="252" fill="#18181b"/><rect x="421.784" y="446.984" width="27.216" height="91.728" rx="13.608" fill="#f4f4f5"/><rect x="575" y="446.984" width="27.216" height="91.728" rx="13.608" fill="#f4f4f5"/></svg>`
const backgroundSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><rect width="1024" height="1024" fill="#ffffff"/></svg>`
const splashSvg = (bg, body, eye) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="2732" height="2732" viewBox="0 0 2732 2732"><rect width="2732" height="2732" fill="${bg}"/><g transform="translate(854 854)">${orb(body, eye)}</g></svg>`

const png = (svg, file, options = { palette: true, colours: 16, compressionLevel: 9, effort: 10 }) =>
  sharp(Buffer.from(svg)).png(options).toFile(`${outDir}/${file}`)

await png(foregroundSvg, 'icon-foreground.png', { compressionLevel: 9, effort: 10 })
await png(backgroundSvg, 'icon-background.png')
await png(splashSvg('#ffffff', '#18181b', '#f4f4f5'), 'splash.png')
await png(splashSvg('#0b0b0f', '#f4f4f5', '#09090b'), 'splash-dark.png')

console.log('Created icon and splash source images in assets/ from resources/icon.png')
