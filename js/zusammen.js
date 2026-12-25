// Zusammenführen zweier Stände (Mac und iPhone) über den letzten gemeinsamen Stand, wie bei einer Textzusammenführung:
// Was nur eine Seite geändert hat, gilt. Haben beide dasselbe Feld geändert, gilt die eigene Seite (l). Eine Änderung schlägt
// eine Löschung, damit nie erfasste Zeit verloren geht. Gleiche Regeln in mac/Kern/Zusammen.swift, gemeinsame Prüfwerte
// aus mac/werkzeuge/abgleich.mjs.

const NUR_HIER = ['zeitraum', 'gesichert'] // gelten je Gerät
const MIN_EINTRAG_MS = 60e3
const ZUORDNUNG = ['projektId', 'unterprojektId']
// Felder, die nur zusammen einen Sinn ergeben
const GRUPPEN = { eintraege: [['start', 'ende', 'pause'], ZUORDNUNG], laufend: [['pause', 'pauseSeit'], [...ZUORDNUNG, 'gewaehlt']] }

/** Kopie ohne leere Felder: null und fehlend bedeuten dasselbe (in Listen bleibt null stehen). */
export function sauber(x) {
  if (Array.isArray(x)) return x.map((y) => sauber(y) ?? null)
  if (x && typeof x === 'object') return Object.fromEntries(Object.entries(x).filter(([, v]) => v != null).map(([k, v]) => [k, sauber(v)]))
  return x
}
/** Der Teil der Daten, der abgeglichen wird */
export function nutzlast(d) { const x = sauber(d); for (const k of NUR_HIER) delete x[k]; return x }
export function gleich(a, b) {
  if (a === b) return true
  if (!a || !b || typeof a !== 'object' || typeof b !== 'object' || Array.isArray(a) !== Array.isArray(b)) return false
  const ka = Object.keys(a)
  return ka.length === Object.keys(b).length && ka.every((k) => k in b && gleich(a[k], b[k]))
}

function wert(b, l, r, fern = false) {
  if (gleich(l, r) || gleich(b, r)) return l
  if (gleich(b, l)) return r
  return l === undefined ? r : r === undefined ? l : fern ? r : l
}
const vereint = (...o) => [...new Set(o.flatMap((x) => Object.keys(x ?? {})))]
function karte(b, l, r, fern) {
  const aus = {}
  for (const k of vereint(r, l)) { const w = wert(b?.[k], l?.[k], r?.[k], fern); if (w !== undefined) aus[k] = w }
  return aus
}
function felder(b, l, r, gruppen = []) {
  const teil = (x, g) => Object.fromEntries(g.filter((k) => x?.[k] !== undefined).map((k) => [k, x[k]]))
  const aus = {}
  for (const g of [...gruppen, ...vereint(r, l).filter((k) => !gruppen.flat().includes(k)).map((k) => [k])]) Object.assign(aus, wert(teil(b, g), teil(l, g), teil(r, g)))
  return aus
}
function saetze(b = [], l = [], r = [], gruppen) {
  const nach = (x) => new Map(x.map((y) => [y.id, y])), B = nach(b), L = nach(l), R = nach(r), aus = []
  for (const id of new Set([...R.keys(), ...L.keys()])) {
    const x = B.get(id), y = L.get(id), z = R.get(id)
    if (y && z) aus.push(felder(x, y, z, gruppen))
    else if (!x || !gleich(x, y ?? z)) aus.push(y ?? z) // neu oder drüben geändert; sonst hier bzw. dort gelöscht
  }
  return aus
}
/** Beendet einen laufenden Eintrag zum Zeitpunkt `ende`; undefined, wenn er zu kurz ist */
function beendet({ gewaehlt, pauseSeit, ...e }, ende) {
  ende = Math.min(ende, pauseSeit ?? ende)
  return ende - e.start - (e.pause ?? 0) < MIN_EINTRAG_MS ? undefined : { ...e, ende }
}

const leer = (d) => !d.eintraege?.length && !d.projekte?.length
const LISTEN = ['kunden', 'projekte', 'unterprojekte', 'eintraege', 'orte']
/**
 * b: letzter gemeinsamer Stand oder null, l: dieses Gerät, r: das andere (jeweils als `nutzlast`).
 * notizenFern: bei Notizen gilt im Zweifel die andere Seite (am iPhone, dort lassen sie sich nicht bearbeiten).
 */
