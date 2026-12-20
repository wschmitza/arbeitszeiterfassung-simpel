// Auswertung: Zeiträume, CSV, Markdown, PDF (jsPDF, wird erst beim ersten PDF geladen).
import { bezeichnung, namen } from './daten.js'
import { datum, dauer, dezimal, uhr, kw, tagSchluessel } from './format.js'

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

/** Einträge des Zeitraums und Summen je Kunde/Projekt/Unterprojekt. */
export function bericht(d) {
  const z = zeitraeume()[d.zeitraum] || zeitraeume().w0
  const eintraege = d.eintraege.filter((e) => e.start >= +z.von && e.start < +z.bis).sort((a, b) => a.start - b.start)
  const gruppen = new Map()
  let summe = 0, offen = 0
  for (const e of eintraege) {
    const ms = e.ende - e.start
    summe += ms
    if (!e.kundeId) offen += ms
    const [k, p, u] = e.kundeId ? namen(d, e) : ['nicht zugeordnet', '', '']
    const s = k + '|' + p + '|' + u
    const g = gruppen.get(s) || { k, p, u, ms: 0, offen: !e.kundeId }
    g.ms += ms
    gruppen.set(s, g)
  }
  const zeilen = [...gruppen.values()].sort((a, b) => a.offen - b.offen || a.k.localeCompare(b.k, 'de') || a.p.localeCompare(b.p, 'de') || a.u.localeCompare(b.u, 'de'))
  return { z, eintraege, zeilen, summe, offen, letzterTag: new Date(+z.bis - 1) }
}

const dateiname = (b, endung) => `Arbeitszeiten_${tagSchluessel(b.z.von)}_bis_${tagSchluessel(b.letzterTag)}.${endung}`

export function csv(d) {
  const b = bericht(d)
  const q = (v) => '"' + String(v).replace(/"/g, '""') + '"'
  const zeilen = [['Datum', 'Beginn', 'Ende', 'Dauer (h:mm)', 'Dauer (Std.)', 'Kunde', 'Projekt', 'Unterprojekt'].join(';')]
  for (const e of b.eintraege) {
    const [k, p, u] = e.kundeId ? namen(d, e) : ['nicht zugeordnet', '', '']
    zeilen.push([datum(e.start), uhr(e.start), uhr(e.ende), dauer(e.ende - e.start), dezimal(e.ende - e.start), q(k), q(p), q(u)].join(';'))
  }
  // BOM, damit Excel die Umlaute erkennt
  return { name: dateiname(b, 'csv'), typ: 'text/csv', inhalt: '\uFEFF' + zeilen.join('\r\n') + '\r\n' }
}

export function markdown(d) {
  const b = bericht(d)
  const zelle = (v) => String(v || '–').replace(/\|/g, '\\|')
  let md = `# Arbeitszeiten ${b.z.titel}\n\n${datum(b.z.von)} – ${datum(b.letzterTag)} · gesamt **${dauer(b.summe)} h** (${dezimal(b.summe)} Std.)`
  if (b.offen) md += ` · davon ${dauer(b.offen)} h nicht zugeordnet`
  md += '\n\n## Übersicht\n\n| Kunde | Projekt | Unterprojekt | Stunden |\n|---|---|---|---:|\n'
  for (const g of b.zeilen) md += `| ${zelle(g.k)} | ${zelle(g.p)} | ${zelle(g.u)} | ${dauer(g.ms)} |\n`
  md += `| **Summe** | | | **${dauer(b.summe)}** |\n\n## Einträge\n\n| Datum | Zeit | Dauer | Zuordnung |\n|---|---|---:|---|\n`
  for (const e of b.eintraege) md += `| ${datum(e.start)} | ${uhr(e.start)}–${uhr(e.ende)} | ${dauer(e.ende - e.start)} | ${zelle(bezeichnung(d, e))} |\n`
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

const ORANGE = [255, 106, 61]
export async function pdf(d) {
  await skript('vendor/jspdf.umd.min.js')
  await skript('vendor/jspdf.plugin.autotable.min.js')
  const { jsPDF } = window.jspdf
  const b = bericht(d)
  const doc = new jsPDF()
  doc.setFont('helvetica', 'bold').setFontSize(18).text(`Arbeitszeiten ${b.z.titel}`, 18, 22)
  doc.setFont('helvetica', 'normal').setFontSize(10).setTextColor(100)
    .text(`${datum(b.z.von)} – ${datum(b.letzterTag)} · erstellt am ${datum(Date.now())}`, 18, 29)
  doc.setTextColor(0)

  // Übersicht: Kunde fett mit Summe, darunter Projekte/Unterprojekte
  const body = []
  let letzter = null
  for (const g of b.zeilen) {
    if (g.k !== letzter) {
      const s = b.zeilen.filter((x) => x.k === g.k).reduce((a, x) => a + x.ms, 0)
      body.push([{ content: g.k, colSpan: 3, styles: { fontStyle: 'bold', textColor: g.offen ? ORANGE : 0 } }, { content: dauer(s), styles: { fontStyle: 'bold' } }])
      letzter = g.k
    }
    if (g.p || g.u) body.push(['', g.p || '–', g.u || '–', dauer(g.ms)])
  }
  const tabelle = { theme: 'plain', margin: { left: 18, right: 18 }, styles: { fontSize: 10, cellPadding: 1.8, lineColor: 210, lineWidth: { bottom: 0.2 } }, headStyles: { fontStyle: 'bold', lineWidth: { bottom: 0.5 }, lineColor: 0 } }
  doc.setFont('helvetica', 'bold').setFontSize(12).text('Übersicht', 18, 42)
  doc.autoTable({
    ...tabelle, startY: 45,
    head: [['Kunde', 'Projekt', 'Unterprojekt', { content: 'Stunden', styles: { halign: 'right' } }]],
    body, foot: [[{ content: 'Summe', colSpan: 3 }, { content: dauer(b.summe) + ' h', styles: { halign: 'right' } }]],
    footStyles: { fontStyle: 'bold', lineWidth: { top: 0.6 }, lineColor: 0 },
    columnStyles: { 3: { halign: 'right' } },
  })
  let y = doc.lastAutoTable.finalY + 12
  doc.setFont('helvetica', 'bold').setFontSize(12).text('Einträge', 18, y)
  doc.autoTable({
    ...tabelle, startY: y + 3,
    head: [['Datum', 'Zeit', 'Zuordnung', { content: 'Dauer', styles: { halign: 'right' } }]],
    body: b.eintraege.map((e) => [datum(e.start), `${uhr(e.start)}–${uhr(e.ende)}`, { content: bezeichnung(d, e), styles: { textColor: e.kundeId ? 0 : ORANGE } }, dauer(e.ende - e.start)]),
    columnStyles: { 0: { cellWidth: 26 }, 1: { cellWidth: 28 }, 3: { halign: 'right', cellWidth: 20 } },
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
