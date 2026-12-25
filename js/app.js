// Zeitgeld – Oberfläche und Abläufe.
import * as daten from './daten.js'
import { bezeichnung, kunde, projekt, unterprojekt, unterprojekteVon, neueId, kontingentStand, kontingente, engstes, tagBeginn, netto, pausenMs, kontostand, ueberstunden, sollAm, FREI } from './daten.js'
import { zwei, uhr, dauer, datum, kw, tagSchluessel, mitternacht, vorzeichen, stundenLesen } from './format.js'
import * as ausgabe from './export.js'
import { abgleichen, codeLesen } from './abgleich.js'
import { nutzlast, zusammen } from './zusammen.js'
import { T, sprache, gebiet, festeTexte, spracheSetzen } from './sprache.js'

const $ = (id) => document.getElementById(id)
const $$ = (s) => [...document.querySelectorAll(s)]
const ruhig = matchMedia('(prefers-reduced-motion: reduce)').matches

const NEU_ZUORDNEN_MS = 2 * 60e3 // so lange gilt eine neue Auswahl noch für den laufenden Eintrag
const MIN_EINTRAG_MS = 60e3 // kürzere Einträge (versehentlich angetippt) werden verworfen
const VERLASSEN_MESSUNGEN = 2 // so viele Messungen außerhalb, bevor „verlassen“ gilt (GPS springt)
const NAMEN = { projektId: 'Projekt', unterprojektId: 'Unterprojekt' }
const KNAPP = 0.8 // ab diesem Anteil am Kontingent wird der Rest hervorgehoben
const LEER = () => ({ projektId: null, unterprojektId: null })
const TAG_KURZ = () => ({ weekday: 'short', day: 'numeric', month: sprache() === 'en' ? 'short' : 'numeric' })
const zahl = (h) => (sprache() === 'en' ? String(h) : String(h).replace('.', ',')) // Dezimalzeichen für Eingabefelder
const gleich = (a, b) => a.projektId === b.projektId && a.unterprojektId === b.unterprojektId

let D = daten.laden()
function sichern() {
  if (!daten.speichern(D)) meldung(T('Speichern fehlgeschlagen – Speicher voll?'))
  baldAbgleichen()
}

/* ---------- Ziel der Balken ---------- */
// Normalerweise die Auswahl für den nächsten/laufenden Eintrag; beim Bearbeiten der gewählte Eintrag.
let bearbeite = null // 'laufend' | Eintrags-ID | null
const bearbeitet = () => (bearbeite === 'laufend' ? D.laufend : bearbeite ? D.eintraege.find((e) => e.id === bearbeite) : null)
const ziel = () => bearbeitet() || D.auswahl
function liste(k, z = ziel()) {
  if (k === 'projektId') return D.projekte
  return z.projektId ? unterprojekteVon(D, z.projektId) : []
}
const nameVon = (k, id) => (k === 'projektId' ? projekt(D, id) : unterprojekt(D, id))?.name

/* ---------- Start / Stopp ---------- */
function start(ort = null) {
  const jetzt = Date.now()
  if (ort) D.auswahl = LEER() // automatisch: Zuordnung bleibt offen
  D.laufend = { id: neueId(), start: jetzt, ...D.auswahl, ort, gewaehlt: jetzt }
}
/** Beendet den laufenden Eintrag. Gibt false zurück, wenn er zu kurz war und verworfen wurde. */
function stopp(ende = Date.now()) {
  const l = D.laufend
  if (!l) return false
  D.laufend = null
  const { gewaehlt, pauseSeit, pause, ...e } = l
  if (pauseSeit) ende = Math.min(ende, pauseSeit) // Stopp in der Pause: Arbeit endete mit Pausenbeginn
  if (bearbeite === 'laufend') bearbeite = null
  if (ende - l.start - (pause || 0) < MIN_EINTRAG_MS) return false
  D.eintraege.push(pause ? { ...e, ende, pause } : { ...e, ende })
  return true
}
function umschalten() {
  if (D.laufend?.pauseSeit) fortsetzen()
  else if (D.laufend) { if (!stopp()) meldung(T('Unter einer Minute – verworfen')) } else start()
  sichern(); alles()
}
/* ---------- Pause ---------- */
// Ein Eintrag bleibt über die Pause hinweg erhalten; die Pausenzeit wird im Feld `pause` gesammelt
// und von der Dauer abgezogen.
function pausieren() {
  const l = D.laufend; if (!l || l.pauseSeit) return
  l.pauseSeit = Date.now()
  meldung(T('Pause – zum Fortsetzen auf „Weiter“'))
}
function fortsetzen() {
  const l = D.laufend; if (!l?.pauseSeit) return
  const p = Date.now() - l.pauseSeit
  l.pause = (l.pause || 0) + p; l.pauseSeit = null
  meldung(T('Weiter nach {d} h Pause', { d: dauer(p) }))
}
$('pausebtn').onclick = () => {
  const l = D.laufend; if (!l) return
  if (!l.pauseSeit) pausieren()
  else if (!stopp()) meldung(T('Unter einer Minute – verworfen'))
  else meldung(T('Beendet'))
  sichern(); alles()
}
// Neue Auswahl während der Aufnahme: kurz nach Start/letzter Wahl oder solange offen → gilt für den
// laufenden Eintrag, sonst endet der alte Eintrag und ein neuer beginnt.
function auswahlUebernehmen() {
  const l = D.laufend, a = D.auswahl
  if (!l || gleich(l, a)) return
  if (!l.projektId || Date.now() - l.gewaehlt < NEU_ZUORDNEN_MS) { Object.assign(l, a, { gewaehlt: Date.now() }); return }
  stopp(); start(); meldung(T('Gewechselt zu {n}', { n: bezeichnung(D, a) }))
}

/* ---------- Zifferblatt ---------- */
{
  // vier Striche (12, 3, 6, 9), die den Ring kreuzen
  const g = $('ticks')
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * Math.PI * 2, r1 = 73, r2 = 84
    const l = document.createElementNS('http://www.w3.org/2000/svg', 'line')
    l.setAttribute('x1', 100 + Math.sin(a) * r1); l.setAttribute('y1', 100 - Math.cos(a) * r1)
    l.setAttribute('x2', 100 + Math.sin(a) * r2); l.setAttribute('y2', 100 - Math.cos(a) * r2)
    g.appendChild(l)
  }
}
const SYMBOL = {
  start: '<svg viewBox="0 0 24 24"><path d="M7 4.5v15l12-7.5z" fill="currentColor"/></svg>',
  stopp: '<svg viewBox="0 0 24 24"><rect x="5.5" y="5.5" width="13" height="13" rx="2.5" fill="currentColor"/></svg>',
  pause: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="4.2" height="14" rx="1.6" fill="currentColor"/><rect x="13.8" y="5" width="4.2" height="14" rx="1.6" fill="currentColor"/></svg>',
  weg: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M6 6l12 12M18 6 6 18"/></svg>',
  kurzbefehl: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M13 3 5 14h6l-1 7 8-11h-6z"/></svg>',
}
function zeigeUhr() {
  const l = D.laufend, p = !!l?.pauseSeit, ms = l ? netto(l) : 0, s = Math.floor(ms / 1000)
  $('tnum').textContent = `${Math.floor(s / 3600)}:${zwei(Math.floor(s / 60) % 60)}:${zwei(s % 60)}`
  $('dial').classList.toggle('run', !!l && !p)
  $('dial').classList.toggle('pause', p)
  const f = (ms / 3600e3) % 1 // eine Runde = eine Stunde
  $('hand').setAttribute('transform', `rotate(${f * 360} 100 100)`)
  $('bogen').setAttribute('stroke-dasharray', `${f} 2`) // genutzte Zeit der laufenden Stunde, von 12 Uhr bis zum Punkt
  const offen = l && !l.projektId, soll = sollHeute()
  let text = p ? T('Pause seit {t} · {d} h', { t: uhr(l.pauseSeit), d: dauer(Date.now() - l.pauseSeit) }) : l ? (offen ? T('Projekt noch offen') : T('seit {t}', { t: uhr(l.start) }) + (l.ort ? ' · ' + l.ort : '')) : T('bereit'), ueber = false
  if (l && !p && !offen && soll !== null) {
    const ist = heuteMs()
    if (ist >= HOECHST_MS) { text = T('über 10 h – Höchstgrenze'); ueber = true }
    else if (ist > soll) { text = T('+{d} h über Soll', { d: dauer(ist - soll) }); ueber = true }
    else text = T('seit {t} · Soll um {s}', { t: uhr(l.start), s: uhr(Date.now() + soll - ist) })
  }
  $('tsub').textContent = text
  $('tsub').classList.toggle('open', !!offen || p || ueber)
  $('tstate').innerHTML = p ? SYMBOL.start + T('Weiter') : l ? SYMBOL.stopp + T('Stopp') : SYMBOL.start + T('Start')
  $('dial').setAttribute('aria-label', p ? T('Nach der Pause weiterarbeiten') : l ? T('Zeiterfassung stoppen, läuft seit {t}', { t: uhr(l.start) }) : T('Zeiterfassung starten'))
  const pb = $('pausebtn'), pz = p ? 'weg' : 'pause'
  pb.hidden = !l
  if (pb.dataset.z !== pz) {
    pb.dataset.z = pz
    pb.innerHTML = p ? SYMBOL.stopp : SYMBOL.pause
    pb.setAttribute('aria-label', p ? T('Pause beenden, nicht weiterarbeiten') : T('Pause'))
  }
}

