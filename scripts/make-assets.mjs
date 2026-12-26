// Creates the PNG source images that @capacitor/assets turns into app icons and
// splash screens. The app icon source is the committed master file
// resources/icon.png: 1024x1024 PNG, square, RGB, no alpha channel and no
// rounded corners. store/app-icon-1024.svg is the vector reference.
import fs from 'node:fs'
import sharp from 'sharp'

const outDir = 'assets'
const iconPath = 'resources/icon.png'
fs.mkdirSync(outDir, { recursive: true })
if (!fs.existsSync(iconPath)) {
  console.error(`Missing app icon master: ${iconPath}`)
  process.exit(1)
}

const meta = await sharp(iconPath).metadata()
if (meta.format !== 'png' || meta.width !== 1024 || meta.height !== 1024 || meta.hasAlpha) {
  console.error(`App icon must be a 1024x1024 PNG with no alpha channel (got ${meta.format} ${meta.width}x${meta.height}, alpha=${meta.hasAlpha}).`)
  process.exit(1)
}

// Copy the master icon as an RGB PNG with no alpha channel for @capacitor/assets.
await sharp(iconPath).removeAlpha().png({ compressionLevel: 9 }).toFile(`${outDir}/icon-only.png`)

const output = await sharp(`${outDir}/icon-only.png`).metadata()
if (output.width !== 1024 || output.height !== 1024 || output.hasAlpha || output.channels !== 3) {
  console.error(`Generated icon must be 1024x1024 RGB with no alpha (got ${output.width}x${output.height}, channels=${output.channels}, alpha=${output.hasAlpha}).`)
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

console.log('Copied resources/icon.png (1024x1024 RGB, no alpha) to assets/icon-only.png and created splash sources')
