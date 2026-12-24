// Verhalten der Seite. Ohne Skript bleibt alles lesbar: gezeichnetes Zifferblatt, Schritte untereinander.
const $ = (s, w = document) => w.querySelector(s), $$ = (s, w = document) => [...w.querySelectorAll(s)]
const euro = (n, k = 2) => n.toLocaleString('de-DE', { minimumFractionDigits: k, maximumFractionDigits: k }) + '\u00a0€'
const klemm = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), misch = (a, b, t) => a + (b - a) * t
const sanft = (t) => { t = klemm(t); return t * t * (3 - 2 * t) }

document.documentElement.classList.add('js')

/* Rechner */
{
  const satz = $('#satz'), minuten = $('#minuten')
  const rechne = () => {
    for (const r of [satz, minuten]) r.style.setProperty('--p', (r.value - r.min) / (r.max - r.min))
    $('#satzwert').textContent = euro(+satz.value, 0); $('#minutenwert').textContent = minuten.value + '\u00a0Minuten'
    satz.setAttribute('aria-valuetext', satz.value + ' Euro je Stunde'); minuten.setAttribute('aria-valuetext', minuten.value + ' Minuten am Tag')
    $('#verlust').textContent = euro(satz.value * minuten.value / 60 * 20, 0)
  }
  satz.oninput = minuten.oninput = rechne; rechne()
}

/* Mac: Ansicht wechseln */
{
  const reiter = $$('[role=tab]'), buehne = $('.fenster')
  const waehle = (t, fokus) => {
    for (const r of reiter) { const an = r === t; r.setAttribute('aria-selected', an); r.tabIndex = an ? 0 : -1; $('#' + r.getAttribute('aria-controls')).hidden = !an }
    t.parentElement.style.setProperty('--i', reiter.indexOf(t)); buehne.dataset.ansicht = t.dataset.ansicht; if (fokus) t.focus()
  }
  reiter.forEach((t, i) => {
    t.onclick = () => waehle(t)
    t.onkeydown = (e) => { const n = { ArrowRight: i + 1, ArrowLeft: i - 1, Home: 0, End: reiter.length - 1 }[e.key]; if (n !== undefined) { e.preventDefault(); waehle(reiter.at(n % reiter.length), true) } }
  })
}

/* Kaufen */
{
  const f = $('#kauf'), haken = $$('input[type=checkbox]', f), knopf = $('#kaufen-knopf'), meldung = $('#kaufmeldung')
  const summe = () => {
    const g = haken.filter((h) => h.checked), s = g.reduce((a, h) => a + +h.value, 0)
    $('#summe').textContent = euro(s); knopf.textContent = g.length ? `Für ${euro(s)} kaufen` : 'Gerät wählen'; knopf.disabled = !g.length; meldung.textContent = ''
  }
  // Das Gerät, mit dem jemand die Seite liest, ist vorgewählt; sonst iPhone und Mac
  const ua = navigator.userAgent, eigen = /iPhone|iPad/.test(ua) ? 'iphone' : /Android/.test(ua) ? 'android' : /Windows/.test(ua) ? 'windows' : null
  if (eigen) for (const h of haken) h.checked = h.name === eigen
  haken.forEach((h) => { h.onchange = summe }); summe()
  f.onsubmit = (e) => { e.preventDefault(); meldung.textContent = 'Es wurde nichts bestellt: Diese Seite ist eine Vorführung, die Stores sind noch nicht angebunden.' }
}

/* Zifferblatt */
const ruhig = matchMedia('(prefers-reduced-motion: reduce)'), dunkel = matchMedia('(prefers-color-scheme: dark)')
// Eine einbettende Seite darf hell/dunkel über data-theme vorgeben, sonst gilt das Gerät
const vorgabe = () => document.documentElement.dataset.theme, istDunkel = () => vorgabe() ? vorgabe() === 'dark' : dunkel.matches
const bilderWaehlen = () => $$('picture source').forEach((q) => { q.media = vorgabe() ? (istDunkel() ? 'all' : 'not all') : '(prefers-color-scheme: dark)' })
bilderWaehlen()
const STUNDE = 3600, RAFFER = STUNDE / 12
const uhrtext = (s) => { s = Math.floor(s); return `${Math.floor(s / 3600)}:${String(Math.floor(s / 60) % 60).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}` }
const zustand = { zeit: 37 * 60 + 36, laeuft: true, tempo: 1, unter: 'seit 14:00' }

