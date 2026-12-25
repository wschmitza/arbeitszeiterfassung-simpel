// Abgleich mit der Mac-App über ein verschlüsseltes Postfach (Dienst: abgleich/worker.js, Gegenstück: mac/Kern/Abgleich.swift).
// Aus einem gemeinsamen Geheimnis (per QR-Code vom Mac) entstehen Postfachnummer, Zugang und Schlüssel; beim Dienst kommen nur
// Nummer, Zugang und verschlüsselte Daten an. Zusammengeführt wird auf den Geräten, siehe zusammen.js.
import { nutzlast, gleich, zusammen, namenAngleichen } from './zusammen.js'

export const ADRESSE = 'https://zeitgeld-abgleich.wschmitza.workers.dev'
const VORSATZ = 'zeitgeld1:'
const te = new TextEncoder()
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('')
const ausB64 = (s) => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0))

/** Geheimnis aus dem Kopplungscode, null bei fremdem Inhalt */
export function codeLesen(text) {
  const m = String(text).trim().match(/^zeitgeld1:([A-Za-z0-9_-]{43})$/)
  return m ? m[1] : null
}
export const codeVon = (geheim) => VORSATZ + geheim

export async function schluessel(geheim) {
  const wurzel = await crypto.subtle.importKey('raw', ausB64(geheim), 'HKDF', false, ['deriveBits', 'deriveKey'])
  const art = (info) => ({ name: 'HKDF', hash: 'SHA-256', salt: new Uint8Array(0), info: te.encode('zeitgeld ' + info) })
  return {
    id: hex(await crypto.subtle.deriveBits(art('postfach'), wurzel, 128)), zugang: hex(await crypto.subtle.deriveBits(art('zugang'), wurzel, 256)),
    aes: await crypto.subtle.deriveKey(art('inhalt'), wurzel, { name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt']),
  }
}
const strom = async (daten, s) => new Uint8Array(await new Response(new Blob([daten]).stream().pipeThrough(s)).arrayBuffer())
/** JSON → gepackt → verschlüsselt: 12 Byte Zufall, dann Inhalt mit Prüfsumme (AES-256-GCM) */
export async function packen(k, d) {
  const iv = crypto.getRandomValues(new Uint8Array(12)), klar = await strom(te.encode(JSON.stringify(d)), new CompressionStream('deflate-raw'))
  const zu = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv, additionalData: te.encode(k.id) }, k.aes, klar))
  const aus = new Uint8Array(12 + zu.length); aus.set(iv); aus.set(zu, 12)
  return aus
}
export async function auspacken(k, b) {
  b = new Uint8Array(b)
  const klar = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: b.subarray(0, 12), additionalData: te.encode(k.id) }, k.aes, b.subarray(12))
  return JSON.parse(new TextDecoder().decode(await strom(klar, new DecompressionStream('deflate-raw'))))
}

export class Fehler extends Error { constructor(art) { super(art); this.art = art } } // 'beendet' | 'dienst'

/**
 * Ein Abgleich. `stand` = {geheim, version, basis}: basis ist der letzte gemeinsame Stand, version seine Nummer im Postfach.
 * `lies()` liefert die eigenen Daten, `schreib(neu, stand)` übernimmt Zusammengeführtes und den neuen Stand; beide werden ohne
 * Pause dazwischen aufgerufen, damit keine Eingabe verloren geht, die während der Übertragung kam.
 */
export async function abgleichen(stand, lies, schreib, muss = false) {
  const k = await schluessel(stand.geheim)
  let { version = 0, basis = null } = stand
  if (!basis) version = 0
  const ruf = async (method, inhalt) => {
    const a = await fetch(`${ADRESSE}/p/${k.id}`, { method, body: inhalt, cache: 'no-store', signal: AbortSignal.timeout(20e3), headers: { Authorization: 'Bearer ' + k.zugang, 'X-Version': String(version) } })
    if (a.status === 410) throw new Fehler('beendet')
    if (![200, 204, 404, 409].includes(a.status)) throw new Fehler('dienst')
    return a
  }
  for (let i = 0; i < 6; i++) {
    const a = await ruf('POST')
    let fern = null
    if (a.status === 200) { fern = await auspacken(k, await a.arrayBuffer()); if (fern.version !== 1) throw new Fehler('dienst'); version = Number(a.headers.get('X-Version')) }
    else if (a.status === 204) fern = basis
    else { if (muss) throw new Fehler('beendet'); version = 0 } // Postfach verfallen: neu anlegen
    const b = basis, eigen = (x) => (b || !fern ? x : namenAngleichen(x, fern))
    const lokal = eigen(nutzlast(lies())), m = fern ? zusammen(b, lokal, fern, true) : lokal
    if (!fern || !gleich(m, fern)) {
      const p = await ruf('PUT', await packen(k, m))
      if (p.status !== 200) { if (p.status === 404) version = 0; continue } // das andere Gerät war schneller
      version = Number(p.headers.get('X-Version'))
    }
    basis = m; muss = false
    const jetzt = eigen(nutzlast(lies())), neu = gleich(jetzt, lokal) ? m : zusammen(lokal, jetzt, m, true)
    schreib(gleich(neu, nutzlast(lies())) ? null : neu, { ...stand, version, basis, zuletzt: Date.now() })
    if (gleich(neu, m)) return
  }
}