/* ---------- Kopf ---------- */
function heuteMs(passt) {
  const k = tagSchluessel(Date.now()), ab = +mitternacht(Date.now())
  let ms = 0
  for (const e of D.eintraege) if (tagSchluessel(e.start) === k && (!passt || passt(e))) ms += netto(e)
  if (D.laufend && (!passt || passt(D.laufend))) ms += Math.min(netto(D.laufend), Date.now() - ab)
  return ms
}
function zeigeKopf() {
  const d = new Date(), ist = heuteMs(), soll = sollHeute()
  $('date').textContent = d.toLocaleDateString(gebiet(), { weekday: 'long', day: 'numeric', month: 'long' })
  $('kw').textContent = T('KW {n}', { n: kw(d) })
  $('sum').textContent = soll === null ? T('Heute {ist} h', { ist: dauer(ist) })
    : ist > soll ? T('Heute {ist} h · +{plus}', { ist: dauer(ist), plus: dauer(ist - soll) }) : T('Heute {ist} / {soll} h', { ist: dauer(ist), soll: dauer(soll) })
  $('sum').classList.toggle('ueber', soll !== null && ist > soll)
  sollPruefen(ist, soll)
}

/* ---------- Sollarbeitszeit ---------- */
const HOECHST_MS = 10 * 3600e3 // § 3 ArbZG: höchstens 10 h werktäglich
const WOCHENTAGE = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So']
/** Sollzeit für heute in ms; null, wenn keine Sollzeit eingestellt ist. An freien Tagen 0. */
const sollHeute = () => sollAm(D, Date.now())
// Hinweise je Tag nur einmal (beim Überschreiten, auch wenn die App erst danach geöffnet wird)
let gewarnt = { tag: '', soll: false, max: false }
function sollPruefen(ist, soll) {
  const tag = tagSchluessel(Date.now())
  if (gewarnt.tag !== tag) gewarnt = { tag, soll: false, max: false }
  if (soll === null || !D.laufend || D.laufend.pauseSeit) return
  if (!gewarnt.max && ist >= HOECHST_MS) { gewarnt.max = gewarnt.soll = true; meldung(T('10 Stunden erreicht – gesetzliche Höchstgrenze'), 8000) }
  else if (!gewarnt.soll && soll > 0 && ist >= soll) { gewarnt.soll = true; meldung(T('Soll von {d} h erreicht – alles darüber sind Überstunden', { d: dauer(soll) }), 8000) }
}
function zeigeSoll() {
  const box = $('solltage')
  if (!box.children.length) WOCHENTAGE.forEach((n, i) => {
    const l = document.createElement('label'); l.className = 'in'
    l.innerHTML = `<span>${T(n)}</span><input inputmode="decimal" autocomplete="off" placeholder="–" aria-label="${T('Sollstunden {t}', { t: T(n) })}">`
    const f = l.querySelector('input')
    f.onchange = () => {
      const v = f.value.trim().replace(',', '.'), h = v === '' ? null : Number(v)
      if (h !== null && (!Number.isFinite(h) || h < 0 || h > 24)) { meldung(T('Bitte Stunden zwischen 0 und 24 eintragen')); f.value = D.soll?.[i] == null ? '' : zahl(D.soll[i]); return }
      const s = D.soll ? [...D.soll] : Array(7).fill(null)
      s[i] = h; D.soll = s.some((x) => x !== null) ? s : null
      if (D.soll && !D.konto) D.konto = { ab: tagSchluessel(Date.now()), start: 0 } // Konto beginnt mit der ersten Sollzeit
      gewarnt.soll = gewarnt.max = false
      sichern(); alles()
    }
    box.appendChild(l)
  })
  ;[...box.querySelectorAll('input')].forEach((f, i) => {
    if (document.activeElement !== f) { const h = D.soll?.[i]; f.value = h == null ? '' : zahl(h) }
  })
  // Überstundenkonto und freie Tage
  const aktiv = !!D.soll && !!D.konto
  $('kontobox').hidden = !aktiv
  if (!aktiv) return
  const st = kontostand(D), w = $('kstandwert')
  w.textContent = vorzeichen(st) + ' h'; w.classList.toggle('plus', Math.round(st / 60000) > 0)
  if (document.activeElement !== $('kab')) { $('kab').value = D.konto.ab; $('kab').max = tagSchluessel(Date.now()) }
  if (document.activeElement !== $('kstart')) $('kstart').value = D.konto.start ? vorzeichen(D.konto.start) : ''
  for (const b of $$('#fart button')) b.setAttribute('aria-pressed', b.dataset.a === freiArt)
  const ul = $('freiliste'); ul.innerHTML = ''
  for (const r of freiBereiche().slice(0, 12)) {
    const li = document.createElement('li'), x = document.createElement('button')
    li.innerHTML = '<b></b><span></span>'
    li.querySelector('b').textContent = r.von === r.bis ? datum(tagBeginn(r.von)) : `${datum(tagBeginn(r.von))} – ${datum(tagBeginn(r.bis))}`
    li.querySelector('span').textContent = T(FREI[r.art])
    x.innerHTML = SYMBOL.weg; x.className = 'upS'; x.setAttribute('aria-label', T('Freie Tage entfernen'))
    x.onclick = () => { for (const k of r.tage) delete D.frei[k]; sichern(); alles() }
    li.appendChild(x); ul.appendChild(li)
  }
}
/** Freie Tage zu Bereichen gleicher Art zusammengefasst, neueste zuerst. */
function freiBereiche() {
  const tage = Object.keys(D.frei || {}).sort(), out = []
  for (const k of tage) {
    const r = out[out.length - 1], art = D.frei[k]
    if (r && r.art === art && tagSchluessel(tagBeginn(r.bis) + 864e5 + 3600e3) === k) { r.bis = k; r.tage.push(k) }
    else out.push({ von: k, bis: k, art, tage: [k] })
  }
  return out.reverse()
}
let freiArt = 'urlaub'
for (const b of $$('#fart button')) b.onclick = () => { freiArt = b.dataset.a; zeigeSoll() }
$('fok').onclick = () => {
  const von = $('fvon').value, bis = $('fbis').value || von
  if (!von) return meldung(T('Bitte ein Datum wählen'))
  if (bis < von) return meldung(T('„bis“ liegt vor „von“'))
  const t = new Date(tagBeginn(von)); let n = 0
  for (; tagSchluessel(t) <= bis && n < 366; t.setDate(t.getDate() + 1), n++) D.frei[tagSchluessel(t)] = freiArt
  $('fvon').value = $('fbis').value = ''
  sichern(); alles(); meldung(T(n === 1 ? '1 Tag eingetragen: {a}' : '{n} Tage eingetragen: {a}', { n, a: T(FREI[freiArt]) }))
}
$('kab').onchange = () => {
  const v = $('kab').value
  if (!v || v > tagSchluessel(Date.now())) { meldung(T('Beginn darf nicht in der Zukunft liegen')); $('kab').value = D.konto.ab; return }
  D.konto.ab = v; sichern(); alles()
}
$('kstart').onchange = () => {
  const ms = stundenLesen($('kstart').value)
  if (ms === null) { meldung(T('Anfangssaldo z. B. als 3:30, -1:15 oder 2,5')); $('kstart').value = D.konto.start ? vorzeichen(D.konto.start) : ''; return }
  D.konto.start = ms; $('kstart').value = ms ? vorzeichen(ms) : ''; sichern(); alles()
}

