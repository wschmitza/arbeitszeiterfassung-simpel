// Datenmodell und Speicherung.
// Verschlankt aus der alten App (wschmitza/arbeitszeiterfassung): flache Listen mit Verweis auf das
// übergeordnete Element, Einträge mit Beginn/Ende. Ohne Sätze, Taktung, Tätigkeiten, Status, Rechnungen.

const SCHLUESSEL = 'zeiterfassung.v1'

/**
 * @typedef {{id:string,name:string}} Kunde
 * @typedef {{id:string,kundeId:string,name:string}} Projekt
 * @typedef {{id:string,projektId:string,name:string}} Unterprojekt
 * @typedef {{kundeId:string|null,projektId:string|null,unterprojektId:string|null}} Zuordnung
 * @typedef {Zuordnung & {id:string,start:number,ende:number,ort:string|null}} Eintrag   Zeiten in ms seit 1970
 * @typedef {Zuordnung & {id:string,start:number,ort:string|null,gewaehlt:number}} Laufend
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
    /** @type {Zuordnung} */ auswahl: { kundeId: null, projektId: null, unterprojektId: null },
    /** @type {Ort[]} */ orte: [],
    auto: true,
    zeitraum: 'w0',
  }
}

/** Prüft grob, ob etwas wie unsere Daten aussieht (auch für den Import einer Sicherung). */
export function gueltig(d) {
  return !!d && d.version === 1 && ['kunden', 'projekte', 'unterprojekte', 'eintraege', 'orte'].every((k) => Array.isArray(d[k]))
}

export function laden() {
  try {
    const d = JSON.parse(localStorage.getItem(SCHLUESSEL) || 'null')
    if (gueltig(d)) return { ...leer(), ...d }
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
export const projekteVon = (d, kundeId) => d.projekte.filter((x) => x.kundeId === kundeId)
export const unterprojekteVon = (d, projektId) => d.unterprojekte.filter((x) => x.projektId === projektId)

/** [Kunde, Projekt, Unterprojekt] als Namen; leere Teile als ''. */
export function namen(d, z) {
  return [kunde(d, z.kundeId)?.name ?? '', projekt(d, z.projektId)?.name ?? '', unterprojekt(d, z.unterprojektId)?.name ?? '']
}
export function bezeichnung(d, z) {
  return z.kundeId ? namen(d, z).filter(Boolean).join(' · ') : 'nicht zugeordnet'
}
