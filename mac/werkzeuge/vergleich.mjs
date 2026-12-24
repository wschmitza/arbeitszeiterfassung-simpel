// Rechnet Beispieldaten mit dem Code der iPhone-App durch und legt die Ergebnisse als Prüfwerte für die Swift-Tests ab.
// Aufruf: TZ=Europe/Berlin node mac/werkzeuge/vergleich.mjs
import { writeFileSync } from 'node:fs'
import { mock } from 'node:test'
const JETZT = +new Date(2026, 11, 23, 15, 30)
mock.timers.enable({ apis: ['Date'], now: JETZT })
globalThis.NodeFilter = { SHOW_TEXT: 4 }
globalThis.document = { documentElement: { lang: 'de' }, querySelectorAll: () => [], createTreeWalker: () => ({ nextNode: () => null }), body: {} }
globalThis.localStorage = { getItem: () => null, setItem() {} }
const daten = await import('../../js/daten.js'), ex = await import('../../js/export.js')
const t = (m, d, h, min = 0) => +new Date(2026, m - 1, d, h, min)
const d = { ...daten.leer(),
  kunden: [{ id: 'k1', name: 'Müller & Söhne' }],
  projekte: [{ id: 'p1', kundeId: 'k1', name: 'Website-Relaunch', von: '2026-10-20', bis: '2026-12-31', kontingent: 37.5, kontingentTag: 6, kontingentWoche: 12, kontingentMonat: 60 }, { id: 'p2', kundeId: null, name: 'Büro "intern"', von: null, bis: null, kontingent: null }],
  unterprojekte: [{ id: 'u1', projektId: 'p1', name: 'Konzeption', kontingent: 20, kontingentWoche: 5 }, { id: 'u2', projektId: 'p1', name: 'Entwürfe' }],
  eintraege: [
    { id: 'e1', projektId: 'p1', unterprojektId: 'u1', start: t(10, 23, 9), ende: t(10, 23, 17), ort: null, pause: 30 * 60e3 },
    { id: 'e2', projektId: 'p1', unterprojektId: 'u2', start: t(10, 26, 8), ende: t(10, 26, 19), ort: 'Büro' }, // nach der Zeitumstellung
    { id: 'e3', projektId: 'p2', unterprojektId: null, start: t(12, 21, 9, 5), ende: t(12, 21, 18, 50), ort: null, pause: 45 * 60e3 },
    { id: 'e4', projektId: null, unterprojektId: null, start: t(12, 22, 9), ende: t(12, 22, 10, 15), ort: null },
    { id: 'e5', projektId: 'p1', unterprojektId: null, start: t(12, 22, 10, 15), ende: t(12, 22, 16), ort: null },
    { id: 'e6', projektId: 'p1', unterprojektId: 'u1', start: t(12, 23, 7), ende: t(12, 23, 12), ort: null }],
  laufend: { id: 'l', projektId: 'p1', unterprojektId: 'u1', start: t(12, 23, 12, 30), ort: null, gewaehlt: t(12, 23, 12, 30), pause: 10 * 60e3, pauseSeit: t(12, 23, 15) },
  auswahl: { projektId: 'p1', unterprojektId: 'u1' },
  notizen: { u1: '☐ Entwurf prüfen\n☑ Angebot' },
  soll: [8, 8, 7.5, 8, 6, null, null], konto: { ab: '2026-10-20', start: -75 * 60e3 }, frei: { '2026-11-02': 'urlaub', '2026-11-03': 'urlaub', '2026-12-21': 'krank' } }
const faelle = {}
for (const s of ['de', 'en']) for (const z of ['w0', 'w1', 'm0', 'm1', 'lz']) {
  document.documentElement.lang = s; d.zeitraum = z
  faelle[`${s}-${z}`] = { csv: ex.csv(d).inhalt, md: ex.markdown(d).inhalt, name: ex.csv(d).name }
}
d.zeitraum = 'w0'; document.documentElement.lang = 'de'
writeFileSync(new URL('../Tests/vergleich.json', import.meta.url), JSON.stringify({ jetzt: JETZT, daten: d, kontostand: daten.kontostand(d), kontingent: daten.kontingentStand(d, d.projekte[0]).ms, netto: daten.netto(d.laufend),
  fristen: ['tag', 'woche', 'monat'].map((a) => daten.kontingentStand(d, d.projekte[0], JETZT, a).ms), unter: daten.kontingente(d, d.projekte[0], d.unterprojekte[0]).map((s) => [s.ms, s.rest]), faelle }, null, 1) + '\n')