/* ---------- Auswahlbalken ---------- */
const FRIST_NAMEN = { gesamt: 'Gesamt', tag: 'Heute', woche: 'Woche', monat: 'Monat' }
// Füllstand: mit Kontingent der verbrauchte Anteil des knappsten, sonst Anteil am 8-Stunden-Tag (heute)
const fuellung = { projektId: 0, unterprojektId: 0 }
function zeigeBalken() {
  const z = ziel(), b = bearbeitet()
  document.body.classList.toggle('editing', !!b)
  const p = projekt(D, z.projektId), st = p ? kontingentStand(D, p) : null
  for (const el of $$('.pick')) {
    const k = el.dataset.k, w = el.querySelector('.well'), v = el.querySelector('.val'), L = liste(k, z), n = nameVon(k, z[k])
    const elternDa = k === 'projektId' || !!z.projektId
    w.classList.toggle('off', !elternDa)
    el.querySelector('.nx').disabled = !elternDa || !L.length || (k === 'projektId' && L.length < 2 && !!z.projektId)
    const i = L.findIndex((x) => x.id === z[k])
    el.querySelector('.pos').textContent = L.length > 1 && i >= 0 ? `${i + 1}/${L.length}` : ''
    v.textContent = n || (!elternDa ? T('zuerst Projekt') : !L.length ? (k === 'projektId' ? T('antippen zum Anlegen') : T('– keins –')) : k === 'projektId' ? T('– wählen –') : T('– ohne –'))
    v.classList.toggle('empty', !n)
    let info = '', anteil = 0
    const eng = p && n ? engstes(kontingente(D, p, k === 'projektId' ? null : unterprojekt(D, z.unterprojektId))) : null
    if (eng) {
      info = (eng.rest >= 0 ? T('· noch {d} h', { d: dauer(eng.rest) }) : T('· {d} h drüber', { d: dauer(-eng.rest) })) + (eng.art === 'gesamt' ? '' : ' · ' + T(FRIST_NAMEN[eng.art]))
      anteil = eng.anteil
    } else if (n && !b) {
      const ms = heuteMs((e) => e.projektId === z.projektId && (k === 'projektId' || e.unterprojektId === z.unterprojektId))
      if (ms >= 60000) info = T('· {d} h heute', { d: dauer(ms) })
      anteil = ms / (sollHeute() || 8 * 3600e3)
    }
    el.querySelector('.lab i').textContent = info
    el.querySelector('.pos').hidden = !!eng && eng.art !== 'gesamt' // Platz für die Frist
    fuellung[k] = Math.min(1, anteil)
    w.setAttribute('aria-label', T(NAMEN[k]) + ': ' + (n || T('keine Auswahl')) + (info ? ' ' + info.slice(2) : '') + (L.length ? T(', antippen für nächstes') : ''))
  }
  zeigeKontingent(p, st, unterprojekt(D, z.unterprojektId))
  zeigeBearbeiten()
}
const kurz = (s) => { if (sprache() === 'en') return datum(tagBeginn(s)).replace(/ 20(\d\d)$/, ' $1'); const [j, m, t] = s.split('-'); return `${t}.${m}.${j.slice(2)}` }
function zeigeKontingent(p, st, u) {
  const box = $('kont'), fristen = p ? kontingente(D, p).filter((s) => s.art !== 'gesamt') : [], unter = p && u ? kontingente(D, p, u) : []
  box.hidden = !p || !(p.kundeId || p.von || p.bis || p.kontingent || fristen.length || unter.length)
  if (box.hidden) return
  zeigeFristen($('kfristen'), fristen, '')
  zeigeFristen($('kunter'), unter, u?.name)
  $('kkunde').textContent = kunde(D, p.kundeId)?.name ?? (p.kontingent || !(p.von || p.bis) ? T('Stundenkontingent') : T('Leistungszeitraum'))
  $('kzeit').textContent = p.von && p.bis ? `${kurz(p.von)} – ${kurz(p.bis)}` : p.von ? T('ab {d}', { d: kurz(p.von) }) : p.bis ? T('bis {d}', { d: kurz(p.bis) }) : ''
  $('kzeit').classList.toggle('warnt', st.phase !== 'in')
  if (st.phase === 'nach') $('kzeit').textContent = T('Leistungszeitraum endete {d}', { d: kurz(p.bis) })
  if (st.phase === 'vor') $('kzeit').textContent = T('Leistungszeitraum ab {d}', { d: kurz(p.von) })
  box.classList.toggle('ohne', !st.soll)
  box.classList.toggle('ueber', !!st.soll && st.rest < 0)
  box.classList.toggle('knapp', !!st.soll && st.rest >= 0 && st.anteil >= KNAPP)
  if (st.soll) {
    $('kfill').style.width = Math.min(100, st.anteil * 100).toFixed(1) + '%'
    $('kstand').textContent = T('{a} von {b} h', { a: dauer(st.ms), b: dauer(st.soll) })
    $('krest').textContent = st.rest >= 0 ? T('noch {d} h · {p} %', { d: dauer(st.rest), p: Math.round(st.anteil * 100) }) : T('{d} h über Kontingent', { d: dauer(-st.rest) })
  } else {
    $('kstand').textContent = T(p.von || p.bis ? '{d} h erfasst im Zeitraum' : '{d} h erfasst', { d: dauer(st.ms) })
    $('krest').textContent = fristen.length || unter.length ? '' : T('kein Kontingent')
  }
}
/** Kontingente je Tag/Woche/Monat (beim Unterprojekt auch gesamt) als kleine Balken nebeneinander */
function zeigeFristen(box, liste, name) {
  box.hidden = !liste.length; box.innerHTML = ''
  if (name) { const n = document.createElement('b'); n.textContent = T('Unterprojekt') + ' · ' + name; box.appendChild(n) }
  for (const s of liste) {
    const f = document.createElement('div')
    f.className = s.rest < 0 ? 'ueber' : s.anteil >= KNAPP ? 'knapp' : ''
    f.innerHTML = '<span></span><em></em><div class="kbar" aria-hidden="true"><i></i></div>'
    f.querySelector('span').textContent = T(FRIST_NAMEN[s.art])
    f.querySelector('em').textContent = `${dauer(s.ms)} / ${dauer(s.soll)}`
    f.querySelector('i').style.width = Math.min(100, s.anteil * 100).toFixed(1) + '%'
    box.appendChild(f)
  }
}
/** Stunden aus einem Kontingentfeld: null = leer, NaN = ungültig */
const kontingentLesen = (feld) => { const t = feld.value.trim().replace(',', '.'), h = Number(t); return t === '' ? null : h > 0 ? h : NaN }
const KONTFELDER = { kontingent: 'pkont', kontingentTag: 'pkontT', kontingentWoche: 'pkontW', kontingentMonat: 'pkontM' }
function waehle(k, id) {
  const z = ziel()
  if (z[k] !== id) {
    z[k] = id
    if (k === 'projektId') z.unterprojektId = null
  }
  if (bearbeite === 'laufend') { D.laufend.gewaehlt = Date.now(); D.auswahl = { projektId: D.laufend.projektId, unterprojektId: D.laufend.unterprojektId } }
  else if (!bearbeite) auswahlUebernehmen()
  sichern(); alles()
}
function blaettern(k, richtung) {
  const z = ziel(), ids = liste(k).map((x) => x.id)
  if (k !== 'projektId') ids.push(null) // Unterprojekt darf leer bleiben
  if (!ids.length || (ids.length === 1 && ids[0] === z[k])) return
  const i = ids.indexOf(z[k] ?? null)
  waehle(k, ids[(i + richtung + ids.length) % ids.length])
  const v = document.querySelector(`.pick[data-k=${k}] .val`)
  v.classList.toggle('flip', false); v.classList.toggle('flipb', false); void v.offsetWidth
  v.classList.add(richtung > 0 ? 'flip' : 'flipb')
}
for (const el of $$('.pick')) {
  const k = el.dataset.k, w = el.querySelector('.well')
  el.querySelector('.nx').onclick = () => blaettern(k, 1)
  let x0 = null, gewischt = false
  w.addEventListener('pointerdown', (e) => { x0 = e.clientX; gewischt = false })
  w.addEventListener('pointerup', (e) => { if (x0 !== null && Math.abs(e.clientX - x0) > 40) { blaettern(k, e.clientX < x0 ? 1 : -1); gewischt = true } x0 = null })
  w.onclick = () => { if (gewischt) return; if (k === 'projektId' && !D.projekte.length) blattOeffnen('neuP'); else blaettern(k, 1) }
}
$('kont').onclick = () => { if (ziel().projektId) blattOeffnen('bearbP') }

