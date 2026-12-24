// Beispieldaten für die Bildschirmfotos im Workflow (Ausgabe auf stdout)
const jetzt = Date.now(), tag = new Date(jetzt); tag.setHours(0, 0, 0, 0)
const H = 3600e3, T = (n, h) => { const d = new Date(tag); d.setDate(d.getDate() + n); return +d + h * H }
const s = (t) => { const d = new Date(t); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}` }
const e = []
for (let n = -9; n < 0; n++) if (![0, 6].includes(new Date(T(n, 12)).getDay())) e.push({ id: 'v' + n, projektId: n % 2 ? 'p' : 'q', unterprojektId: n % 2 ? 'u' : null, start: T(n, 8.5), ende: T(n, 17.25), pause: 0.5 * H, ort: null })
const vor = (a, b, x) => ({ start: jetzt - a * H, ende: jetzt - b * H, ort: null, ...x })
e.push(vor(4.2, 3.1, { id: 'h1', projektId: 'q', unterprojektId: null }), vor(3, 1.4, { id: 'h2', projektId: 'p', unterprojektId: 'w', pause: 600e3 }), vor(1.2, 0.8, { id: 'h3', projektId: null, unterprojektId: null }))
console.log(JSON.stringify({ version: 1, kunden: [{ id: 'k', name: 'Muster GmbH' }],
  projekte: [{ id: 'p', kundeId: 'k', name: 'Website-Relaunch', von: s(T(-30, 1)), bis: s(T(40, 1)), kontingent: 40, kontingentTag: 4, kontingentWoche: 20 }, { id: 'q', kundeId: null, name: 'Intern', von: null, bis: null, kontingent: null }],
  unterprojekte: [{ id: 'u', projektId: 'p', name: 'Konzeption', kontingentWoche: 8 }, { id: 'w', projektId: 'p', name: 'Entwürfe' }], eintraege: e.filter((x) => x.ende > x.start),
  laufend: { id: 'l', projektId: 'p', unterprojektId: 'u', start: jetzt - 0.62 * H, ort: null, gewaehlt: jetzt }, auswahl: { projektId: 'p', unterprojektId: 'u' }, orte: [], auto: true,
  notizen: { u: '# Startseite\n☑ Texte vom Kunden anfordern\n☐ Entwurf Startseite mit neuem Logo abstimmen, danach Freigabe einholen und Termin für die Vorstellung vereinbaren\n☐ Bildrechte klären\n\nRückruf Freitag 10 Uhr\n• Domain läuft im März aus\n• Zugang liegt bei der IT', p: 'Wartungsvertrag bis März verlängern\n• Zugangsdaten beim Hoster erneuern' },
  soll: [8, 8, 8, 8, 6, null, null], konto: { ab: s(T(-9, 1)), start: 0 }, frei: {}, zeitraum: 'w0' }))
