// Prüft im Workflow die laufende Mac-App gegen den Code der iPhone-App über den echten Dienst:
// node abgleich-pruefen.mjs pruefen|beenden <Datenordner>. Das Postfach wird am Ende gelöscht.
import { readFileSync, writeFileSync } from 'node:fs'
import { abgleichen, schluessel, ADRESSE } from '../../js/abgleich.js'
const [, , was, ordner] = process.argv, datei = ordner + '/daten.json', stand = () => JSON.parse(readFileSync(ordner + '/abgleich.json'))
const warte = async (text, f) => {
  for (let i = 0; i < 50; i++) { try { if (await f()) return console.log('ok:', text) } catch (e) { if (i === 49) console.log(e) } await new Promise((r) => setTimeout(r, 1000)) }
  console.log('::error::Abgleich: ' + text); process.exitCode = 1
}
const mac = () => JSON.parse(readFileSync(datei))
let d = { version: 1, kunden: [], projekte: [{ id: 'iphone-p', name: 'Intern' }], unterprojekte: [], orte: [{ id: 'o', name: 'Büro', lat: 1.5, lon: 2.5, radius: 100 }], eintraege: [{ id: 'iphone-e', projektId: 'iphone-p', start: 1.7e12, ende: 1.7e12 + 36e5 }], auswahl: {} }
let s = { geheim: stand().geheim }
const iphone = (muss) => abgleichen(s, () => d, (neu, st) => { if (neu) d = structuredClone(neu); s = st }, muss)
if (was === 'pruefen') {
  await warte('iPhone koppelt mit dem Code des Macs', async () => { await iphone(true); return d.eintraege.length > 5 })
  await warte('Eintrag und Ort vom iPhone am Mac, gleichnamiges Projekt vereint', () => { const m = mac(); return m.eintraege.find((e) => e.id === 'iphone-e')?.projektId === 'q' && m.orte.length === 1 && m.projekte.length === 2 })
  await warte('Mac zeigt die Kopplung', () => stand().gekoppelt === true)
  delete d.laufend; d.eintraege.push({ id: 'l', start: Date.now() - 36e5, ende: Date.now(), projektId: 'p', unterprojektId: 'u' }); await iphone()
  await warte('am iPhone gestoppt, Mac läuft nicht weiter', () => !mac().laufend && mac().eintraege.some((e) => e.id === 'l'))
  const m = mac(); m.projekte[0].name = 'Am Mac umbenannt'; writeFileSync(datei + '.neu', JSON.stringify(m)); (await import('node:fs')).renameSync(datei + '.neu', datei)
  await warte('Änderung am Mac kommt am iPhone an', async () => { await iphone(); return d.projekte.some((p) => p.name === 'Am Mac umbenannt') })
} else {
  const k = await schluessel(stand().geheim), a = await fetch(`${ADRESSE}/p/${k.id}`, { method: 'DELETE', headers: { Authorization: 'Bearer ' + k.zugang } })
  console.log('Postfach gelöscht:', a.status)
}