/* ---------- Eintrag bearbeiten: zuordnen, Zeiten, löschen ---------- */
function zeigeBearbeiten() {
  const b = bearbeitet(), lauf = bearbeite === 'laufend'
  $('editbar').hidden = $('editpanel').hidden = !b
  if (!b) return
  $('edittxt').textContent = lauf ? T('Laufender Eintrag') : T('Eintrag vom {d}', { d: new Date(b.start).toLocaleDateString(gebiet(), TAG_KURZ()) })
  if (document.activeElement !== $('evon')) $('evon').value = uhr(b.start)
  if (document.activeElement !== $('ebis') && !lauf) $('ebis').value = uhr(b.ende)
  $('ebislab').hidden = $('edatlab').hidden = $('epauselab').hidden = lauf
  if (document.activeElement !== $('epause')) $('epause').value = b.pause ? Math.round(b.pause / 60e3) : ''
  if (document.activeElement !== $('edatum')) { $('edatum').value = tagSchluessel(b.start); $('edatum').max = tagSchluessel(Date.now()) }
  const ende = lauf ? Date.now() : b.ende
  const ueber = D.eintraege.filter((e) => e !== b && e.start < ende && e.ende > b.start)
  const pz = pausenMs(b)
  $('edauer').textContent = T('Dauer {d} h', { d: dauer(netto(b)) }) + (pz ? T(' (Pause {d})', { d: dauer(pz) }) : '') + (ueber.length ? T(' · überschneidet {x}', { x: ueber.map((e) => uhr(e.start) + '–' + uhr(e.ende)).join(', ') }) : '')
  $('edauer').style.color = ueber.length ? 'var(--acc)' : ''
}
function zeitAus(feld, basis) {
  const [h, m] = feld.value.split(':').map(Number)
  if (Number.isNaN(h) || Number.isNaN(m)) return null
  const d = new Date(basis); d.setHours(h, m, 0, 0); return +d
}
function zeitGeaendert() {
  const b = bearbeitet(); if (!b) return
  const lauf = bearbeite === 'laufend', von = zeitAus($('evon'), b.start), bis = lauf ? Date.now() : zeitAus($('ebis'), b.start)
  if (von === null || bis === null) return
  if (von >= bis) { meldung(T('Beginn muss vor dem Ende liegen')); zeigeBearbeiten(); return }
  if (!lauf && (b.pause || 0) >= bis - von) { meldung(T('Pause ist länger als die Zeitspanne')); zeigeBearbeiten(); return }
  if (bis > Date.now() + 60e3) { meldung(T('Ende liegt in der Zukunft')); zeigeBearbeiten(); return }
  b.start = von; if (!lauf) b.ende = bis
  sichern(); alles()
}
// Anderer Tag: Uhrzeiten und Dauer bleiben, der Eintrag wandert auf das gewählte Datum.
$('edatum').onchange = () => {
  const b = bearbeitet(); if (!b || bearbeite === 'laufend' || !$('edatum').value) return
  const [j, m, t] = $('edatum').value.split('-').map(Number), alt = new Date(b.start)
  const start = +new Date(j, m - 1, t, alt.getHours(), alt.getMinutes()), ende = start + (b.ende - b.start)
  if (ende > Date.now() + 60e3) { meldung(T('Ende liegt in der Zukunft')); $('edatum').value = tagSchluessel(b.start); return }
  b.start = start; b.ende = ende; sichern(); alles()
}
$('epause').onchange = () => {
  const b = bearbeitet(); if (!b || bearbeite === 'laufend') return
  const min = Math.round(Number($('epause').value.replace(',', '.')) || 0)
  if (min < 0 || min * 60e3 >= b.ende - b.start) { meldung(T('Pause muss kürzer als die Zeitspanne sein')); $('epause').value = b.pause ? Math.round(b.pause / 60e3) : ''; return }
  if (min) b.pause = min * 60e3; else delete b.pause
  sichern(); alles()
}
$('evon').onchange = zeitGeaendert
$('ebis').onchange = zeitGeaendert
$('eloeschen').onclick = () => {
  const b = bearbeitet(); if (!b || !confirm(T('Diesen Eintrag löschen?'))) return
  if (bearbeite === 'laufend') D.laufend = null; else D.eintraege = D.eintraege.filter((e) => e !== b)
  bearbeite = null; sichern(); alles(); meldung(T('Eintrag gelöscht'))
}
$('editdone').onclick = () => {
  const b = bearbeitet(), frueher = b && bearbeite !== 'laufend' && tagSchluessel(b.start) !== tagSchluessel(Date.now())
  bearbeite = null; alles()
  if (frueher && b.projektId) meldung(T('Gespeichert für {d} – zu sehen in der Auswertung', { d: new Date(b.start).toLocaleDateString(gebiet(), TAG_KURZ()) }))
}
$('nachtragen').onclick = () => {
  const ende = Math.floor(Date.now() / 60e3) * 60e3, start = Math.max(+mitternacht(ende), ende - 3600e3)
  const e = { id: neueId(), start, ende, ...LEER(), ort: null }
  if (ende - start < MIN_EINTRAG_MS) return meldung(T('Kurz nach Mitternacht – bitte später nachtragen'))
  D.eintraege.push(e); bearbeite = e.id; sichern(); alles()
  $('picks').scrollIntoView({ behavior: ruhig ? 'auto' : 'smooth', block: 'start' })
  meldung(T('Datum, Zeiten und Zuordnung einstellen, dann „Fertig“'))
}

