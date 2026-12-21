// Auswertung: Zeiträume, CSV, Markdown, PDF (jsPDF, wird erst beim ersten PDF geladen).
import { bezeichnung, namen, projekt, kunde, kontingentStand, tagBeginn, netto, ueberstunden, kontostand, FREI } from './daten.js'
import { datum, dauer, dezimal, uhr, kw, tagSchluessel, mitternacht, vorzeichen } from './format.js'

export function zeitraeume(jetzt = new Date()) {
  const t = new Date(jetzt); t.setHours(0, 0, 0, 0)
  const mo = new Date(t); mo.setDate(t.getDate() - ((t.getDay() + 6) % 7))
  const plus = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x }
  const m0 = new Date(t.getFullYear(), t.getMonth(), 1)
  const m1 = new Date(t.getFullYear(), t.getMonth() - 1, 1)
  const monat = (d) => d.toLocaleDateString('de-DE', { month: 'long', year: 'numeric' })
  return {
    w0: { name: 'Diese Woche', titel: 'KW ' + kw(mo), von: mo, bis: plus(mo, 7) },
    w1: { name: 'Letzte Woche', titel: 'KW ' + kw(plus(mo, -7)), von: plus(mo, -7), bis: mo },
    m0: { name: 'Dieser Monat', titel: monat(m0), von: m0, bis: new Date(t.getFullYear(), t.getMonth() + 1, 1) },
    m1: { name: 'Letzter Monat', titel: monat(m1), von: m1, bis: m0 },
  }
}

/**
 * Leistungszeitraum des gewählten Projekts als Auswertungszeitraum (nur Einträge dieses Projekts).
 * Fehlt Beginn oder Ende, gilt der erste Eintrag des Projekts bzw. heute.
 */
export function leistungszeitraum(d, jetzt = Date.now()) {
  const p = projekt(d, d.auswahl?.projektId)
  if (!p) return null
  const eigene = d.eintraege.filter((e) => e.projektId === p.id).map((e) => e.start)
  const von = p.von ? tagBeginn(p.von) : +mitternacht(Math.min(jetzt, ...eigene))
  const bis = p.bis ? tagBeginn(p.bis) + 864e5 : +mitternacht(jetzt) + 864e5
  const k = kunde(d, p.kundeId)?.name
  return { name: 'Leistungszeitraum · ' + p.name, titel: p.name, unter: (k ? k + ' · ' : '') + 'Leistungszeitraum ', projektId: p.id, datei: p.name, von: new Date(von), bis: new Date(Math.max(bis, von + 864e5)) }
}

/** Einträge des Zeitraums, Summen je Projekt/Unterprojekt und Kontingente der beteiligten Projekte. */
export function bericht(d) {
  const z = (d.zeitraum === 'lz' && leistungszeitraum(d)) || zeitraeume()[d.zeitraum] || zeitraeume().w0
  const eintraege = d.eintraege.filter((e) => e.start >= +z.von && e.start < +z.bis && (!z.projektId || e.projektId === z.projektId)).sort((a, b) => a.start - b.start)
  const gruppen = new Map()
  let summe = 0, offen = 0
  for (const e of eintraege) {
    const ms = netto(e)
    summe += ms
    if (!e.projektId) offen += ms
    const [k, p, u] = e.projektId ? namen(d, e) : ['', 'nicht zugeordnet', '']
    const s = p + '|' + u
    const g = gruppen.get(s) || { k, p, u, ms: 0, offen: !e.projektId }
    g.ms += ms
    gruppen.set(s, g)
  }
  const zeilen = [...gruppen.values()].sort((a, b) => a.offen - b.offen || a.p.localeCompare(b.p, 'de') || a.u.localeCompare(b.u, 'de'))
  // Projekte mit Kontingent oder Leistungszeitraum, die im Zeitraum vorkommen: Stand heute
  const kontingente = [...new Set(eintraege.map((e) => e.projektId).filter(Boolean))]
    .map((id) => projekt(d, id)).filter((p) => p && (p.kontingent || p.von || p.bis))
    .sort((a, b) => a.name.localeCompare(b.name, 'de'))
    .map((p) => ({ p, kunde: kunde(d, p.kundeId)?.name ?? '', zeitraum: leistung(p), ...kontingentStand(d, p) }))
  // Überstunden nur für Kalenderzeiträume (nicht für den projektbezogenen Leistungszeitraum)
  const u = z.projektId ? null : ueberstunden(d, z.von, z.bis)
  const frei = Object.entries(d.frei || {}).filter(([k]) => k >= tagSchluessel(z.von) && k < tagSchluessel(z.bis)).sort()
    .map(([k, a]) => `${datum(tagBeginn(k))} ${FREI[a]}`)
  const konto = u && { ...u, stand: kontostand(d), ab: d.konto.ab, frei }
  return { z, eintraege, zeilen, summe, offen, kontingente, konto, letzterTag: new Date(+z.bis - 1) }
}
const tag = (s) => s.split('-').reverse().join('.')
export const leistung = (p) => (p.von && p.bis ? `${tag(p.von)} – ${tag(p.bis)}` : p.von ? 'ab ' + tag(p.von) : p.bis ? 'bis ' + tag(p.bis) : '')
const rest = (k, minus = '−') => (k.soll === null ? '' : k.rest >= 0 ? dauer(k.rest) : minus + dauer(-k.rest))

