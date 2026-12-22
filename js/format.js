// Kleine Formatierer für Zeiten und Daten (deutsch/englisch).
import { sprache } from './sprache.js'
export const zwei = (n) => String(n).padStart(2, '0')
export const tagSchluessel = (t) => { const d = new Date(t); return `${d.getFullYear()}-${zwei(d.getMonth() + 1)}-${zwei(d.getDate())}` }
/** Datum, deutsch 21.12.2026, englisch 21 Dec 2026 (ohne Verwechslung von Tag und Monat) */
export const datum = (t) => { const d = new Date(t); return sprache() === 'en' ? d.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : `${zwei(d.getDate())}.${zwei(d.getMonth() + 1)}.${d.getFullYear()}` }
export const uhr = (t) => { const d = new Date(t); return `${zwei(d.getHours())}:${zwei(d.getMinutes())}` }
/** Dauer als h:mm */
export const dauer = (ms) => { const m = Math.round(ms / 60000); return `${Math.floor(m / 60)}:${zwei(m % 60)}` }
/** Dauer mit Vorzeichen, z. B. +1:30 / −0:45 (PDF: minus = '-', Helvetica kennt U+2212 nicht) */
export const vorzeichen = (ms, minus = '−') => (Math.round(ms / 60000) < 0 ? minus : '+') + dauer(Math.abs(ms))
/** Stunden-Eingabe wie „3:30“, „-1:15“, „2,5“, „+2“ in ms; null bei ungültiger Eingabe */
export function stundenLesen(s) {
  const t = String(s).trim().replace('−', '-').replace(',', '.')
  if (t === '') return 0
  const m = t.match(/^([+-]?)(\d+)(?::(\d{1,2}))?$/) || t.match(/^([+-]?)(\d*\.\d+)()$/)
  if (!m || (m[3] && +m[3] > 59)) return null
  const h = Number(m[2]) + (m[3] ? Number(m[3]) / 60 : 0)
  return Math.round((m[1] === '-' ? -h : h) * 60) * 60e3
}
/** Dauer als Dezimalstunden, deutsch mit Komma */
export const dezimal = (ms) => { const s = (ms / 3600e3).toFixed(2); return sprache() === 'en' ? s : s.replace('.', ',') }
export const mitternacht = (t) => { const d = new Date(t); d.setHours(0, 0, 0, 0); return d }
export function kw(d) {
  const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
  t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7))
  return Math.ceil(((t - Date.UTC(t.getUTCFullYear(), 0, 1)) / 864e5 + 1) / 7)
}