/* ---------- Projekt anlegen/bearbeiten, Unterprojekt anlegen/umbenennen, entfernen ---------- */
let modus = 'neuP' // 'neuP' | 'neuU' | 'bearbP'
function blattOeffnen(m) {
  modus = m; $('addin').value = ''; zeigeBlatt(true)
  document.body.classList.add('sheet'); ebenenAbgleichen()
  setTimeout(() => (modus === 'neuU' ? $('addin') : $('pname')).focus({ preventScroll: true }), 60)
}
function blattZu() {
  if (document.activeElement?.blur && $('sheet').contains(document.activeElement)) document.activeElement.blur()
  document.body.classList.remove('sheet', 'hilfe', 'abgl')
  ebenenAbgleichen()
}
// Nach unten wischen schließt das Blatt (nur wenn es ganz nach oben gescrollt ist)
for (const el of [$('sheet'), $('hilfe'), $('abgl')]) {
  let y0 = null, dy = 0, spur = [] // spur: letzte Positionen für die Wischgeschwindigkeit
  const zurueck = () => { el.classList.remove('zieht'); el.style.transform = ''; $('veil').style.opacity = '' }
  el.addEventListener('touchstart', (e) => {
    if (el.scrollTop > 0 || e.touches.length > 1) { y0 = null; return }
    y0 = e.touches[0].clientY; dy = 0; spur = []
  }, { passive: true })
  el.addEventListener('touchmove', (e) => {
    if (y0 === null) return
    dy = e.touches[0].clientY - y0
    spur.push([Date.now(), dy]); if (spur.length > 5) spur.shift()
    if (dy <= 0) { if (el.classList.contains('zieht')) zurueck(); if (dy < -6) y0 = null; return } // nach oben: normal scrollen
    e.preventDefault()
    el.classList.add('zieht')
    el.style.transform = `translate(-50%, ${dy}px)`
    $('veil').style.opacity = String(Math.max(0, 1 - dy / el.offsetHeight))
  }, { passive: false })
  el.addEventListener('touchend', () => {
    if (y0 === null) return
    y0 = null
    const [t1, d1] = spur[0] || [Date.now(), dy], schnell = dy > 40 && (dy - d1) / Math.max(1, Date.now() - t1) > 0.5
    zurueck()
    if (dy > Math.min(120, el.offsetHeight / 4) || schnell) blattZu()
  })
  el.addEventListener('touchcancel', () => { y0 = null; zurueck() })
  // Griffzone oben: Zeigerereignisse mit touch-action:none – funktioniert auch, wenn iOS das Blatt sonst scrollen will
  const g = el.querySelector('.griff')
  let gy = null, gdy = 0, gspur = []
  g.addEventListener('pointerdown', (e) => { gy = e.clientY; gdy = 0; gspur = []; g.setPointerCapture(e.pointerId); el.classList.add('zieht') })
  g.addEventListener('pointermove', (e) => {
    if (gy === null) return
    gdy = Math.max(0, e.clientY - gy)
    gspur.push([Date.now(), gdy]); if (gspur.length > 5) gspur.shift()
    el.style.transform = `translate(-50%, ${gdy}px)`
    $('veil').style.opacity = String(Math.max(0, 1 - gdy / el.offsetHeight))
  })
  const los = (abbruch) => {
    if (gy === null) return
    gy = null
    const [t1, d1] = gspur[0] || [Date.now(), gdy], schnell = gdy > 30 && (gdy - d1) / Math.max(1, Date.now() - t1) > 0.4
    zurueck()
    if (!abbruch && (gdy > Math.min(100, el.offsetHeight / 5) || schnell)) blattZu()
  }
  g.addEventListener('pointerup', () => los(false))
  g.addEventListener('pointercancel', () => los(true))
}
function zeigeBlatt(formularFuellen) {
  const z = ziel(), p = projekt(D, z.projektId)
  if (modus !== 'neuP' && !p) modus = 'neuP'
  for (const b of $$('#lvl button')) {
    b.disabled = b.dataset.m !== 'neuP' && !p
    b.setAttribute('aria-pressed', b.dataset.m === modus)
  }
  const proj = modus !== 'neuU'
  $('pform').hidden = !proj; $('addrow').hidden = proj
  $('parent').textContent = modus === 'neuP' ? T('Kunde, Leistungszeitraum und Kontingent sind optional.') : modus === 'bearbP' ? T('„{n}“ bearbeiten', { n: p.name }) : T('Neues Unterprojekt für „{n}“', { n: p.name })
  $('pok').textContent = modus === 'bearbP' ? T('Speichern') : T('Anlegen')
  $('pweg').hidden = modus !== 'bearbP'
  $('kundenliste').innerHTML = ''
  for (const k of [...D.kunden].sort((a, b) => a.name.localeCompare(b.name, 'de'))) { const o = document.createElement('option'); o.value = k.name; $('kundenliste').appendChild(o) }
  if (proj && formularFuellen) {
    const q = modus === 'bearbP' ? p : null
    $('pname').value = q?.name ?? ''
    $('pkunde').value = q ? kunde(D, q.kundeId)?.name ?? '' : ''
    $('pvon').value = q?.von ?? ''
    $('pbis').value = q?.bis ?? ''
    for (const [f, i] of Object.entries(KONTFELDER)) $(i).value = q?.[f] ? zahl(q[f]) : ''
  }
  // Unterprojekt: das gewählte umbenennen oder entfernen
  const r = $('verwalten'); r.innerHTML = ''
  const u = unterprojekt(D, z.unterprojektId)
  if (modus !== 'neuU' || !u) return
  const t = document.createElement('span'); t.textContent = T('„{n}“:', { n: u.name }); r.appendChild(t)
  const um = document.createElement('button'); um.className = 'link'; um.textContent = T('umbenennen'); r.appendChild(um)
  const weg = document.createElement('button'); weg.className = 'link warn'; weg.textContent = T('entfernen'); r.appendChild(weg)
  um.onclick = () => {
    const neu = (prompt(T('Unterprojekt umbenennen'), u.name) ?? '').trim()
    if (!neu || neu === u.name) return
    if (unterprojekteVon(D, u.projektId).some((x) => x !== u && x.name.toLowerCase() === neu.toLowerCase())) return meldung(T('„{n}“ gibt es hier schon', { n: neu }))
    u.name = neu; sichern(); zeigeBlatt(); alles(); meldung(T('Umbenannt in „{n}“', { n: neu }))
  }
  weg.onclick = () => entfernen('unterprojektId', u.id, u.name)
  // Kontingente des gewählten Unterprojekts, gelten sofort
  const g = document.createElement('div'); g.className = 'fl4'
  for (const [f, name] of [['kontingent', 'Gesamt'], ['kontingentTag', 'pro Tag'], ['kontingentWoche', 'pro Woche'], ['kontingentMonat', 'pro Monat']]) {
    const l = document.createElement('label'); l.className = 'fl in'
    l.innerHTML = '<span></span><input inputmode="decimal" autocomplete="off" enterkeyhint="done" placeholder="–">'
    l.querySelector('span').textContent = T(name)
    const x = l.querySelector('input'); x.value = u[f] ? zahl(u[f]) : ''
    x.onchange = () => {
      const h = kontingentLesen(x)
      if (Number.isNaN(h)) { x.value = u[f] ? zahl(u[f]) : ''; return meldung(T('Kontingent bitte als Zahl in Stunden, z. B. 40 oder 37,5')) }
      unterprojekt(D, u.id)[f] = h; sichern(); alles()
    }
    g.appendChild(l)
  }
  const gt = document.createElement('span'); gt.className = 'gt'; gt.textContent = T('Stundenkontingent (Stunden, optional)'); r.append(gt, g)
}
const benutztVon = (pruef) => [...D.eintraege, ...(D.laufend ? [D.laufend] : [])].some(pruef)
function kundenAufraeumen() { D.kunden = D.kunden.filter((k) => D.projekte.some((p) => p.kundeId === k.id)) }
function entfernen(k, id, n) {
  // Was an Einträgen hängt, bleibt erhalten: dann nur umbenennen
  const unter = k === 'unterprojektId' ? [id] : unterprojekteVon(D, id).map((u) => u.id)
  if (benutztVon((e) => (k === 'projektId' && e.projektId === id) || unter.includes(e.unterprojektId))) return meldung(T('„{n}“ hat erfasste Zeiten – nur ändern möglich', { n }))
  const notiz = [id, ...unter].some((x) => D.notizen[x])
  if (!confirm(T(k === 'projektId' && unter.length ? '„{n}“ samt Unterprojekten entfernen?' : '„{n}“ entfernen?', { n }) + (notiz ? ' ' + T('Die Notizen dazu werden mit gelöscht.') : ''))) return
  for (const x of [id, ...unter]) delete D.notizen[x]
  if (k === 'projektId') D.projekte = D.projekte.filter((x) => x.id !== id)
  D.unterprojekte = D.unterprojekte.filter((x) => !unter.includes(x.id))
  kundenAufraeumen()
  const z = ziel()
  if (z[k] === id) { z[k] = null; z.unterprojektId = null }
  if (k === 'projektId') blattZu(); else zeigeBlatt()
  sichern(); alles(); meldung(T('„{n}“ entfernt', { n }))
}
// Umschalten zwischen Neues Projekt / Unterprojekt / Bearbeiten öffnet bewusst keine Tastatur;
// die kommt erst, wenn man in ein Feld tippt.
for (const b of $$('#lvl button')) b.onclick = () => {
  if ($('sheet').contains(document.activeElement)) document.activeElement.blur()
  modus = b.dataset.m; zeigeBlatt(true)
}
$('newbtn').onclick = () => blattOeffnen('neuP')
$('pweg').onclick = () => { const p = projekt(D, ziel().projektId); if (p) entfernen('projektId', p.id, p.name) }
$('pform').onsubmit = (e) => {
  e.preventDefault()
  const name = $('pname').value.trim(), kname = $('pkunde').value.trim(), von = $('pvon').value || null, bis = $('pbis').value || null
  const kont = Object.fromEntries(Object.entries(KONTFELDER).map(([f, i]) => [f, kontingentLesen($(i))])), falsch = Object.keys(kont).find((f) => Number.isNaN(kont[f]))
  if (!name) { $('pname').focus(); return meldung(T('Bitte einen Projektnamen eingeben')) }
  if (falsch) { $(KONTFELDER[falsch]).focus(); return meldung(T('Kontingent bitte als Zahl in Stunden, z. B. 40 oder 37,5')) }
  if (von && bis && tagBeginn(von) > tagBeginn(bis)) return meldung(T('Leistungszeitraum: Beginn liegt nach dem Ende'))
  const alt = modus === 'bearbP' ? projekt(D, ziel().projektId) : null
  if (D.projekte.some((x) => x !== alt && x.name.toLowerCase() === name.toLowerCase())) return meldung(T('Projekt „{n}“ gibt es schon', { n: name }))
  let kundeId = null
  if (kname) {
    let k = D.kunden.find((x) => x.name.toLowerCase() === kname.toLowerCase())
    if (!k) { k = { id: neueId(), name: kname }; D.kunden.push(k) }
    kundeId = k.id
  }
  const werte = { name, kundeId, von, bis, ...kont }
  if (alt) { Object.assign(alt, werte); kundenAufraeumen(); blattZu(); sichern(); alles(); meldung(T('„{n}“ gespeichert', { n: name })); return }
  const id = neueId()
  D.projekte.push({ id, ...werte }); kundenAufraeumen()
  blattZu(); waehle('projektId', id); meldung(T('Projekt „{n}“ angelegt', { n: name }))
}
$('addrow').onsubmit = (e) => {
  e.preventDefault()
  const name = $('addin').value.trim(), z = ziel(); if (!name || !z.projektId) return
  if (unterprojekteVon(D, z.projektId).some((x) => x.name.toLowerCase() === name.toLowerCase())) return meldung(T('„{n}“ gibt es hier schon', { n: name }))
  const id = neueId()
  D.unterprojekte.push({ id, projektId: z.projektId, name })
  blattZu(); waehle('unterprojektId', id); meldung(T('Unterprojekt „{n}“ angelegt', { n: name }))
}
$('veil').onclick = blattZu
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') blattZu() })