const sauber = (s) => s.normalize('NFC').replace(/[^\p{L}\p{N}]+/gu, '-').replace(/^-|-$/g, '').slice(0, 40)
const dateiname = (b, endung) => `Arbeitszeiten_${b.z.datei ? sauber(b.z.datei) + '_' : ''}${tagSchluessel(b.z.von)}_bis_${tagSchluessel(b.letzterTag)}.${endung}`

const zeit = (e) => `${uhr(e.start)}–${uhr(e.ende)}` + (e.pause ? ` (Pause ${dauer(e.pause)})` : '')

export function csv(d) {
  const b = bericht(d)
  const q = (v) => '"' + String(v).replace(/"/g, '""') + '"'
  const zeilen = [['Datum', 'Beginn', 'Ende', 'Pause (h:mm)', 'Dauer (h:mm)', 'Dauer (Std.)', 'Projekt', 'Unterprojekt', 'Kunde'].join(';')]
  for (const e of b.eintraege) {
    const [k, p, u] = e.projektId ? namen(d, e) : ['', 'nicht zugeordnet', '']
    zeilen.push([datum(e.start), uhr(e.start), uhr(e.ende), e.pause ? dauer(e.pause) : '', dauer(netto(e)), dezimal(netto(e)), q(p), q(u), q(k)].join(';'))
  }
  if (b.konto) {
    const k = b.konto
    zeilen.push('', ['Überstunden', 'Soll', 'Ist', 'Saldo im Zeitraum', 'Kontostand gesamt'].join(';'),
      ['ab ' + datum(tagBeginn(k.ab)), dauer(k.soll), dauer(k.ist), vorzeichen(k.saldo, '-'), vorzeichen(k.stand, '-')].join(';'))
    if (k.frei.length) zeilen.push('Freie Tage;' + q(k.frei.join(', ')))
  }
  // BOM, damit Excel die Umlaute erkennt
  return { name: dateiname(b, 'csv'), typ: 'text/csv', inhalt: '\uFEFF' + zeilen.join('\r\n') + '\r\n' }
}

export function markdown(d) {
  const b = bericht(d)
  const zelle = (v) => String(v || '–').replace(/\|/g, '\\|')
  let md = `# Arbeitszeiten ${b.z.titel}\n\n${b.z.unter ?? ''}${datum(b.z.von)} – ${datum(b.letzterTag)} · gesamt **${dauer(b.summe)} h** (${dezimal(b.summe)} Std.)`
  if (b.offen) md += ` · davon ${dauer(b.offen)} h nicht zugeordnet`
  md += '\n\n## Übersicht\n\n| Projekt | Unterprojekt | Kunde | Stunden |\n|---|---|---|---:|\n'
  for (const g of b.zeilen) md += `| ${zelle(g.p)} | ${zelle(g.u)} | ${zelle(g.k)} | ${dauer(g.ms)} |\n`
  md += `| **Summe** | | | **${dauer(b.summe)}** |\n`
  if (b.kontingente.length) {
    md += `\n## Kontingente (Stand ${datum(Date.now())})\n\n| Projekt | Kunde | Leistungszeitraum | Kontingent | erfasst | Rest |\n|---|---|---|---:|---:|---:|\n`
    for (const k of b.kontingente) md += `| ${zelle(k.p.name)} | ${zelle(k.kunde)} | ${zelle(k.zeitraum)} | ${k.soll ? dauer(k.soll) : '–'} | ${dauer(k.ms)} | ${rest(k) || '–'} |\n`
  }
  if (b.konto) {
    const k = b.konto
    md += `\n## Überstunden (Konto ab ${datum(tagBeginn(k.ab))})\n\n| Soll | Ist | Saldo im Zeitraum | Kontostand gesamt |\n|---:|---:|---:|---:|\n`
    md += `| ${dauer(k.soll)} | ${dauer(k.ist)} | ${vorzeichen(k.saldo)} | **${vorzeichen(k.stand)}** |\n`
    if (k.frei.length) md += `\nFreie Tage: ${k.frei.join(', ')}\n`
  }
  md += `\n## Einträge\n\n| Datum | Zeit | Dauer | Zuordnung |\n|---|---|---:|---|\n`
  for (const e of b.eintraege) md += `| ${datum(e.start)} | ${zeit(e)} | ${dauer(netto(e))} | ${zelle(bezeichnung(d, e))} |\n`
  return { name: dateiname(b, 'md'), typ: 'text/markdown', inhalt: md }
}

function skript(src) {
  return new Promise((ok, fehler) => {
    if (document.querySelector(`script[src="${src}"]`)) return ok()
    const s = document.createElement('script')
    s.src = src; s.onload = () => ok(); s.onerror = () => fehler(new Error('Laden fehlgeschlagen: ' + src))
    document.head.appendChild(s)
  })
}

// Hervorhebung im PDF passend zur gewählten Akzentfarbe (Amber dunkler, damit es auf Weiß lesbar bleibt)
const ORANGE = (() => { try { return localStorage.getItem('zeit.akzent') === 'rot' ? [255, 106, 61] : [200, 120, 0] } catch { return [200, 120, 0] } })()
export async function pdf(d) {
  await skript('vendor/jspdf.umd.min.js')
  await skript('vendor/jspdf.plugin.autotable.min.js')
  const { jsPDF } = window.jspdf
  const b = bericht(d)
  const doc = new jsPDF()
  doc.setFont('helvetica', 'bold').setFontSize(18).text(`Arbeitszeiten ${b.z.titel}`, 18, 22)
  doc.setFont('helvetica', 'normal').setFontSize(10).setTextColor(100)
    .text(`${b.z.unter ?? ''}${datum(b.z.von)} – ${datum(b.letzterTag)} · erstellt am ${datum(Date.now())}`, 18, 29)
  doc.setTextColor(0)

  // Übersicht: Projekt fett mit Summe (und Kunde), darunter die Unterprojekte
  const body = []
  let letzter = null
  for (const g of b.zeilen) {
    if (g.p !== letzter) {
      const s = b.zeilen.filter((x) => x.p === g.p).reduce((a, x) => a + x.ms, 0)
      body.push([{ content: g.p, styles: { fontStyle: 'bold', textColor: g.offen ? ORANGE : 0 } }, { content: g.k, styles: { textColor: 90 } }, { content: dauer(s), styles: { fontStyle: 'bold' } }])
      letzter = g.p
    }
    if (g.u) body.push([{ content: '   ' + g.u }, '', dauer(g.ms)])
  }
  const tabelle = { theme: 'plain', margin: { left: 18, right: 18 }, styles: { fontSize: 10, cellPadding: 1.8, lineColor: 210, lineWidth: { bottom: 0.2 } }, headStyles: { fontStyle: 'bold', lineWidth: { bottom: 0.5 }, lineColor: 0 } }
  doc.setFont('helvetica', 'bold').setFontSize(12).text('Übersicht', 18, 42)
  doc.autoTable({
    ...tabelle, startY: 45,
    head: [['Projekt / Unterprojekt', 'Kunde', { content: 'Stunden', styles: { halign: 'right' } }]],
    body, foot: [[{ content: 'Summe', colSpan: 2 }, { content: dauer(b.summe) + ' h', styles: { halign: 'right' } }]],
    footStyles: { fontStyle: 'bold', lineWidth: { top: 0.6 }, lineColor: 0 },
    columnStyles: { 2: { halign: 'right', cellWidth: 24 } },
  })
  if (b.kontingente.length) {
    const y0 = doc.lastAutoTable.finalY + 12
    doc.setFont('helvetica', 'bold').setFontSize(12).text('Kontingente', 18, y0)
    doc.setFont('helvetica', 'normal').setFontSize(9).setTextColor(100).text(`Stand ${datum(Date.now())}, erfasst im gesamten Leistungszeitraum`, 46, y0)
    doc.setTextColor(0)
    const r = { halign: 'right' }
    doc.autoTable({
      ...tabelle, startY: y0 + 3,
      head: [['Projekt', 'Leistungszeitraum', { content: 'Kontingent', styles: r }, { content: 'erfasst', styles: r }, { content: 'Rest', styles: r }]],
      body: b.kontingente.map((k) => [k.p.name + (k.kunde ? '\n' + k.kunde : ''), k.zeitraum || '–', k.soll ? dauer(k.soll) + ' h' : '–', dauer(k.ms) + ' h',
        { content: k.soll ? rest(k, '-') + ' h' : '–', styles: { textColor: k.soll && k.rest < 0 ? [217, 72, 15] : 0, fontStyle: 'bold' } }]),
      columnStyles: { 1: { cellWidth: 46 }, 2: { halign: 'right', cellWidth: 24 }, 3: { halign: 'right', cellWidth: 22 }, 4: { halign: 'right', cellWidth: 22 } },
    })
  }
  if (b.konto) {
    const k = b.konto, r = { halign: 'right' }, y0 = doc.lastAutoTable.finalY + 12
    doc.setFont('helvetica', 'bold').setFontSize(12).text('Überstunden', 18, y0)
    doc.setFont('helvetica', 'normal').setFontSize(9).setTextColor(100).text(`Konto ab ${datum(tagBeginn(k.ab))}, Stand ${datum(Date.now())}`, 46, y0)
    doc.setTextColor(0)
    doc.autoTable({
      ...tabelle, startY: y0 + 3,
      head: [[{ content: 'Soll', styles: r }, { content: 'Ist', styles: r }, { content: 'Saldo im Zeitraum', styles: r }, { content: 'Kontostand gesamt', styles: r }]],
      body: [[dauer(k.soll) + ' h', dauer(k.ist) + ' h', vorzeichen(k.saldo, '-') + ' h', { content: vorzeichen(k.stand, '-') + ' h', styles: { fontStyle: 'bold' } }]],
      columnStyles: { 0: r, 1: r, 2: r, 3: r },
    })
    if (k.frei.length) {
      const zeilen = doc.setFontSize(9).splitTextToSize('Freie Tage: ' + k.frei.join(', '), 174)
      doc.setTextColor(100).text(zeilen, 18, doc.lastAutoTable.finalY + 5); doc.setTextColor(0)
      doc.lastAutoTable.finalY += 3 + zeilen.length * 4
    }
  }
  let y = doc.lastAutoTable.finalY + 12
  doc.setFont('helvetica', 'bold').setFontSize(12).text('Einträge', 18, y)
  doc.autoTable({
    ...tabelle, startY: y + 3,
    head: [['Datum', 'Zeit', 'Zuordnung', { content: 'Dauer', styles: { halign: 'right' } }]],
    body: b.eintraege.map((e) => [datum(e.start), zeit(e), { content: bezeichnung(d, e), styles: { textColor: e.projektId ? 0 : ORANGE } }, dauer(netto(e))]),
    columnStyles: { 0: { cellWidth: 26 }, 1: { cellWidth: 40 }, 3: { halign: 'right', cellWidth: 20 } },
  })
  const seiten = doc.getNumberOfPages()
  for (let i = 1; i <= seiten; i++) {
    doc.setPage(i)
    doc.setFont('helvetica', 'normal').setFontSize(8).setTextColor(130).text(`Seite ${i} von ${seiten}`, 192, 289, { align: 'right' })
  }
  return { name: dateiname(b, 'pdf'), typ: 'application/pdf', blob: doc.output('blob') }
}

/** Auf dem iPhone über das Teilen-Menü (Sichern in Dateien, Mail …), sonst als Download. */
export async function weitergeben(datei) {
  const blob = datei.blob || new Blob([datei.inhalt], { type: datei.typ + ';charset=utf-8' })
  const file = new File([blob], datei.name, { type: datei.typ })
  if (navigator.canShare?.({ files: [file] })) {
    try { await navigator.share({ files: [file], title: datei.name }); return 'geteilt' } catch (e) { if (e.name === 'AbortError') return 'abgebrochen' }
  }
  const a = document.createElement('a')
  a.href = URL.createObjectURL(blob); a.download = datei.name
  document.body.appendChild(a); a.click(); a.remove()
  setTimeout(() => URL.revokeObjectURL(a.href), 4000)
  return 'geladen'
}
