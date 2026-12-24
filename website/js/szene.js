// Das Zifferblatt der App als 3D-Objekt (Maße wie in index.html und mac/Design/Zifferblatt.swift, Radius = 1).
// Vier Schichten: Scheibe, Bogen, Zeiger, Anzeige mit Taste. „zerlegt“ (0…1) zieht sie auseinander.
import * as T from '../vendor/three.js'

const RING = 0.76, TAU = Math.PI * 2, BLICK = 26, ABSTAND = 9
const HELL = { scheibe: '#e3e8e4', tinte: '#1e2722', leise: '#55615a', grund: '#dfe5e0', grau: '#7f8b82', schatten: 'rgba(120,138,126,.85)', licht: 'rgba(255,255,255,1)' }
const DUNKEL = { scheibe: '#1f2431', tinte: '#dde1e8', leise: '#a3aab5', grund: '#22252d', grau: '#8a919c', schatten: 'rgba(0,0,0,.8)', licht: 'rgba(110,122,150,.2)' }
const ORANGE = '#ff6a3d'

class Kreis extends T.Curve {
  getPoint(t, p = new T.Vector3()) { const a = t * TAU; return p.set(Math.sin(a) * RING, Math.cos(a) * RING, 0) }
}
const leinwand = (b, h) => { const c = document.createElement('canvas'); c.width = b; c.height = h; return c }
const textur = (c) => { const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; return t }
const pille = (b, h) => {
  const s = new T.Shape(), r = h / 2, x = b / 2 - r
  s.moveTo(-x, -r); s.lineTo(x, -r); s.absarc(x, 0, r, -Math.PI / 2, Math.PI / 2, false); s.lineTo(-x, r); s.absarc(-x, 0, r, Math.PI / 2, Math.PI * 1.5, false)
  return s
}