/* ---------- Zurück-Taste (Android) ---------- */
// Jede offene Ebene (Eintrag bearbeiten, Blatt/Hilfe) hat einen Schritt im Verlauf. „Zurück“ schließt so die
// oberste Ebene statt der App; wird anders geschlossen, geht der Verlauf entsprechend zurück.
history.scrollRestoration = 'manual' // sonst springt die Seite beim Schließen
let tiefe = history.state?.tiefe || 0, unterwegs = false // unterwegs: history.go() läuft noch
const blattOffen = () => document.body.matches('.sheet,.hilfe,.abgl')
const ebenen = () => (bearbeite ? 1 : 0) + (blattOffen() ? 1 : 0)
function ebenenAbgleichen() {
  if (unterwegs) return
  const soll = ebenen()
  while (tiefe < soll) history.pushState({ tiefe: ++tiefe }, '')
  if (tiefe > soll) { unterwegs = true; history.go(soll - tiefe) }
}
addEventListener('popstate', (e) => {
  tiefe = e.state?.tiefe || 0
  if (!unterwegs) { // Zurück-Taste
    if (ebenen() > tiefe && blattOffen()) blattZu()
    if (ebenen() > tiefe && bearbeite) $('editdone').click()
  }
  unterwegs = false; ebenenAbgleichen()
})

/* ---------- Heute ---------- */
function zeigeHeute() {
  const ul = $('log'); ul.innerHTML = ''
  const heute = tagSchluessel(Date.now())
  const zeilen = D.eintraege.filter((e) => tagSchluessel(e.start) === heute || !e.projektId || e.id === bearbeite) // offene und gerade bearbeitete früherer Tage bleiben sichtbar
    .map((e) => ({ ...e, frueher: tagSchluessel(e.start) !== heute }))
  if (D.laufend) zeilen.push({ ...D.laufend, ende: null, lauf: true })
  zeilen.sort((a, b) => b.start - a.start)
  if (!zeilen.length) { ul.innerHTML = `<li class="leer">${T('Noch nichts erfasst. Zum Starten auf das Zifferblatt tippen.')}</li>`; return }
  for (const e of zeilen) {
    const li = document.createElement('li'), b = document.createElement('button')
    b.innerHTML = '<span class="tm"></span><span class="w"></span><span class="d"></span>'
    b.querySelector('.tm').textContent = uhr(e.start) + '–' + (e.ende ? uhr(e.ende) : T('jetzt'))
    const w = b.querySelector('.w')
    w.textContent = (e.frueher ? new Date(e.start).toLocaleDateString(gebiet(), { weekday: 'short' }) + ' · ' : '') + bezeichnung(D, e)
    w.classList.toggle('open', !e.projektId)
    b.querySelector('.d').textContent = dauer(netto(e))
    if (e.pause || e.pauseSeit) w.textContent += T(' · Pause {d}', { d: dauer(pausenMs(e)) })
    const id = e.lauf ? 'laufend' : e.id
    b.setAttribute('aria-current', bearbeite === id)
    b.onclick = () => {
      bearbeite = bearbeite === id ? null : id; alles()
      if (bearbeite) $('picks').scrollIntoView({ behavior: ruhig ? 'auto' : 'smooth', block: 'start' })
    }
    li.appendChild(b); ul.appendChild(li)
  }
}

/* ---------- Orte ---------- */
const abstand = (a, b) => {
  const R = 6371e3, r = Math.PI / 180, dl = (b.lat - a.lat) * r, dn = (b.lon - a.lon) * r
  const x = Math.sin(dl / 2) ** 2 + Math.cos(a.lat * r) * Math.cos(b.lat * r) * Math.sin(dn / 2) ** 2
  return 2 * R * Math.asin(Math.sqrt(x))
}
const drin = new Set(), draussen = {}
function position() {
  return new Promise((ok) => {
    if (!navigator.geolocation) return ok({ fehler: T('Dieses Gerät meldet keinen Standort.') })
    navigator.geolocation.getCurrentPosition(
      (p) => ok({ lat: p.coords.latitude, lon: p.coords.longitude, genau: p.coords.accuracy }),
      (e) => ok({ fehler: e.code === 1 ? T('Standort nicht freigegeben (Einstellungen → Datenschutz → Ortungsdienste → Safari).') : T('Standort gerade nicht ermittelbar.') }),
      { enableHighAccuracy: true, timeout: 12000, maximumAge: 20000 })
  })
}
$('pin').onclick = async () => {
  $('pin').classList.add('busy'); $('geohint').textContent = T('Standort wird ermittelt …')
  const p = await position()
  $('pin').classList.toggle('busy', false)
  if (p.fehler) { meldung(p.fehler); zeigeOrte(); return }
  const vorschlag = D.orte.length ? T('Ort {n}', { n: D.orte.length + 1 }) : T('Büro')
  const name = (prompt(T('Name für diesen Ort (Genauigkeit ±{m} m)', { m: Math.round(p.genau) }), vorschlag) ?? '').trim()
  if (name) {
    const o = { id: neueId(), name, lat: p.lat, lon: p.lon, radius: Math.max(100, Math.min(300, Math.round(p.genau * 2))) }
    D.orte.push(o); drin.add(o.id); sichern(); meldung(T('„{n}“ gemerkt', { n: name })); beobachten()
  }
  zeigeOrte()
}
function zeigeOrte() {
  const ul = $('places'); ul.innerHTML = ''
  for (const o of D.orte) {
    const li = document.createElement('li'); li.className = 'in' + (drin.has(o.id) ? ' here' : '')
    li.innerHTML = `<div class="t"><b></b><span class="mut"></span></div><button class="mini sc upS" aria-label="${T('Kurzbefehl einrichten')}">${SYMBOL.kurzbefehl}</button><button class="mini upS" aria-label="${T('Ort löschen')}">${SYMBOL.weg}</button>`
    li.querySelector('b').textContent = o.name
    li.querySelector('.mut').textContent = T('Umkreis {m} m', { m: o.radius }) + (drin.has(o.id) ? T(' · du bist hier') : '')
    const [sc, weg] = li.querySelectorAll('button')
    sc.onclick = () => hilfeOeffnen(o)
    weg.onclick = () => { if (confirm(T('„{n}“ löschen?', { n: o.name }))) { D.orte = D.orte.filter((x) => x !== o); drin.delete(o.id); sichern(); zeigeOrte() } }
    ul.appendChild(li)
  }
  $('geohint').textContent = D.orte.length ? T('Weiteren Ort: dort antippen') : T('Am Ort antippen, um ihn zu merken')
  $('auto').setAttribute('aria-checked', D.auto)
}
function ankunft(o, quelle) {
  drin.add(o?.id)
  if (D.auto && D.laufend?.pauseSeit) { fortsetzen(); sichern(); alles() } // zurück aus der Pause
  else if (D.auto && !D.laufend) { start(o?.name || T('Ort')); sichern(); meldung(T(o ? 'Angekommen in {n} – Zeit läuft' : 'Angekommen – Zeit läuft', { n: o?.name })); alles() }
  else if (quelle === 'link' && !D.auto) meldung(T('Automatik ist aus – nicht gestartet'))
  else zeigeOrte()
}
function verlassen(o, quelle) {
  drin.delete(o?.id)
  if (D.auto && D.laufend && !D.laufend.pauseSeit) {
    const offen = !D.laufend.projektId, ok = stopp(); sichern()
    meldung(ok ? T(o ? '{n} verlassen – gestoppt' : 'Verlassen – gestoppt', { n: o?.name }) + (offen ? T(', bitte zuordnen') : '') : T('Unter einer Minute – verworfen')); alles()
  } else if (quelle === 'link' && !D.auto) meldung(T('Automatik ist aus – nicht gestoppt'))
  else zeigeOrte()
}
let beobachter = null
function beobachten() {
  if (beobachter !== null || !D.orte.length || !navigator.geolocation) return
  beobachter = navigator.geolocation.watchPosition((p) => {
    const hier = { lat: p.coords.latitude, lon: p.coords.longitude }
    for (const o of D.orte) {
      const a = abstand(hier, o)
      if (a <= o.radius) { draussen[o.id] = 0; if (!drin.has(o.id)) ankunft(o) }
      else if (a > o.radius * 1.5 && drin.has(o.id) && ++draussen[o.id] >= VERLASSEN_MESSUNGEN) verlassen(o)
    }
  }, () => {}, { enableHighAccuracy: true, maximumAge: 60000 })
}
$('auto').onclick = () => { D.auto = !D.auto; sichern(); zeigeOrte() }

// Kurzbefehl-Links: …/?aktion=start&ort=Büro bzw. ?aktion=stopp&ort=Büro
const basis = () => location.origin + location.pathname
function hilfeOeffnen(o) {
  const q = 'ort=' + encodeURIComponent(o.name)
  $('hort1').textContent = o.name
  $('ustart').textContent = `${basis()}?aktion=start&${q}`
  $('ustopp').textContent = `${basis()}?aktion=stopp&${q}`
  document.body.classList.add('hilfe'); ebenenAbgleichen()
}
for (const b of $$('[data-copy]')) b.onclick = async () => {
  try { await navigator.clipboard.writeText($(b.dataset.copy).textContent); meldung(T('Link kopiert')) }
  catch { meldung(T('Kopieren nicht möglich – Link lange antippen')) }
}
$('hilfezu').onclick = blattZu
function linkAktion() {
  const p = new URLSearchParams(location.search), aktion = p.get('aktion')
  if (!aktion) return
  const name = p.get('ort'), o = D.orte.find((x) => x.name === name) || (name ? { id: 'link:' + name, name } : null)
  history.replaceState(null, '', basis())
  if (aktion === 'start') ankunft(o, 'link')
  else if (aktion === 'stopp') verlassen(o, 'link')
}

