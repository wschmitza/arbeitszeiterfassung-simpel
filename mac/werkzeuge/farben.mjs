// Erzeugt den Farbkatalog (hell/dunkel) aus den Werten in app.css. Aufruf: node mac/werkzeuge/farben.mjs
import { mkdirSync, writeFileSync } from 'node:fs'
const F = {
  bg: ['DFE5E0', '22252D'], ink: ['1E2722', 'DDE1E8'], mut: ['6F7C72', '8A919C'], line: ['9AA69D', '474D59'], well: ['D3DAD5', '1C1F26'],
  dk: ['96A59A', '06070A', 0.75, 0.85], hl: ['FFFFFF', 'FFFFFF', 0.95, 0.06], acc: ['FF6A3D', 'FF6A3D'], acc2: ['FF9466', 'FF9466'], warn: ['D9480F', 'FF7A4D'],
}
const wurzel = new URL('../Ressourcen/Farben.xcassets/', import.meta.url)
const info = { author: 'xcode', version: 1 }
const schreib = (p, o) => writeFileSync(new URL(p, wurzel), JSON.stringify(o, null, 2) + '\n')
const wert = (hex, a = 1) => ({ 'color-space': 'srgb', components: { red: '0x' + hex.slice(0, 2), green: '0x' + hex.slice(2, 4), blue: '0x' + hex.slice(4), alpha: a.toFixed(3) } })
mkdirSync(wurzel, { recursive: true }); schreib('Contents.json', { info })
for (const [n, [h, d, ah, ad]] of Object.entries(F)) {
  mkdirSync(new URL(`${n}.colorset`, wurzel), { recursive: true })
  schreib(`${n}.colorset/Contents.json`, { info, colors: [{ idiom: 'universal', color: wert(h, ah) }, { idiom: 'universal', appearances: [{ appearance: 'luminosity', value: 'dark' }], color: wert(d, ad) }] })
}