export function szene(canvas) {
  const renderer = new T.WebGLRenderer({ canvas, alpha: true, antialias: true, powerPreference: 'high-performance' })
  renderer.toneMapping = T.NoToneMapping; renderer.autoClear = false
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.VSMShadowMap
  const welt = new T.Scene(), kamera = new T.PerspectiveCamera(BLICK, 1, 0.1, 40)
  kamera.position.z = ABSTAND
  welt.add(new T.HemisphereLight(0xffffff, 0xe2e6e3, 1.9))
  const sonne = new T.DirectionalLight(0xffffff, 1.75)
  sonne.castShadow = true; sonne.shadow.mapSize.set(1024, 1024); sonne.shadow.radius = 7; sonne.shadow.blurSamples = 14; sonne.shadow.bias = -0.0006
  welt.add(sonne, sonne.target)

  // Kleine Lichtumgebung nur für die glänzenden Teile
  const studio = new T.Scene()
  for (const [x, y, z, b, h, k] of [[-3, 4, 3, 4, 2, 5], [4, 1, 3, 1, 4, 2.5], [0, -4, 2, 6, 1, 0.8]]) {
    const m = new T.Mesh(new T.PlaneGeometry(b, h), new T.MeshBasicMaterial({ color: new T.Color(k, k, k), side: 2 })); m.position.set(x, y, z); m.lookAt(0, 0, 0); studio.add(m)
  }
  studio.add(new T.Mesh(new T.BoxGeometry(20, 20, 20), new T.MeshBasicMaterial({ color: 0x9a9f9b, side: 1 })))
  const pm = new T.PMREMGenerator(renderer), umgebung = pm.fromScene(studio, 0.04).texture; pm.dispose()

  const mScheibe = new T.MeshPhysicalMaterial({ roughness: 0.62, clearcoat: 0.25, clearcoatRoughness: 0.55 })
  const mTinte = new T.MeshStandardMaterial({ roughness: 0.5 })
  const mBogen = new T.MeshPhysicalMaterial({ color: ORANGE, roughness: 0.32, clearcoat: 0.7, clearcoatRoughness: 0.2, envMap: umgebung, envMapIntensity: 0.45 })
  const mTaste = mBogen.clone()

  const uhr = new T.Group(), schichten = [new T.Group(), new T.Group(), new T.Group(), new T.Group()]
  welt.add(uhr); uhr.add(...schichten)
  const [sScheibe, sBogen, sZeiger, sAnzeige] = schichten
  const netz = (g, m, zu, wirft = true, nimmt = true) => { const n = new T.Mesh(g, m); n.castShadow = wirft; n.receiveShadow = nimmt; zu.add(n); return n }

  // Weicher Neumorphismus-Schein hinter der Scheibe (Schatten unten rechts, Licht oben links)
  const scheinBild = leinwand(512, 512), schein = textur(scheinBild)
  const mSchein = new T.MeshBasicMaterial({ map: schein, transparent: true, depthTest: false, depthWrite: false })
  const hinten = new T.Mesh(new T.PlaneGeometry(3.4, 3.4), mSchein); const dahinter = new T.Scene(); dahinter.add(hinten) // eigener Durchgang vor der Uhr

  // 1 Scheibe mit eingelassener Rille, gedreht aus einem Profil
  const profil = [[0, 0], [0.3, 0], [RING - 0.036, 0], [RING - 0.026, -0.006], [RING - 0.018, -0.02], [RING + 0.018, -0.02], [RING + 0.026, -0.006], [RING + 0.036, 0], [0.9, 0]]
  for (let i = 1; i <= 14; i++) { const a = i / 14 * Math.PI / 2; profil.push([0.93 + Math.sin(a) * 0.07, -0.07 + Math.cos(a) * 0.07]) }
  profil.push([0.99, -0.11], [0.94, -0.14], [0, -0.14])
  const dreh = new T.LatheGeometry(profil.reverse().map(([r, z]) => new T.Vector2(r, z)), 160); dreh.rotateX(Math.PI / 2)
  netz(dreh, mScheibe, sScheibe)
  for (let i = 0; i < 4; i++) {
    const s = netz(new T.CapsuleGeometry(0.0065, 0.105, 4, 10), mTinte, sScheibe, false), a = i / 4 * TAU
    s.position.set(Math.sin(a) * 0.79, Math.cos(a) * 0.79, 0.004); s.rotation.z = -a
  }

  // 2 Bogen: volle Runde als Röhre, sichtbar nur bis zum Anteil
  const STUFEN = 360, RUND = 14, roehre = new T.TubeGeometry(new Kreis(), STUFEN, 0.02, RUND, true)
  const bogen = netz(roehre, mBogen, sBogen); bogen.position.z = 0.006
  const kugel = new T.SphereGeometry(0.0205, 20, 14), kappe = netz(kugel, mBogen, sBogen); kappe.position.set(0, RING, 0.006)
  const punkt = netz(new T.SphereGeometry(0.046, 36, 24), mBogen, sBogen)

  // 3 Zeiger und Nabe
  const zeiger = new T.Group(); sZeiger.add(zeiger)
  netz(new T.CapsuleGeometry(0.0085, 0.52, 6, 12), mTinte, zeiger).position.set(0, 0.35, 0.05)
  const np = [[0, 0.075], [0.04, 0.074]]
  for (let i = 1; i <= 8; i++) { const a = i / 8 * Math.PI / 2; np.push([0.05 + Math.sin(a) * 0.028, 0.046 + Math.cos(a) * 0.028]) }
  np.push([0.078, 0.002]); const ng = new T.LatheGeometry(np.reverse().map(([r, z]) => new T.Vector2(r, z)), 60); ng.rotateX(Math.PI / 2)
  const mNabe = new T.MeshStandardMaterial({ roughness: 0.55 }); netz(ng, mNabe, sZeiger)

  // 4 Anzeige und Taste
  const zBild = leinwand(1024, 460), zTex = textur(zBild)
  const ziffern = new T.Mesh(new T.PlaneGeometry(1.1, 1.1 * 460 / 1024), new T.MeshBasicMaterial({ map: zTex, transparent: true, depthWrite: false }))
  ziffern.position.set(0, -0.27, 0.04); ziffern.renderOrder = 3; sAnzeige.add(ziffern)
  const taste = new T.Group(); taste.position.set(0, -0.56, 0.01); sAnzeige.add(taste)
  netz(new T.ExtrudeGeometry(pille(0.55, 0.165), { depth: 0.03, bevelEnabled: true, bevelSize: 0.016, bevelThickness: 0.016, bevelSegments: 5, curveSegments: 24 }), mTaste, taste)
  const tBild = leinwand(560, 180), tTex = textur(tBild)
  const schrift = new T.Mesh(new T.PlaneGeometry(0.56, 0.18), new T.MeshBasicMaterial({ map: tTex, transparent: true, depthWrite: false })); schrift.position.z = 0.0475; schrift.renderOrder = 4; taste.add(schrift)

  let F = HELL, alt = ''
  function farben(dunkel) {
    F = dunkel ? DUNKEL : HELL
    mScheibe.color.set(F.scheibe); mScheibe.specularIntensity = dunkel ? 0.35 : 1; mScheibe.clearcoat = dunkel ? 0.06 : 0.25; mTinte.color.set(F.tinte); mNabe.color.set(dunkel ? '#414858' : F.scheibe)
    const c = scheinBild.getContext('2d'); c.clearRect(0, 0, 512, 512)
    const r = 512 / 3.4
    for (const [f, d, u] of [[F.licht, -0.1, 0.17], [F.schatten, 0.12, 0.2]]) {
      c.save(); c.shadowColor = f; c.shadowBlur = u * r * 2; c.shadowOffsetX = 2000 + d * r; c.shadowOffsetY = d * r; c.fillStyle = '#000'
      c.beginPath(); c.arc(256 - 2000, 256, r * 0.96, 0, TAU); c.fill(); c.restore()
    }
    schein.needsUpdate = true; alt = ''
  }
  function beschriften(z) {
    const neu = [z.ziffern, z.unter, z.taste, z.pause].join('|'); if (neu === alt) return; alt = neu
    const c = zBild.getContext('2d'); c.clearRect(0, 0, 1024, 460); c.textAlign = 'center'; c.textBaseline = 'middle'
    const text = (s, y, font, farbe, abstand) => {
      c.font = font; c.letterSpacing = abstand; c.shadowColor = F.scheibe; c.fillStyle = farbe
      for (const b of [26, 14, 8, 8]) { c.shadowBlur = b; c.fillText(s, 512, y) }
      c.shadowBlur = 0; c.fillText(s, 512, y)
    }
    text(z.ziffern, 150, '600 232px Geist, system-ui, sans-serif', F.tinte, '-6px')
    text(z.unter, 336, (z.pause ? '600' : '400') + ' 64px Geist, system-ui, sans-serif', z.pause ? (F === HELL ? '#b83a0a' : '#ff7a4d') : F.leise, '0px')
    zTex.needsUpdate = true
    const start = z.taste === 'Start', d = tBild.getContext('2d'); d.clearRect(0, 0, 560, 180)
    mTaste.color.set(start ? F.scheibe : ORANGE); mTaste.roughness = start ? 0.6 : 0.32; mTaste.clearcoat = start ? 0.2 : 0.7; mTaste.envMapIntensity = start ? 0 : 0.45
    d.fillStyle = start ? F.tinte : '#1e1410'; d.font = '600 88px Geist, system-ui, sans-serif'; d.textBaseline = 'middle'
    const b = d.measureText(z.taste).width, x = 280 - (b + 78) / 2
    if (z.taste === 'Stopp') { d.beginPath(); d.roundRect(x, 64, 50, 50, 8); d.fill() } else { d.beginPath(); d.moveTo(x + 4, 58); d.lineTo(x + 52, 90); d.lineTo(x + 4, 122); d.closePath(); d.lineJoin = 'round'; d.lineWidth = 6; d.strokeStyle = d.fillStyle; d.fill(); d.stroke() }
    d.fillText(z.taste, x + 78, 94); tTex.needsUpdate = true
  }

  let B = 1, H = 1
  function groesse(b, h) {
    B = b; H = h; renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2)); renderer.setSize(b, h, false)
    kamera.aspect = b / h; kamera.updateProjectionMatrix()
  }
  const grau = new T.Color(), orange = new T.Color(ORANGE)
  /** z: x, y (Mitte in px), r (Radius in px), anteil, zerlegt, rx, ry, rz, druck, grau, ziffern, unter, taste, pause */
  function zeichnen(z) {
    const je = 2 * ABSTAND * Math.tan(BLICK * Math.PI / 360) / H, s = z.r * je, e = z.zerlegt
    uhr.position.set((z.x - B / 2) * je, (H / 2 - z.y) * je, 0); uhr.scale.setScalar(s); uhr.rotation.set(z.rx, z.ry, z.rz)
    schichten.forEach((g, i) => { g.position.z = (i - 1.5) * 0.52 * e + (i ? 0 : 0.0) })
    mSchein.opacity = 1 - e * 0.75
    const a = Math.min(0.9999, Math.max(0.0001, z.anteil)), w = a * TAU
    roehre.setDrawRange(0, Math.round(a * STUFEN) * RUND * 6)
    kappe.visible = a > 0.002; punkt.position.set(Math.sin(w) * RING, Math.cos(w) * RING, 0.02); zeiger.rotation.z = -w
    mBogen.color.copy(orange).lerp(grau.set(F.grau), z.grau)
    taste.position.z = 0.01 - z.druck * 0.03
    // Die Sonne wandert mit der Uhr, damit der Schatten überall gleich scharf bleibt
    sonne.position.copy(uhr.position).add(new T.Vector3(-3 * s, 3.4 * s, 6 * s)); sonne.target.position.copy(uhr.position)
    const k = sonne.shadow.camera, u = 1.7 * s; if (k.right !== u) { k.left = k.bottom = -u; k.right = k.top = u; k.near = 2 * s; k.far = 13 * s; k.updateProjectionMatrix() }
    sScheibe.updateWorldMatrix(true, false); sScheibe.matrixWorld.decompose(hinten.position, hinten.quaternion, hinten.scale)
    beschriften(z); renderer.clear(); renderer.render(dahinter, kamera); renderer.render(welt, kamera)
  }
  farben(false)
  return { farben, groesse, zeichnen, weg: () => renderer.dispose() }
}