/* ---------- Auswertung ---------- */
function zeigeAuswertung() {
  const seg = $('range')
  if (!seg.children.length) for (const [id, z] of Object.entries(ausgabe.zeitraeume())) {
    const b = document.createElement('button'); b.textContent = z.name; b.dataset.id = id
    b.onclick = () => { D.zeitraum = id; sichern(); zeigeAuswertung() }
    seg.appendChild(b)
  }
  let lzKnopf = seg.querySelector('[data-id=lz]')
  if (!lzKnopf) {
    lzKnopf = document.createElement('button'); lzKnopf.dataset.id = 'lz'; lzKnopf.className = 'lz'
    lzKnopf.onclick = () => { D.zeitraum = 'lz'; sichern(); zeigeAuswertung() }
    seg.appendChild(lzKnopf)
  }
  const lz = ausgabe.leistungszeitraum(D)
  lzKnopf.disabled = !lz
  lzKnopf.textContent = lz ? lz.name : T('Leistungszeitraum (erst Projekt wählen)')
  const aktiv = D.zeitraum === 'lz' && !lz ? 'w0' : D.zeitraum
  for (const b of seg.children) b.setAttribute('aria-pressed', b.dataset.id === aktiv)
  const r = ausgabe.bericht(D), x = $('xsum')
  x.textContent = `${datum(r.z.von)} – ${datum(r.letzterTag)} · ${T(r.eintraege.length === 1 ? '1 Eintrag' : '{n} Einträge', { n: r.eintraege.length })} · ${dauer(r.summe)} h`
  if (r.offen) { const o = document.createElement('span'); o.style.cssText = 'color:var(--acc);font-weight:600'; o.textContent = T(' · {d} h offen', { d: dauer(r.offen) }); x.appendChild(o) }
  const k = $('xkonto')
  k.hidden = !r.konto
  if (r.konto) k.innerHTML = T('Überstunden im Zeitraum <b>{a} h</b> · Konto gesamt <b>{b} h</b>', { a: vorzeichen(r.konto.saldo), b: vorzeichen(r.konto.stand) })
}
async function exportieren(art) {
  if (!ausgabe.bericht(D).eintraege.length) return meldung(T('Keine Einträge in diesem Zeitraum'))
  try {
    const datei = art === 'pdf' ? await ausgabe.pdf(D) : art === 'md' ? ausgabe.markdown(D) : ausgabe.csv(D)
    const ergebnis = await ausgabe.weitergeben(datei)
    if (ergebnis === 'geladen') meldung(T('{n} gespeichert', { n: datei.name }))
  } catch (e) { meldung(T('Export fehlgeschlagen: {f}', { f: e.message })) }
}
$('xpdf').onclick = () => exportieren('pdf')
$('xmd').onclick = () => exportieren('md')
$('xcsv').onclick = () => exportieren('csv')

/* ---------- Sicherung ---------- */
$('sichern').onclick = async () => {
  D.gesichert = Date.now(); sichern()
  await ausgabe.weitergeben({ name: `${T('Zeitgeld-Sicherung')}_${tagSchluessel(Date.now())}.json`, typ: 'application/json', inhalt: JSON.stringify(D, null, 1) })
  zeigeFuss()
}
$('laden').onclick = () => $('ladeDatei').click()
$('ladeDatei').onchange = async () => {
  const f = $('ladeDatei').files[0]; $('ladeDatei').value = ''
  if (!f) return
  try {
    const neu = JSON.parse(await f.text())
    if (!daten.gueltig(neu)) throw new Error(T('keine Sicherung dieser App'))
    const frage = gekoppelt() ? 'Sicherung mit {n} Einträgen laden? Solange der Abgleich mit dem Mac läuft, wird sie mit den jetzigen Daten zusammengeführt.' : 'Sicherung mit {n} Einträgen laden? Die jetzigen Daten auf diesem Gerät werden ersetzt.'
    if (!confirm(T(frage, { n: neu.eintraege.length }))) return
    const alt = D; D = daten.migrieren({ ...daten.leer(), ...neu })
    if (gekoppelt()) uebernehmen(zusammen(null, nutzlast(D), nutzlast(alt)), alt)
    bearbeite = null; drin.clear(); sichern(); alles(); meldung(T('Sicherung geladen'))
  } catch (e) { meldung(T('Laden fehlgeschlagen: {f}', { f: e.message })) }
}

/* ---------- Abgleich mit dem Mac ---------- */
// Läuft von selbst: kurz nach jeder Änderung, beim Öffnen und solange die App sichtbar ist alle 15 Sekunden (siehe abgleich.js).
const ABGLEICH = 'zeiterfassung.abgleich'
let abglUhr, abglLaeuft = false, abglNochmal = false, abglFehler = false
const abglStand = () => { try { return JSON.parse(localStorage.getItem(ABGLEICH)) } catch { return null } }
const gekoppelt = () => !!abglStand()
const abglMerken = (s) => { if (s) localStorage.setItem(ABGLEICH, JSON.stringify(s)); else localStorage.removeItem(ABGLEICH) }
/** Übernimmt Zusammengeführtes; Zeitraum und Datum der Sicherung gehören zu diesem Gerät */
function uebernehmen(neu, hier = D) {
  D = daten.migrieren({ ...daten.leer(), ...structuredClone(neu), zeitraum: hier.zeitraum, ...(hier.gesichert ? { gesichert: hier.gesichert } : {}) })
}
const abglSchreiben = (neu, stand) => {
  if (neu) { uebernehmen(neu); if (!daten.speichern(D)) throw new Error('speicher') }
  abglMerken(stand); if (neu) alles()
}
function baldAbgleichen() { clearTimeout(abglUhr); abglUhr = setTimeout(abgleich, 400) }
async function abgleich({ sofort = false } = {}) {
  if (!gekoppelt()) return
  if (!sofort && (document.hidden || bearbeite || blattOffen() || document.activeElement?.matches('input'))) return // nicht mitten in einer Eingabe
  if (abglLaeuft) { abglNochmal = true; return }
  abglLaeuft = true
  try {
    const lauf = async () => { const s = abglStand(); if (s) await abgleichen(s, () => D, (neu, stand) => { if (gekoppelt()) abglSchreiben(neu, stand) }) }
    await (navigator.locks ? navigator.locks.request(ABGLEICH, lauf) : lauf()) // nur ein Tab zur Zeit
    abglFehler = false
  } catch (e) {
    abglFehler = true
    if (e.art === 'beendet') { abglMerken(null); meldung(T('Der Abgleich wurde am Mac beendet'), 5000) }
  } finally {
    abglLaeuft = false; zeigeAbgleich()
    if (abglNochmal) { abglNochmal = false; baldAbgleichen() }
  }
}
function zeigeAbgleich() {
  const s = abglStand(), am = s?.zuletzt && tagSchluessel(s.zuletzt) !== tagSchluessel(Date.now()) ? datum(s.zuletzt) + ', ' : ''
  const t = s && am + uhr(s.zuletzt), wann = s ? T(abglFehler ? 'zuletzt {t}, gerade keine Verbindung' : 'zuletzt {t}', { t }) : ''
  $('datenort').textContent = s ? T(abglFehler ? 'Abgleich gerade ohne Verbindung (zuletzt {t})' : 'Mit dem Mac abgeglichen ({t})', { t }) : T('Daten bleiben nur auf diesem Gerät.')
  $('abgleich').textContent = T(s ? 'Abgleich mit dem Mac' : 'Mit dem Mac abgleichen')
  $('aneu').hidden = !!s; $('agekoppelt').hidden = !s
  $('astand').textContent = s ? T('Gekoppelt') + ' · ' + wann : ''
}
async function koppeln(text) {
  const geheim = codeLesen(text)
  if (!geheim) return meldung(T('Das ist kein Code aus der Mac-App'))
  if (abglLaeuft) return
  abglLaeuft = true; meldung(T('Verbinde …'), 20000)
  try {
    await abgleichen({ geheim }, () => D, abglSchreiben, true)
    abglFehler = false; $('acode').value = ''; blattZu(); meldung(T('Gekoppelt – ab jetzt gleichen sich beide Geräte ab'), 5000)
  } catch (e) {
    meldung(T(e.art === 'beendet' ? 'Dieser Code gilt nicht mehr – am Mac neu koppeln' : 'Keine Verbindung – bitte noch einmal versuchen'), 5000)
  } finally { abglLaeuft = false; zeigeAbgleich() }
}
async function scannen() {
  let strom
  try { strom = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false }) }
  catch { return meldung(T('Kamera nicht verfügbar – bitte den Code einfügen'), 5000) }
  const v = $('avideo'), c = document.createElement('canvas'), x = c.getContext('2d', { willReadFrequently: true })
  $('akamera').hidden = false; $('ascan').hidden = true
  let fund = null
  try {
    v.srcObject = strom; await v.play(); await ausgabe.skript('vendor/jsQR.min.js')
    while (!fund && document.body.matches('.abgl') && !document.hidden) {
      const m = Math.min(1, 640 / Math.max(v.videoWidth, v.videoHeight, 1))
      c.width = v.videoWidth * m; c.height = v.videoHeight * m
      if (c.width && c.height) {
        x.drawImage(v, 0, 0, c.width, c.height)
        const qr = window.jsQR(x.getImageData(0, 0, c.width, c.height).data, c.width, c.height)
        if (qr && codeLesen(qr.data)) fund = qr.data
      }
      await new Promise((f) => setTimeout(f, 150))
    }
  } catch { meldung(T('Kamera nicht verfügbar – bitte den Code einfügen'), 5000) }
  strom.getTracks().forEach((t) => t.stop()); v.srcObject = null
  $('akamera').hidden = true; $('ascan').hidden = false
  if (fund) koppeln(fund)
}
$('abgleich').onclick = () => { zeigeAbgleich(); document.body.classList.add('abgl'); ebenenAbgleichen(); abgleich({ sofort: true }) }
$('abglzu').onclick = blattZu
$('ascan').onclick = scannen
$('aform').onsubmit = (e) => { e.preventDefault(); $('acode').blur(); koppeln($('acode').value) }
$('aende').onclick = () => {
  if (!confirm(T('Abgleich auf diesem iPhone beenden? Alle Daten bleiben auf beiden Geräten erhalten.'))) return
  abglMerken(null); zeigeAbgleich(); blattZu(); meldung(T('Abgleich beendet'))
}
addEventListener('online', () => abgleich())
document.addEventListener('visibilitychange', () => abgleich({ sofort: document.hidden })) // beim Verlassen noch schnell übertragen
setInterval(() => abgleich(), 15e3)
function zeigeFuss() {
  zeigeAbgleich()
  const t = D.gesichert, tage = t ? Math.floor((Date.now() - t) / 864e5) : null
  const s = $('sichern')
  s.textContent = T(!t ? 'Sicherung speichern' : tage === 0 ? 'Sicherung speichern (zuletzt heute)' : tage === 1 ? 'Sicherung speichern (zuletzt gestern)' : 'Sicherung speichern (zuletzt vor {n} Tagen)', { n: tage })
  s.classList.toggle('warn', D.eintraege.length > 0 && (tage === null || tage > 14))
}

