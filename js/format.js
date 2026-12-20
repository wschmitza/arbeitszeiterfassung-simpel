// Kleine Formatierer für Zeiten und Daten (deutsch).
export const zwei = (n) => String(n).padStart(2, '0')
export const tagSchluessel = (t) => { const d = new Date(t); return `${d.getFullYear()}-${zwei(d.getMonth() + 1)}-${zwei(d.getDate())}` }
export const datum = (t) => { const d = new Date(t); return `${zwei(d.getDate())}.${zwei(d.getMonth() + 1)}.${d.getFullYear()}` }
export const uhr = (t) => { const d = new Date(t); return `${zwei(d.getHours())}:${zwei(d.getMinutes())}` }
/** Dauer als h:mm */
export const dauer = (ms) => { const m = Math.round(ms / 60000); return `${Math.floor(m / 60)}:${zwei(m % 60)}` }
/** Dauer als Dezimalstunden mit Komma */
export const dezimal = (ms) => (ms / 3600e3).toFixed(2).replace('.', ',')
export const mitternacht = (t) => { const d = new Date(t); d.setHours(0, 0, 0, 0); return d }
export function kw(d) {
  const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
  t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
  return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 864e5 + 1) / 7)
}
