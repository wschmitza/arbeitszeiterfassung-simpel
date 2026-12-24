// Datenmodell und Speicherung.
// Verschlankt aus der alten App (wschmitza/arbeitszeiterfassung): flache Listen mit Verweis auf das
// übergeordnete Element, Einträge mit Beginn/Ende. Ohne Sätze, Taktung, Tätigkeiten, Status, Rechnungen.
// Gearbeitet wird projektbezogen: Ein Eintrag gehört zu Projekt (+ Unterprojekt); der Kunde hängt am Projekt.

import { tagSchluessel } from './format.js'
import { T } from './sprache.js'

const SCHLUESSEL = 'zeiterfassung.v1'

/**
 * @typedef {{id:string,name:string}} Kunde
 * @typedef {{id:string,kundeId:string|null,name:string,von:string|null,bis:string|null,kontingent:number|null} & Fristen} Projekt
 *   von/bis: Leistungszeitraum als 'JJJJ-MM-TT' (je optional), kontingent: Stunden insgesamt (optional)
 * @typedef {{kontingentTag?:number|null,kontingentWoche?:number|null,kontingentMonat?:number|null}} Fristen   Stunden je Tag, Woche (Mo–So), Monat (optional)
 * @typedef {{id:string,projektId:string,name:string,kontingent?:number|null} & Fristen} Unterprojekt
 * @typedef {{projektId:string|null,unterprojektId:string|null}} Zuordnung
 * @typedef {Zuordnung & {id:string,start:number,ende:number,ort:string|null,pause?:number}} Eintrag   Zeiten in ms seit 1970; pause: abzuziehende Pausen in ms
 * @typedef {Zuordnung & {id:string,start:number,ort:string|null,gewaehlt:number,pause?:number,pauseSeit?:number|null}} Laufend   pauseSeit: gerade in Pause
 * @typedef {{id:string,name:string,lat:number,lon:number,radius:number}} Ort
 */

export function leer() {
  return {
    version: 1,
    /** @type {Kunde[]} */ kunden: [],
    /** @type {Projekt[]} */ projekte: [],
    /** @type {Unterprojekt[]} */ unterprojekte: [],
    /** @type {Eintrag[]} */ eintraege: [],
    /** @type {Laufend|null} */ laufend: null,
    /** @type {Zuordnung} */ auswahl: { projektId: null, unterprojektId: null },
    /** @type {Ort[]} */ orte: [],
    auto: true,
    /** @type {{ab:string,start:number}|null} */ konto: null, // Überstundenkonto: Beginn 'JJJJ-MM-TT', Anfangssaldo in ms
    /** @type {Object<string,'urlaub'|'krank'|'feiertag'>} */ frei: {}, // Tage ohne Soll, Schlüssel 'JJJJ-MM-TT'
    /** @type {(number|null)[]|null} */ soll: null, // Sollstunden Mo…So; null = keine Sollzeit (z. B. freiberuflich)
    /** @type {Object<string,string>} */ notizen: {}, // Text je Projekt- bzw. Unterprojekt-ID; bearbeitet wird er in der Mac-App
    zeitraum: 'w0',
  }
}

/** Prüft grob, ob etwas wie unsere Daten aussieht (auch für den Import einer Sicherung). */
export function gueltig(d) {
  return !!d && d.version === 1 && ['kunden', 'projekte', 'unterprojekte', 'eintraege', 'orte'].every((k) => Array.isArray(d[k]))
}

/**
 * Ältere Daten (mit Kunden-Balken) auf das projektbezogene Modell bringen:
 * Einträge, die nur einem Kunden zugeordnet waren, bekommen ein gleichnamiges Projekt dieses Kunden.
 */