/* ---------- Hell / Dunkel ---------- */
let themaTitel
{
  const SCHL = 'zeit.theme', root = document.documentElement, sysDunkel = matchMedia('(prefers-color-scheme: dark)')
  let modus = null
  try { modus = localStorage.getItem(SCHL) } catch {}
  const anwenden = () => {
    if (modus) root.dataset.theme = modus; else delete root.dataset.theme
    const dunkel = modus ? modus === 'dark' : sysDunkel.matches
    for (const m of $$('meta[name=theme-color]')) m.content = dunkel ? '#22252D' : '#DFE5E0'
    $('theme').setAttribute('aria-pressed', dunkel)
    $('theme').title = dunkel ? T('Zu hell wechseln') : T('Zu dunkel wechseln')
  }
  themaTitel = anwenden
  sysDunkel.addEventListener('change', anwenden)
  $('theme').onclick = () => {
    const dunkel = modus ? modus === 'dark' : sysDunkel.matches
    modus = dunkel ? 'light' : 'dark'
    try { localStorage.setItem(SCHL, modus) } catch {}
    anwenden()
  }
}

/* ---------- Sprache ---------- */
function zeigeSprache() {
  festeTexte()
  const en = sprache() === 'en', b = $('sprache')
  b.textContent = en ? 'DE' : 'EN'; b.lang = en ? 'de' : 'en' // der Knopf nennt die Sprache, zu der er wechselt
  b.setAttribute('aria-label', en ? 'Auf Deutsch umschalten' : 'Switch to English')
}
$('sprache').onclick = () => {
  spracheSetzen(sprache() === 'en' ? 'de' : 'en'); zeigeSprache()
  $('range').innerHTML = $('solltage').innerHTML = ''; delete $('pausebtn').dataset.z // einmalig aufgebaute Teile neu
  themaTitel(); alles()
}

/* ---------- Meldung ---------- */
let mt
function meldung(text, ms = 3000) {
  const t = $('toast'); t.textContent = text; t.classList.add('on')
  clearTimeout(mt); mt = setTimeout(() => t.classList.toggle('on', false), ms)
}

/* ---------- Flüssigkeit in den Balken (Füllstand siehe zeigeBalken) ---------- */
function fluessig(jetzt) {
  const t = jetzt / 1000, laeuft = !!D.laufend && !ruhig
  for (const el of $$('.pick')) {
    const k = el.dataset.k, w = el.querySelector('.well'), pfad = w.querySelector('path'), bw = w.clientWidth, bh = w.clientHeight, x = fuellung[k] * bw
    if (x < 2) { pfad.setAttribute('d', ''); continue }
    const A = laeuft ? 8 : 3, ph = t * (laeuft ? 3 : 1) + (k === 'unterprojektId' ? 2 : 0)
    let d = `M0 0 L${x.toFixed(1)} 0`
    for (let y = 0; y <= bh; y += 4) { const q = Math.sin((Math.PI * y) / bh); d += ` L${(x + Math.sin((y / bh) * Math.PI * 2.4 + ph) * A * q).toFixed(1)} ${y}` }
    pfad.setAttribute('d', d + ` L0 ${bh}Z`)
  }
}

/* ---------- Start ---------- */
$('dial').onclick = umschalten
function alles() {
  if (bearbeite && !bearbeitet()) bearbeite = null
  zeigeKopf(); zeigeUhr(); zeigeBalken(); zeigeHeute(); zeigeOrte(); zeigeSoll(); zeigeAuswertung(); zeigeFuss()
  ebenenAbgleichen()
}
// Daten können sich in einem anderen Tab geändert haben (z. B. durch einen Kurzbefehl-Link)
addEventListener('storage', (e) => { if (e.key === 'zeiterfassung.v1') { D = daten.laden(); alles() } })
document.addEventListener('visibilitychange', () => { if (!document.hidden) { D = daten.laden(); alles() } })
let zuletzt = 0, tag = tagSchluessel(Date.now())
function schleife(jetzt) {
  fluessig(jetzt)
  if (jetzt - zuletzt > 500) {
    zuletzt = jetzt
    if (tagSchluessel(Date.now()) !== tag) { tag = tagSchluessel(Date.now()); alles() } // Mitternacht
    zeigeUhr()
    if (D.laufend) { zeigeKopf(); zeigeBalken(); if (!$('log').contains(document.activeElement)) zeigeHeute() }
  }
  requestAnimationFrame(schleife)
}
daten.dauerhaftAnfragen()
zeigeSprache(); themaTitel()
linkAktion()
alles(); beobachten(); requestAnimationFrame(schleife)
abgleich()
if ('serviceWorker' in navigator && isSecureContext) navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' }).catch(() => {})

/* ---------- Aktualisierung ---------- */
// Beim Öffnen und Zurückkehren: Gibt es online eine andere Version als die geladene Seite, einmal neu laden.
// iOS holt eine App vom Homescreen oft nur aus dem Hintergrund zurück, ohne die Seite neu zu laden.
async function aktualisieren() {
  if (document.hidden) return
  try {
    const neu = (await (await fetch('sw.js', { cache: 'no-store' })).text()).match(/zeit-v(\d+)/)?.[1]
    if (!neu || $('version').textContent.endsWith(' ' + neu) || sessionStorage.getItem('zeit.neu') === neu) return
    await (await navigator.serviceWorker?.getRegistration())?.update()
    const f = document.activeElement
    if (bearbeite || blattOffen() || f?.matches('input')) return // nicht mitten in einer Eingabe
    sessionStorage.setItem('zeit.neu', neu) // je Version nur ein Versuch, keine Endlosschleife
    location.reload()
  } catch {} // offline
}
aktualisieren()
document.addEventListener('visibilitychange', aktualisieren)
