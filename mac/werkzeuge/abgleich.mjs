// Legt Prüfwerte für die Swift-Tests ab: viele zufällige Fälle für das Zusammenführen und ein verschlüsselter Block,
// jeweils mit dem Code der iPhone-App gerechnet. Aufruf: node mac/werkzeuge/abgleich.mjs
import { writeFileSync } from 'node:fs'
import { zusammen, namenAngleichen } from '../../js/zusammen.js'
import { schluessel, packen } from '../../js/abgleich.js'

let saat = 7
const z = (n) => { saat = (saat * 1103515245 + 12345) % 2147483648; return Math.floor(saat / 65536) % n } // immer dieselbe Folge
const M = 60e3, T0 = 1.78e12
let nr = 0
/** Eine zufällige Änderung, wie sie in den Apps vorkommt */
function aendern(d, wer) {
  const neu = () => wer + nr++, eins = (l) => l[z(l.length)]
  const zu = () => {
    const p = eins(d.projekte); if (!p) return {}
    const us = d.unterprojekte.filter((u) => u.projektId === p.id), u = us[z(us.length + 1)]
    return u ? { projektId: p.id, unterprojektId: u.id } : { projektId: p.id }
  }
  const p = eins(d.projekte), e = eins(d.eintraege)
  ;[
    () => { const k = { id: neu(), name: 'K' + z(4) }; d.kunden.push(k); d.projekte.push({ id: neu(), kundeId: k.id, name: 'Projekt ' + z(12) }) },
    () => { if (p) d.unterprojekte.push({ id: neu(), projektId: p.id, name: 'U' + z(5) }) },
    () => { d.eintraege.push({ id: neu(), start: T0 + z(900) * M, ende: T0 + (1000 + z(99)) * M, ...zu(), ...(z(2) ? { pause: 5 * M } : {}) }) },
    () => { if (e) d.eintraege.splice(d.eintraege.indexOf(e), 1) },
    () => { if (e) { e.start -= M * z(9); if (z(2)) delete e.pause; else e.pause = M * (1 + z(9)) } },
    () => { if (e) { delete e.projektId; delete e.unterprojektId; Object.assign(e, zu()) } },
    () => {
      if (!p || d.laufend?.projektId === p.id || d.eintraege.some((x) => x.projektId === p.id)) return
      d.projekte = d.projekte.filter((x) => x !== p); d.unterprojekte = d.unterprojekte.filter((u) => u.projektId !== p.id); delete d.notizen[p.id]
      if (d.auswahl.projektId === p.id) d.auswahl = {}
      d.kunden = d.kunden.filter((k) => d.projekte.some((q) => q.kundeId === k.id))
    },
    () => { if (p) { p.name = 'Projekt ' + z(12); if (z(2)) p.von = '2026-01-0' + (1 + z(9)); else delete p.von } },
    () => {
      if (!d.laufend) { const s = T0 + (2000 + z(500)) * M; d.laufend = { id: neu(), start: s, gewaehlt: s, ...d.auswahl }; return }
      const { gewaehlt, pauseSeit, ...x } = d.laufend; delete d.laufend
      d.eintraege.push({ ...x, ende: x.start + (10 + z(200)) * M })
    },
    () => { const l = d.laufend; if (l) { if (l.pauseSeit) { l.pause = 3 * M; delete l.pauseSeit } else l.pauseSeit = l.start + M * (4 + z(60)) } },
    () => { d.auswahl = zu() },
    () => { const t = `2026-0${1 + z(9)}-01`; if (d.frei[t] && z(2)) delete d.frei[t]; else d.frei[t] = ['urlaub', 'krank'][z(2)] },
    () => { if (p) d.notizen[p.id] = '☐ Ä' + z(9) },
    () => { if (z(2)) d.soll = [z(9), null, 7.5, 8, 8, null, null]; else delete d.soll },
    () => { d.auto = !d.auto },
  ][z(15)]()
}
const leer = () => ({ version: 1, kunden: [], projekte: [], unterprojekte: [], eintraege: [], orte: [], auto: true, auswahl: {}, frei: {}, notizen: {} })
const mal = (d, n, wer) => { d = structuredClone(d); while (n--) aendern(d, wer); return d }
const faelle = []
for (let i = 0; i < 160; i++) {
  const b = mal(leer(), 12, 'b'), l = mal(b, z(7), 'l'), r = mal(b, z(7), 'r'), fern = !!z(2)
  faelle.push({ b, l, r, fern, aus: zusammen(b, l, r, fern) })
}
for (let i = 0; i < 40; i++) { // erstes Koppeln: getrennt entstandene Stände
  const l = mal(leer(), 14, 'l'), r = mal(leer(), 14, 'r')
  faelle.push({ l, r, fern: true, aus: zusammen(null, namenAngleichen(l, r), r, true) })
}
const geheim = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8', k = await schluessel(geheim) // Bytes 0…31, nur zum Prüfen
globalThis.crypto.getRandomValues = (x) => x.fill(9) // gleichbleibende Datei
const block = Buffer.from(await packen(k, faelle[0].aus)).toString('base64')
writeFileSync(new URL('../Tests/abgleich.json', import.meta.url), JSON.stringify({ geheim, id: k.id, zugang: k.zugang, block, faelle }) + '\n')
console.log(faelle.length, 'Fälle')