export function migrieren(d) {
  const ersatz = new Map()
  const fix = (z) => {
    if (!z) return
    if (z.kundeId && !z.projektId) {
      if (!ersatz.has(z.kundeId)) {
        const k = kunde(d, z.kundeId)
        let p = d.projekte.find((x) => x.kundeId === z.kundeId && x.name === (k?.name ?? 'Projekt'))
        if (!p) { p = { id: neueId(), kundeId: z.kundeId, name: k?.name ?? 'Projekt' }; d.projekte.push(p) }
        ersatz.set(z.kundeId, p.id)
      }
      z.projektId = ersatz.get(z.kundeId); z.unterprojektId = null
    }
    delete z.kundeId
    if (!('projektId' in z)) z.projektId = null
    if (!('unterprojektId' in z)) z.unterprojektId = null
  }
  d.eintraege.forEach(fix); fix(d.laufend); fix(d.auswahl)
  d.frei ??= {}; d.konto ??= null; d.notizen ??= {}
  if (d.soll?.some((h) => h) && !d.konto) d.konto = { ab: tagSchluessel(Date.now()), start: 0 } // Sollzeit ohne Konto (Vorversion)
  delete d.pause // kurzzeitige Vorversion der Pause (eigener Zustand statt Feld am Eintrag)
  for (const p of d.projekte) { p.kundeId ??= null; p.von ??= null; p.bis ??= null; p.kontingent ??= null }
  return d
}

export function laden() {
  try {
    const d = JSON.parse(localStorage.getItem(SCHLUESSEL) || 'null')
    if (gueltig(d)) {
      const vorher = JSON.stringify(d), neu = migrieren({ ...leer(), ...d })
      if (JSON.stringify(neu) !== vorher) speichern(neu) // nur umgestellte Daten zurückschreiben, nie leere
      return neu
    }
  } catch {}
  return leer()
}

export function speichern(d) {
  try {
    localStorage.setItem(SCHLUESSEL, JSON.stringify(d))
    return true
  } catch {
    return false
  }
}

/** Bittet den Browser, die Daten nicht bei Platzmangel zu löschen. */
export function dauerhaftAnfragen() {
  navigator.storage?.persist?.().catch(() => {})
}

export const neueId = () => (crypto.randomUUID ? crypto.randomUUID() : Date.now().toString(36) + Math.random().toString(36).slice(2))

// Nachschlagen
export const kunde = (d, id) => d.kunden.find((x) => x.id === id)
export const projekt = (d, id) => d.projekte.find((x) => x.id === id)
export const unterprojekt = (d, id) => d.unterprojekte.find((x) => x.id === id)
export const unterprojekteVon = (d, projektId) => d.unterprojekte.filter((x) => x.projektId === projektId)
export const kundeVon = (d, z) => kunde(d, projekt(d, z.projektId)?.kundeId)

/** [Kunde, Projekt, Unterprojekt] als Namen; leere Teile als ''. */
export function namen(d, z) {
  return [kundeVon(d, z)?.name ?? '', projekt(d, z.projektId)?.name ?? '', unterprojekt(d, z.unterprojektId)?.name ?? '']
}
export function bezeichnung(d, z) {
  if (!z.projektId) return T('nicht zugeordnet')
  const [, p, u] = namen(d, z)
  return u ? p + ' · ' + u : p
}

/** Datum 'JJJJ-MM-TT' → Zeitpunkt (Tagesbeginn, lokale Zeit). */
/** Pausen eines Eintrags in ms (beim laufenden einschließlich einer gerade laufenden Pause). */
export const pausenMs = (e, jetzt = Date.now()) => (e.pause || 0) + (e.pauseSeit ? jetzt - e.pauseSeit : 0)
/** Arbeitszeit eines Eintrags ohne Pausen; beim laufenden bis jetzt. */
export const netto = (e, jetzt = Date.now()) => (e.ende ?? jetzt) - e.start - pausenMs(e, jetzt)

export const FREI = { urlaub: 'Urlaub', krank: 'krank', feiertag: 'Feiertag' }
const hatSoll = (d) => !!d.soll?.some((h) => h)
/** Sollzeit eines Tages in ms (freie Tage 0); null ohne eingestellte Sollzeit. */
export function sollAm(d, t) {
  if (!hatSoll(d)) return null
  if (d.frei?.[tagSchluessel(t)]) return 0
  return (d.soll[(new Date(t).getDay() + 6) % 7] || 0) * 3600e3
}
/**
 * Überstunden im Zeitraum [von, bis), frühestens ab Kontobeginn und höchstens bis heute.
 * Am laufenden Tag zählt nur Mehrarbeit über dem Soll – das Tagessoll wird erst nach Tagesende fällig,
 * sonst stünde das Konto tagsüber im Minus. Ohne Sollzeit oder Konto: null.
 */
