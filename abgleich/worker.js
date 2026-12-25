// Verschlüsseltes Postfach für den Abgleich zwischen Mac und iPhone (Cloudflare Worker mit Durable Object).
// Der Dienst kennt weder Schlüssel noch Inhalt: Er bewahrt je Postfach einen verschlüsselten Block samt Version auf und nimmt
// einen neuen nur an, wenn der Absender den letzten kannte. So überschreibt kein Gerät ungesehen den Stand des anderen.
import { DurableObject } from 'cloudflare:workers'

const TAG = 864e5, AUFHEBEN = 180 * TAG // ungenutzte Postfächer verfallen; die Geräte haben ihre Daten ja selbst
const HOECHSTENS = 10 // Postfächer insgesamt, der Dienst ist nur für den eigenen Gebrauch
const MAX_BYTES = 1.9e6

const KOPF = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'POST, PUT, DELETE', 'Access-Control-Allow-Headers': 'Authorization, X-Version',
  'Access-Control-Expose-Headers': 'X-Version', 'Access-Control-Max-Age': '86400', 'Cache-Control': 'no-store' }
const antwort = (status, inhalt = null, version) => new Response(inhalt, { status, headers: version ? { ...KOPF, 'X-Version': String(version) } : KOPF })

export default {
  async fetch(req, env) {
    if (req.method === 'OPTIONS') return antwort(204)
    const id = new URL(req.url).pathname.match(/^\/p\/([0-9a-f]{32})$/)?.[1]
    const zugang = req.headers.get('Authorization')?.match(/^Bearer ([0-9a-f]{64})$/)?.[1]
    if (!id || !zugang) return antwort(404)
    if (env.BREMSE && !(await env.BREMSE.limit({ key: req.headers.get('CF-Connecting-IP') ?? '' })).success) return antwort(429)
    const pruef = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(zugang)))].map((x) => x.toString(16).padStart(2, '0')).join('')
    const fach = fachVon(env, id), version = Number(req.headers.get('X-Version')) || 0
    if (req.method === 'POST') { const a = await fach.lesen(pruef, version); return antwort(a.status, a.inhalt, a.version) }
    if (req.method === 'DELETE') return antwort(await fach.loeschen(pruef, id))
    if (req.method !== 'PUT') return antwort(405)
    if (Number(req.headers.get('Content-Length')) > MAX_BYTES) return antwort(413)
    const inhalt = await req.arrayBuffer()
    if (!inhalt.byteLength || inhalt.byteLength > MAX_BYTES) return antwort(413)
    const a = await fach.schreiben(pruef, version, inhalt, id)
    return antwort(a.status, null, a.version)
  },
}
const fachVon = (env, name) => { const n = env.EU === 'ja' ? env.POSTFACH.jurisdiction('eu') : env.POSTFACH; return n.get(n.idFromName(name)) }

export class Postfach extends DurableObject {
  async lesen(pruef, bekannt) {
    const k = await this.ctx.storage.get('kopf')
    if (!k) return { status: 404 }
    if (k.pruef !== pruef) return { status: 403 }
    if (k.geloescht) return { status: 410 }
    if (Date.now() - k.genutzt > TAG) await this.ctx.storage.put('kopf', { ...k, genutzt: Date.now() })
    return k.version === bekannt ? { status: 204, version: k.version } : { status: 200, version: k.version, inhalt: await this.ctx.storage.get('inhalt') }
  }
  async schreiben(pruef, bekannt, inhalt, id) {
    const s = this.ctx.storage
    let k = await s.get('kopf')
    if (k && k.pruef !== pruef) return { status: 403 }
    if (k?.geloescht) return { status: 410 }
    if (!k) {
      if (bekannt) return { status: 404 }
      if (!(await fachVon(this.env, 'verzeichnis').anmelden(id))) return { status: 507 }
      k = await s.get('kopf') // währenddessen kann das andere Gerät geschrieben haben
    }
    if ((k?.version ?? 0) !== bekannt) return { status: 409 }
    // Zeitstempel statt Zähler: Nach dem Verfall neu angelegt, wiederholt sich keine Version
    const version = Math.max(bekannt + 1, Date.now())
    await s.put({ kopf: { pruef, version, genutzt: Date.now() }, inhalt })
    if (!(await s.getAlarm())) await s.setAlarm(Date.now() + AUFHEBEN)
    return { status: 200, version }
  }
  /** Der Vermerk bleibt eine Weile stehen, damit das andere Gerät vom Ende erfährt und das Postfach nicht neu anlegt. */
  async loeschen(pruef, id) {
    const s = this.ctx.storage, k = await s.get('kopf')
    if (!k) return 204
    if (k.pruef !== pruef) return 403
    await s.delete('inhalt'); await s.put('kopf', { pruef, geloescht: true, version: k.version, genutzt: Date.now() })
    await fachVon(this.env, 'verzeichnis').abmelden(id)
    return 204
  }
  async alarm() {
    const s = this.ctx.storage, k = await s.get('kopf'), bis = (k?.genutzt ?? 0) + AUFHEBEN
    if (Date.now() < bis) return s.setAlarm(bis)
    await s.deleteAll()
  }
  // Nur im Fach „verzeichnis“: welche Postfächer es gibt
  async anmelden(id) {
    const jetzt = Date.now(), alle = Object.fromEntries(Object.entries((await this.ctx.storage.get('alle')) ?? {}).filter(([, t]) => jetzt - t < 2 * AUFHEBEN))
    if (!(id in alle) && Object.keys(alle).length >= HOECHSTENS) return false
    alle[id] = jetzt; await this.ctx.storage.put('alle', alle)
    return true
  }
  async abmelden(id) { const alle = (await this.ctx.storage.get('alle')) ?? {}; delete alle[id]; await this.ctx.storage.put('alle', alle) }
}