export function zusammen(b, l, r, notizenFern = false) {
  // Plötzlich leere Daten sind ein Verlust (Speicher gelöscht, Datei beschädigt), kein Auftrag, überall zu löschen
  if (!b || (b.eintraege?.length && (leer(l) || leer(r)))) b = {}
  const m = {}
  for (const k of vereint(r, l)) if (![...LISTEN, 'laufend', 'auswahl', 'frei', 'notizen'].includes(k)) { const w = wert(b[k], l[k], r[k]); if (w !== undefined) m[k] = w }
  for (const k of LISTEN) m[k] = saetze(b[k], l[k], r[k], GRUPPEN[k])
  m.frei = karte(b.frei, l.frei, r.frei); m.notizen = karte(b.notizen, l.notizen, r.notizen, notizenFern)
  m.auswahl = wert(b.auswahl, l.auswahl, r.auswahl) ?? {}

  // Es läuft höchstens ein Eintrag; ein bereits beendeter läuft nicht weiter
  const fertig = new Set(m.eintraege.map((e) => e.id))
  let lauf = [wert(b.laufend, l.laufend, r.laufend)]
  if (l.laufend && r.laufend && !gleich(l.laufend, r.laufend) && !gleich(b.laufend, l.laufend) && !gleich(b.laufend, r.laufend))
    lauf = l.laufend.id === r.laufend.id ? [felder(b.laufend?.id === l.laufend.id ? b.laufend : {}, l.laufend, r.laufend, GRUPPEN.laufend)] : [l.laufend, r.laufend]
  lauf = lauf.filter((x) => x && !fertig.has(x.id)).sort((x, y) => x.start - y.start || (x.id < y.id ? -1 : 1))
  if (lauf.length === 2) { // auf beiden Geräten gestartet: der ältere endet, wo der neuere beginnt
    const e = beendet(lauf[0], lauf[1].start); if (e) m.eintraege.push(e)
    m.auswahl = Object.fromEntries(ZUORDNUNG.filter((k) => lauf[1][k] !== undefined).map((k) => [k, lauf[1][k]]))
  }
  if (lauf.length) m.laufend = lauf.at(-1)

  // Verweise auf hier Gelöschtes: wiederherstellen, wenn drüben noch darauf gebucht wurde
  const holen = (liste, id) => {
    if (id === undefined || m[liste].some((x) => x.id === id)) return true
    const x = [l, r, b].map((d) => d[liste]?.find((y) => y.id === id)).find(Boolean)
    if (x) m[liste].push(x)
    return !!x
  }
  const pruefen = (z) => {
    const aus = { ...z }
    if (!holen('projekte', aus.projektId)) delete aus.projektId
    if (!holen('unterprojekte', aus.unterprojektId)) delete aus.unterprojektId
    return aus
  }
  m.eintraege = m.eintraege.map(pruefen); if (m.laufend) m.laufend = pruefen(m.laufend)
  m.unterprojekte = m.unterprojekte.filter((u) => holen('projekte', u.projektId))
  m.projekte = m.projekte.map((p) => { if (holen('kunden', p.kundeId)) return p; const { kundeId, ...q } = p; return q })
  const da = (liste, id) => id === undefined || m[liste].some((x) => x.id === id)
  if (!da('projekte', m.auswahl.projektId)) m.auswahl = {}
  else if (!da('unterprojekte', m.auswahl.unterprojektId)) { const { unterprojektId, ...a } = m.auswahl; m.auswahl = a }
  return m
}

/**
 * Erstes Koppeln: Auf beiden Geräten getrennt angelegte Kunden, Projekte und Unterprojekte mit gleichem Namen werden eins.
 * Gibt den eigenen Stand mit den Kennungen des anderen Geräts zurück.
 */
export function namenAngleichen(l, r) {
  const neu = new Map(), id = (x) => neu.get(x) ?? x, klein = (s) => String(s ?? '').trim().toLowerCase()
  const suchen = (liste, passt) => {
    const vergeben = new Set(l[liste].map((x) => x.id))
    for (const x of l[liste]) {
      if (r[liste].some((y) => y.id === x.id)) continue
      const y = r[liste].find((z) => klein(z.name) === klein(x.name) && passt(x, z) && !vergeben.has(z.id))
      if (y) { neu.set(x.id, y.id); vergeben.add(y.id) }
    }
  }
  suchen('kunden', () => true); suchen('projekte', () => true); suchen('unterprojekte', (x, z) => id(x.projektId) === z.projektId)
  if (!neu.size) return l
  const um = (o) => o && Object.fromEntries(Object.entries(o).map(([k, v]) => [k, ['id', 'kundeId', 'projektId', 'unterprojektId'].includes(k) ? id(v) : v]))
  const aus = { ...l, auswahl: um(l.auswahl), notizen: Object.fromEntries(Object.entries(l.notizen ?? {}).map(([k, v]) => [id(k), v])) }
  for (const k of ['kunden', 'projekte', 'unterprojekte', 'eintraege']) aus[k] = l[k].map(um)
  if (l.laufend) aus.laufend = um(l.laufend)
  return aus
}