export function ueberstunden(d, von, bis, jetzt = Date.now()) {
  if (!hatSoll(d) || !d.konto?.ab) return null
  const heute = tagSchluessel(jetzt), ist = new Map()
  const plus = (e) => { const k = tagSchluessel(e.start); ist.set(k, (ist.get(k) || 0) + netto(e, jetzt)) }
  d.eintraege.forEach(plus); if (d.laufend) plus(d.laufend)
  const tag = new Date(Math.max(+von, tagBeginn(d.konto.ab))); tag.setHours(0, 0, 0, 0)
  const ende = Math.min(+bis, tagBeginn(heute) + 864e5)
  let soll = 0, gearbeitet = 0, saldo = 0
  for (; +tag < ende; tag.setDate(tag.getDate() + 1)) {
    const k = tagSchluessel(tag), s = sollAm(d, tag), i = ist.get(k) || 0
    gearbeitet += i
    if (k === heute) { saldo += Math.max(0, i - s); soll += Math.min(s, i) } else { saldo += i - s; soll += s }
  }
  return { soll, ist: gearbeitet, saldo }
}
/** Kontostand gesamt: Anfangssaldo plus alle Tage seit Kontobeginn. */
export function kontostand(d, jetzt = Date.now()) {
  const u = ueberstunden(d, -Infinity, Infinity, jetzt)
  return u && u.saldo + (d.konto.start || 0)
}

export const tagBeginn = (s) => { const [j, m, t] = s.split('-').map(Number); return +new Date(j, m - 1, t) }

/** Kontingente: Feld am Projekt/Unterprojekt je Frist */
export const FRISTEN = { gesamt: 'kontingent', tag: 'kontingentTag', woche: 'kontingentWoche', monat: 'kontingentMonat' }
/** Laufender Tag, laufende Woche (Mo–So) bzw. laufender Monat als [von, bis) */
function frist(art, jetzt) {
  if (art === 'gesamt') return [-Infinity, Infinity]
  const t = new Date(jetzt), j = t.getFullYear(), m = t.getMonth(), mo = t.getDate() - ((t.getDay() + 6) % 7)
  if (art === 'monat') return [+new Date(j, m, 1), +new Date(j, m + 1, 1)]
  return art === 'woche' ? [+new Date(j, m, mo), +new Date(j, m, mo + 7)] : [+new Date(j, m, t.getDate()), +new Date(j, m, t.getDate() + 1)]
}

/**
 * Stand eines Stundenkontingents: erfasste Zeit des Projekts (alle Unterprojekte) bzw. nur des Unterprojekts u im
 * Leistungszeitraum, ohne Zeitraum über alle Einträge; je Tag/Woche/Monat nur in der laufenden Frist.
 * Der laufende Eintrag zählt mit.
 */
export function kontingentStand(d, p, jetzt = Date.now(), art = 'gesamt', u = null) {
  const lab = p.von ? tagBeginn(p.von) : -Infinity, lbis = p.bis ? tagBeginn(p.bis) + 864e5 : Infinity // bis einschließlich dieses Tages
  const [fab, fbis] = frist(art, jetzt), ab = Math.max(lab, fab), bis = Math.min(lbis, fbis)
  const passt = (e) => e.projektId === p.id && (!u || e.unterprojektId === u.id)
  let ms = 0
  for (const e of d.eintraege) if (passt(e) && e.start >= ab && e.start < bis) ms += netto(e)
  const l = d.laufend
  if (l && passt(l) && l.start < bis && jetzt > ab) ms += Math.max(0, Math.min(jetzt, bis) - Math.max(l.start, ab) - pausenMs(l, jetzt))
  const h = (u ?? p)[FRISTEN[art]], soll = h ? h * 3600e3 : null
  return {
    art, ms, soll,
    rest: soll === null ? null : soll - ms,
    anteil: soll ? ms / soll : null,
    phase: jetzt < lab ? 'vor' : jetzt >= lbis ? 'nach' : 'in',
  }
}
/** Alle eingetragenen Kontingente des Projekts bzw. des Unterprojekts u */
export const kontingente = (d, p, u = null, jetzt = Date.now()) => Object.keys(FRISTEN).filter((a) => (u ?? p)[FRISTEN[a]] > 0).map((a) => kontingentStand(d, p, jetzt, a, u))
/** Das Kontingent mit dem kleinsten Rest */
export const engstes = (liste) => liste.reduce((a, b) => (!a || b.rest < a.rest ? b : a), null)