async function zifferblatt() {
  const buehne = $('.buehne'), pin = $('.pin'), leinwand = $('#uhr3d'), platz = $('.zifferplatz'), ziel = $('.ziel'), knopf = $('#uhrknopf'), hinweis = $('#hinweis'), schritte = $$('.schritte li')
  const S = zustand
  let uhr = null
  const zeichneFlach = () => {
    const w = (S.zeit % STUNDE) / STUNDE
    $('#flachbogen').setAttribute('stroke-dasharray', `${w} 2`); $('#flachzeiger').setAttribute('transform', `rotate(${w * 360} 100 100)`)
    $('#flachzahl').textContent = uhrtext(S.zeit); $('#flachunter').textContent = S.unter; $('#flachtaste').textContent = S.laeuft ? 'Stopp' : 'Start'; $('.flach').classList.toggle('steht', !S.laeuft)
  }
  let druck = 0, zurueck = null
  knopf.onclick = () => {
    druck = 1
    if (S.laeuft) {
      const m = Math.max(1, Math.round(S.zeit / 60)), t = `${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')}`
      S.laeuft = false; S.unter = t + ' h erfasst'; zurueck = { von: S.zeit % STUNDE, t: 0 }; S.zeit = 0; hinweis.textContent = 'Gestoppt. Ein Klick startet von vorn.'
    } else { S.laeuft = true; S.zeit = 0; S.tempo = RAFFER; S.unter = 'im Zeitraffer'; zurueck = null; hinweis.textContent = 'Im Zeitraffer: eine Stunde in zwölf Sekunden.' }
    knopf.setAttribute('aria-label', S.laeuft ? 'Zeit stoppen' : 'Zeit starten'); zeichneFlach(); anstossen()
  }

  /* Zeit läuft auch ohne 3D weiter */
  let letzte = performance.now(), bild = 0, sichtbar = true, kipp = { x: 0, y: 0, zx: 0, zy: 0 }, auftritt = 0
  const anstossen = () => { if (!bild && sichtbar) { letzte = performance.now(); bild = requestAnimationFrame(takt) } }
  const lage = (el) => { const r = el.getBoundingClientRect(), p = leinwand.getBoundingClientRect(); return { x: r.left - p.left + r.width / 2, y: r.top - p.top + r.height / 2, r: r.width / 2 } }

  function takt(jetzt) {
    bild = 0
    const dt = Math.min(0.1, (jetzt - letzte) / 1000); letzte = jetzt
    if (S.laeuft) S.zeit += dt * S.tempo
    if (!uhr) { zeichneFlach(); if (sichtbar) bild = requestAnimationFrame(takt); return }
    druck = Math.max(0, druck - dt * 5); auftritt = Math.min(1, auftritt + dt / 1.2)
    kipp.x += (kipp.zx - kipp.x) * Math.min(1, dt * 9); kipp.y += (kipp.zy - kipp.y) * Math.min(1, dt * 9)
    const an = ruhig.matches ? 1 : 1 - (1 - auftritt) ** 4
    const a = lage(platz), gepinnt = buehne.classList.contains('gepinnt')
    const z = { ...a, anteil: (S.zeit % STUNDE) / STUNDE, zerlegt: 0, rx: kipp.x + (1 - an) * 0.5, ry: kipp.y - (1 - an) * 1.1, rz: 0, druck, grau: S.laeuft ? 0 : 1, ziffern: uhrtext(S.zeit), unter: S.unter, taste: S.laeuft ? 'Stopp' : 'Start', pause: false }
    if (!S.laeuft) z.grau = 0
    if (zurueck) { zurueck.t = Math.min(1, zurueck.t + dt / 0.7); z.anteil = zurueck.von / STUNDE * (1 - zurueck.t) ** 3; if (zurueck.t === 1) zurueck = null }
    z.anteil *= an
    if (gepinnt) {
      // s: 0 = Aufmacher, 1…3 = Schritte, 4 = Ende
      const h = pin.offsetHeight, s = klemm(-buehne.getBoundingClientRect().top / h, 0, (buehne.offsetHeight - h) / h), ende = (buehne.offsetHeight - h) / h
      hinweis.style.opacity = klemm(1 - s * 5)
      const b = lage(ziel), t = sanft(s / 0.85), auf = sanft((s - 0.3) / 0.75) * (1 - sanft((s - (ende - 0.55)) / 0.5))
      z.x = misch(a.x, b.x, t); z.y = misch(a.y, b.y, t); z.r = misch(a.r, b.r, t)
      z.zerlegt = auf; z.rx = misch(z.rx, -0.98, auf); z.ry = misch(z.ry, 0, auf); z.rz = misch(0, 0.62 - (s - 1) * 0.16, auf)
      const lauf = sanft((s - 1.35) / 0.95)
      if (s > 0.9) { z.anteil = misch(z.anteil, misch(0.12, 0.88, lauf), sanft((s - 0.9) / 0.4)); z.ziffern = uhrtext(z.anteil * STUNDE); z.taste = 'Stopp'; z.unter = 'seit 14:00' }
      const p = sanft((s - 2.45) / 0.3); z.grau = p; if (p > 0.5) { z.pause = true; z.taste = 'Weiter'; z.unter = 'Pause seit 14:52' }
      schritte.forEach((li, i) => { const d = s - (i + 1), o = klemm(1.9 - Math.abs(d) * 4.2); li.style.opacity = i === schritte.length - 1 && d > 0 ? 1 : o; li.style.transform = `translateY(${klemm(i === schritte.length - 1 && d > 0 ? 0 : -d, -0.5, 0.5) * 70}px)` })
    }
    uhr.zeichnen(z)
    if (sichtbar) bild = requestAnimationFrame(takt)
  }

  if (matchMedia('(hover: hover)').matches) {
    knopf.onpointermove = (e) => { if (ruhig.matches) return; const r = knopf.getBoundingClientRect(); kipp.zy = ((e.clientX - r.left) / r.width - 0.5) * 0.75; kipp.zx = ((e.clientY - r.top) / r.height - 0.5) * 0.75 }
    knopf.onpointerleave = () => { kipp.zx = kipp.zy = 0 }
  }
  new IntersectionObserver(([e]) => { sichtbar = e.isIntersecting; anstossen() }).observe(buehne)
  document.addEventListener('visibilitychange', () => { sichtbar = !document.hidden && buehne.getBoundingClientRect().bottom > 0; anstossen() })
  anstossen()

  try {
    const [{ szene }] = await Promise.all([import('./szene.js'), document.fonts.load('600 40px Geist'), document.fonts.load('400 40px Geist')])
    const neu = szene(leinwand)
    const bewegt = () => { buehne.classList.toggle('gepinnt', !ruhig.matches); [...schritte, hinweis].forEach((l) => l.removeAttribute('style')) }
    const messen = () => neu.groesse(leinwand.clientWidth, leinwand.clientHeight)
    neu.farben(istDunkel()); dunkel.addEventListener('change', () => neu.farben(istDunkel()))
    new MutationObserver(() => { bilderWaehlen(); neu.farben(istDunkel()) }).observe(document.documentElement, { attributeFilter: ['data-theme'] })
    bewegt(); ruhig.addEventListener('change', () => { bewegt(); messen() })
    new ResizeObserver(messen).observe(leinwand); messen()
    leinwand.addEventListener('webglcontextlost', () => { uhr = null; buehne.classList.remove('gepinnt', 'raeumlich') })
    uhr = neu; buehne.classList.add('raeumlich')
  } catch (f) { console.info('Zifferblatt ohne 3D:', f.message) }
}
zifferblatt()
