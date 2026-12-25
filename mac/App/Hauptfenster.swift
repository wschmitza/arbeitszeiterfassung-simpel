// Hauptfenster, dreispaltig für das MacBook Air 13": links Uhr und Auswahl, Mitte Kontingent und Heute, rechts Auswertung und Soll.
import SwiftUI

struct Hauptfenster: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        VStack(spacing: 18) {
            Kopf()
            HStack(alignment: .top, spacing: 26) {
                VStack(spacing: 18) { UhrMitPause(); Auswahlbalken(); Spacer(minLength: 0) }.frame(width: 340)
                VStack(spacing: 22) { Kontingent(); Mitte() }.frame(maxWidth: .infinity)
                VStack(spacing: 22) { Auswertungskarte(); Sollkarte(); Spacer(minLength: 0) }.frame(width: 322)
            }
            Fuss()
        }
        .padding(.horizontal, 26).padding(.top, 14).padding(.bottom, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.bg)
        .overlay { BlattEbene() }
        .overlay(alignment: .top) {
            if let m = z.meldung {
                Text(m).font(.geist(13, .halbfett)).foregroundStyle(Color.ink).padding(.horizontal, 20).padding(.vertical, 11).erhaben(Capsule())
                    .padding(.top, 14).transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .ignoresSafeArea()
        // macOS setzt den Cursor sonst beim Öffnen ins erste Sollfeld
        .onAppear { DispatchQueue.main.async { NSApp.windows.forEach { $0.makeFirstResponder(nil) } } }
    }
}

private struct Kopf: View {
    @Environment(Zustand.self) private var z
    @Environment(\.colorScheme) private var schema
    var body: some View {
        let ist = z.d.heuteMs(z.jetzt), soll = z.d.sollAm(z.jetzt), ueber = soll.map { ist > $0 } ?? false
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text(mitMuster(z.jetzt, Sprache.aktuell == .en ? "EEEE d MMMM" : "EEEE, d. MMMM")).font(.geist(15, .halbfett)).foregroundStyle(Color.ink)
                Text(T("KW {n}", ["n": kw(z.jetzt)])).font(.geist(12)).foregroundStyle(Color.mut)
            }.padding(.leading, 62) // Platz für die Fensterknöpfe
            Spacer()
            Text(soll == nil ? T("Heute {ist} h", ["ist": dauer(ist)]) : ueber ? T("Heute {ist} h · +{plus}", ["ist": dauer(ist), "plus": dauer(ist - soll!)]) : T("Heute {ist} / {soll} h", ["ist": dauer(ist), "soll": dauer(soll!)]))
                .font(.geist(13, .halbfett)).monospacedDigit().foregroundStyle(ueber ? Color.acc : Color.ink)
                .padding(.horizontal, 16).padding(.vertical, 7).eingelassen(Capsule(), 3.5)
            Button { z.spracheWechseln() } label: { Text(z.sprache == .en ? "DE" : "EN").font(.geist(11, .halbfett)).foregroundStyle(Color.ink).frame(width: 32, height: 32).erhaben(Circle(), 4) }
                .buttonStyle(.tasten).help(z.sprache == .en ? "Auf Deutsch umschalten" : "Switch to English")
            Button { Erscheinung.umschalten(dunkel: schema == .dark) } label: {
                Circle().fill(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: Color(red: 0.08, green: 0.09, blue: 0.11), location: 0.5)], startPoint: .leading, endPoint: .trailing))
                    .rotationEffect(.degrees(schema == .dark ? 180 : 0)).padding(3).frame(width: 32, height: 32).erhaben(Circle(), 4)
            }.buttonStyle(.tasten).help(schema == .dark ? T("Zu hell wechseln") : T("Zu dunkel wechseln")).accessibilityLabel(T("Hell- oder Dunkelmodus umschalten"))
        }.frame(height: 38)
    }
}

private struct UhrMitPause: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        let netto = z.d.laufend?.netto(z.jetzt) ?? 0, lage = z.d.lage, status = z.d.statusText(z.jetzt)
        Button { z.tu { $0.umschalten() } } label: {
            Zifferblatt(anteil: (netto / STUNDE).truncatingRemainder(dividingBy: 1), aktiv: lage != .pause, bogen: lage != .bereit) { s in
                VStack(spacing: 2 * s) {
                    Text(dauerSek(netto)).font(.geist(27 * s, .halbfett)).monospacedDigit().tracking(-0.5 * s).foregroundStyle(Color.ink).frame(height: 28 * s).schein(s)
                    Text(status.text).font(.geist(8 * s, status.hervor ? .halbfett : .normal)).foregroundStyle(status.hervor ? Color.acc : Color.mut).lineLimit(1).frame(maxWidth: 122 * s).schein(s)
                    Plakette(symbol: lage == .laeuft ? "stop.fill" : "play.fill", text: lage == .laeuft ? T("Stopp") : lage == .pause ? T("Weiter") : T("Start"), hervor: lage != .bereit, s: s).padding(.top, 2 * s)
                }
            }
        }
        .buttonStyle(.tasten).contentShape(Circle())
        .accessibilityLabel(lage == .pause ? T("Nach der Pause weiterarbeiten") : lage == .laeuft ? T("Zeiterfassung stoppen, läuft seit {t}", ["t": uhr(z.d.laufend!.start)]) : T("Zeiterfassung starten"))
        .frame(width: 316, height: 316)
        .overlay(alignment: .bottomTrailing) {
            if lage != .bereit {
                Button { z.tu { $0.pauseKnopf() } } label: { RundSymbol(symbol: lage == .pause ? "stop.fill" : "pause.fill", groesse: 50) }
                    .buttonStyle(.tasten).help(lage == .pause ? T("Pause beenden, nicht weiterarbeiten") : T("Pause")).accessibilityLabel(lage == .pause ? T("Pause beenden, nicht weiterarbeiten") : T("Pause"))
            }
        }
    }
}

// MARK: Auswahl

private struct Auswahlbalken: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        VStack(spacing: 14) {
            Balken(ebene: .projekt); Balken(ebene: .unterprojekt)
            Kapsel(T("Projekt anlegen oder bearbeiten")) { z.blatt = .projekt(neu: z.d.auswahl.projektId == nil) }.padding(.top, 4)
        }
    }
}
private struct Balken: View {
    @Environment(Zustand.self) private var z
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @Environment(\.controlActiveState) private var fenster
    @State private var offen = false
    var ebene: Ebene

    var body: some View {
        let a = z.d.auswahl, p = z.d.projekt(a.projektId), gesperrt = ebene == .unterprojekt && p == nil
        let name = ebene == .projekt ? p?.name : z.d.unterprojekt(a.unterprojektId)?.name
        let stand = info(p, name)
        HStack(spacing: 10) {
            Button { if ebene == .projekt && z.d.projekte.isEmpty { z.blatt = .projekt(neu: true) } else { offen = true } } label: {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) { Text(ebene == .projekt ? T("Projekt") : T("Unterprojekt")); Text(stand.text).monospacedDigit().lineLimit(1) }.font(.geist(11)).foregroundStyle(Color.mut)
                    Text(name ?? leer(gesperrt)).font(.geist(17, name == nil ? .mittel : .halbfett)).foregroundStyle(name == nil ? Color.mut : Color.ink).lineLimit(1)
                }
                .padding(.horizontal, 20).frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                .background { wasser(stand.anteil).clipShape(Capsule()) }
                .eingelassen(Capsule(), 5)
            }.buttonStyle(.tasten).disabled(gesperrt)
                .popover(isPresented: $offen, arrowEdge: .bottom) { Auswahlliste(ebene: ebene) { offen = false } }
            Button { z.tu { $0.blaettern(ebene, 1) } } label: { RundSymbol(symbol: "chevron.right", groesse: 54) }
                .buttonStyle(.tasten).disabled(!z.d.kannBlaettern(ebene)).opacity(z.d.kannBlaettern(ebene) ? 1 : 0.4)
                .accessibilityLabel(ebene == .projekt ? T("Nächstes Projekt") : T("Nächstes Unterprojekt"))
        }
        .padding(8).erhaben(Capsule(), 8).opacity(gesperrt ? 0.6 : 1)
    }
    private func leer(_ gesperrt: Bool) -> String {
        if ebene == .projekt { return z.d.projekte.isEmpty ? T("Projekt anlegen") : T("– wählen –") }
        return gesperrt ? T("zuerst Projekt") : z.d.unterprojekteVon(z.d.auswahl.projektId).isEmpty ? T("– keins –") : T("– ohne –")
    }
    private func info(_ p: Projekt?, _ name: String?) -> (text: String, anteil: Double) {
        guard let p, name != nil else { return ("", 0) }
        let a = z.d.auswahl
        // Mit Kontingent zählt das knappste
        if let s = z.d.kontingente(p, unter: ebene == .projekt ? nil : z.d.unterprojekt(a.unterprojektId), z.jetzt).min(by: { $0.rest! < $1.rest! }), let r = s.rest {
            return ((r >= 0 ? T("· noch {d} h", ["d": dauer(r)]) : T("· {d} h drüber", ["d": dauer(-r)])) + (s.art == .gesamt ? "" : " · " + s.art.kurz), s.anteil!)
        }
        let t = z.d.heuteMs(z.jetzt) { $0.projektId == a.projektId && (ebene == .projekt || $0.unterprojektId == a.unterprojektId) }
        let soll = z.d.sollAm(z.jetzt) ?? 0
        return (t >= MINUTE ? T("· {d} h heute", ["d": dauer(t)]) : "", t / (soll > 0 ? soll : 8 * STUNDE))
    }
    private func wasser(_ anteil: Double) -> some View {
        let bewegt = z.d.lage == .laeuft && !ruhig && fenster != .inactive // sonst steht die Welle und kostet keinen Akku
        return TimelineView(.animation(minimumInterval: 1 / 20, paused: !bewegt || anteil <= 0)) { t in
            Welle(anteil: anteil, hub: bewegt ? 6 : 3, phase: (bewegt ? t.date.timeIntervalSinceReferenceDate * 3 : 0) + (ebene == .projekt ? 0 : 2)).fill(FLUESSIG)
        }
    }
}
/// Liste zum direkten Auswählen (Klick auf den Balken bzw. im Bearbeitungsfeld)
struct Auswahlliste: View {
    @Environment(Zustand.self) private var z
    var ebene: Ebene, ziel: Ziel = .auswahl, zu: () -> Void
    var body: some View {
        let jetzige = z.d.zuordnung(ziel)
        let zeilen: [(String?, String)] = ebene == .projekt ? z.d.projekte.map { ($0.id, $0.name) } : z.d.unterprojekteVon(jetzige.projektId).map { ($0.id, $0.name) } + [(nil, T("– ohne –"))]
        ScrollView {
            VStack(spacing: 4) {
                ForEach(zeilen, id: \.0) { id, name in
                    let aktiv = id == (ebene == .projekt ? jetzige.projektId : jetzige.unterprojektId)
                    Button { z.tu { $0.waehle(ebene, id, ziel: ziel) }; zu() } label: {
                        Text(name).font(.geist(14, aktiv ? .halbfett : .normal)).foregroundStyle(id == nil ? Color.mut : Color.ink).lineLimit(1)
                            .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                            .background { if aktiv { Eingelassen(form: rund(12), tiefe: 3) } }
                    }.buttonStyle(.tasten)
                }
                if ziel == .auswahl { Verweis(ebene == .projekt ? T("Neues Projekt …") : T("Neues Unterprojekt …")) { zu(); z.blatt = ebene == .projekt ? .projekt(neu: true) : .unterprojekte }.padding(6) }
            }.padding(10)
        }.frame(width: 250).frame(maxHeight: 360).fixedSize(horizontal: false, vertical: true).background(Color.bg)
    }
}

// MARK: Mitte

private struct Kontingent: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        let p = z.d.projekt(z.d.auswahl.projektId), u = z.d.unterprojekt(z.d.auswahl.unterprojektId)
        let fristen = p.map { z.d.kontingente($0, z.jetzt).filter { $0.art != .gesamt } } ?? [], unter = u == nil ? [] : z.d.kontingente(p!, unter: u, z.jetzt)
        if let p, p.kundeId != nil || p.von != nil || p.bis != nil || p.kontingent != nil || !fristen.isEmpty || !unter.isEmpty {
            let s = z.d.kontingentStand(p, z.jetzt), ueber = (s.rest ?? 0) < 0
            Button { z.blatt = .projekt(neu: false) } label: {
                VStack(spacing: 9) {
                    HStack {
                        Text(z.d.kunde(p.kundeId)?.name ?? (p.kontingent != nil || (p.von == nil && p.bis == nil) ? T("Stundenkontingent") : T("Leistungszeitraum"))).font(.geist(13, .halbfett)).foregroundStyle(Color.ink).lineLimit(1)
                        Spacer()
                        Text(zeitraum(p, s)).foregroundStyle(s.phase == .laufend ? Color.mut : Color.warn)
                    }
                    if let a = s.anteil {
                        GeometryReader { g in Capsule().fill(ueber ? AnyShapeStyle(Color.warn) : AnyShapeStyle(AKZENT)).frame(width: max(12, g.size.width * min(1, a))) }.frame(height: 12).eingelassen(Capsule(), 2.5)
                    }
                    HStack {
                        Text(s.soll.map { T("{a} von {b} h", ["a": dauer(s.ms), "b": dauer($0)]) } ?? T(p.von != nil || p.bis != nil ? "{d} h erfasst im Zeitraum" : "{d} h erfasst", ["d": dauer(s.ms)])).font(.geist(13, .halbfett)).foregroundStyle(Color.ink)
                        Spacer()
                        Text(s.rest.map { $0 >= 0 ? T("noch {d} h · {p} %", ["d": dauer($0), "p": Int((s.anteil! * 100).rounded())]) : T("{d} h über Kontingent", ["d": dauer(-$0)]) } ?? (fristen.isEmpty && unter.isEmpty ? T("kein Kontingent") : ""))
                            .foregroundStyle(ueber ? Color.warn : (s.anteil ?? 0) >= KNAPP ? Color.acc : Color.mut)
                    }
                    if !fristen.isEmpty || !unter.isEmpty { reihe(fristen.map { ($0, nil as String?) } + unter.map { ($0, u?.name) }) }
                }.font(.geist(13)).monospacedDigit().padding(.horizontal, 20).padding(.vertical, 14).eingelassen(rund(26), 5)
            }.buttonStyle(.tasten).help(T("Projektdaten bearbeiten"))
        }
    }
    /// Kontingente je Frist als kleine Balken nebeneinander; die des Unterprojekts mit dessen Namen
    private func reihe(_ liste: [(KontingentStand, String?)]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 14)], alignment: .leading, spacing: 8) {
            ForEach(Array(liste.enumerated()), id: \.offset) { _, x in
                let (s, name) = x
                let a = s.anteil!, farbe = a > 1 ? Color.warn : a >= KNAPP ? Color.acc : Color.ink
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 3) { if let name { Text(name).truncationMode(.tail); Text("·") }; Text(s.art.kurz).fixedSize() }.font(.geist(11)).foregroundStyle(Color.mut).lineLimit(1)
                    Text("\(dauer(s.ms)) / \(dauer(s.soll!))").font(.geist(12, .halbfett)).foregroundStyle(farbe).lineLimit(1).minimumScaleFactor(0.8)
                    GeometryReader { g in Capsule().fill(a > 1 ? AnyShapeStyle(Color.warn) : AnyShapeStyle(AKZENT)).frame(width: max(8, g.size.width * min(1, a))) }.frame(height: 8).eingelassen(Capsule(), 2)
                }.accessibilityElement(children: .combine)
            }
        }
    }
    private func zeitraum(_ p: Projekt, _ s: KontingentStand) -> String {
        if s.phase == .nach { return T("Leistungszeitraum endete {d}", ["d": datumKurz(p.bis!)]) }
        if s.phase == .vor { return T("Leistungszeitraum ab {d}", ["d": datumKurz(p.von!)]) }
        if let v = p.von, let b = p.bis { return "\(datumKurz(v)) – \(datumKurz(b))" }
        return p.von.map { T("ab {d}", ["d": datumKurz($0)]) } ?? p.bis.map { T("bis {d}", ["d": datumKurz($0)]) } ?? ""
    }
}

extension Frist {
    var kurz: String { switch self { case .gesamt: return T("Gesamt"); case .tag: return T("Heute"); case .woche: return T("Woche"); case .monat: return T("Monat") } }
    var jeFrist: String { switch self { case .gesamt: return T("Gesamt"); case .tag: return T("pro Tag"); case .woche: return T("pro Woche"); case .monat: return T("pro Monat") } }
}

/// Oben die Zeiten von heute, unten die Notizen zum gewählten Projekt bzw. Unterprojekt
private struct Mitte: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        VStack(spacing: 12) {
            Heute()
            Rectangle().fill(Color.line.opacity(0.35)).frame(height: 1)
            Notizen().frame(maxHeight: z.bearbeite == .auswahl ? .infinity : 120) // beim Bearbeiten eines Eintrags mehr Platz oben
        }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity).erhaben(rund(30))
    }
}

private struct Heute: View {
    @Environment(Zustand.self) private var z
    private struct Zeile: Identifiable { var id: String; var ziel: Ziel; var start: Ms; var ende: Ms?; var text: String; var offen: Bool; var netto: Ms }

    var body: some View {
        let zeilen = self.zeilen
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Titel(T("Heute"))
                ViewThatFits(in: .horizontal) { Hinweis(T("· Eintrag anklicken zum Bearbeiten")).fixedSize(); Color.clear.frame(width: 0, height: 0) }
                Spacer(minLength: 0)
                Verweis(T("+ Zeit nachtragen")) { z.nachtragen() }.fixedSize()
            }
            if z.bearbeite != .auswahl { Bearbeiten().id(kennung) }
            if zeilen.isEmpty { Hinweis(T("Noch nichts erfasst. Zum Starten auf das Zifferblatt klicken.")).padding(.vertical, 8); Spacer(minLength: 0) } else {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(zeilen) { e in
                            Button { z.bearbeite = z.bearbeite == e.ziel ? .auswahl : e.ziel } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text("\(uhr(e.start))–\(e.ende.map(uhr) ?? T("jetzt"))").foregroundStyle(Color.mut).frame(width: 92, alignment: .leading)
                                    Text(e.text).foregroundStyle(e.offen ? Color.acc : Color.ink).fontWeight(e.offen ? .semibold : .regular).lineLimit(2).multilineTextAlignment(.leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(dauer(e.netto)).font(.geist(14, .halbfett)).foregroundStyle(Color.ink)
                                }.font(.geist(14)).monospacedDigit().padding(.horizontal, 12).frame(minHeight: 34)
                                    .background { if z.bearbeite == e.ziel { rund(12).fill(Color.well) } }
                            }.buttonStyle(.tasten)
                        }
                    }
                }.scrollIndicators(.automatic)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    private var kennung: String { if case .eintrag(let id) = z.bearbeite { return id }; return "laufend" }
    /// Mit geschützten Leerzeichen, damit nur vor dem Punkt umbrochen wird
    private func pausenText(_ p: Ms) -> String { " " + T(" · Pause {d}", ["d": dauer(p)]).dropFirst().replacingOccurrences(of: " ", with: "\u{A0}") }
    /// Heutige Einträge; offene und gerade bearbeitete früherer Tage bleiben sichtbar
    private var zeilen: [Zeile] {
        let heute = tagSchluessel(z.jetzt), ab = mitternacht(z.jetzt), d = z.d
        var out = d.eintraege.filter { ($0.start >= ab && tagSchluessel($0.start) == heute) || $0.projektId == nil || z.bearbeite == .eintrag($0.id) }.map { e in
            Zeile(id: e.id, ziel: .eintrag(e.id), start: e.start, ende: e.ende, text: (tagSchluessel(e.start) == heute ? "" : mitMuster(e.start, "EE") + " · ") + d.bezeichnung(e) + (e.pause.map { pausenText($0) } ?? ""), offen: e.projektId == nil, netto: e.netto)
        }
        if let l = d.laufend {
            let p = l.pausen(z.jetzt)
            out.append(Zeile(id: "laufend", ziel: .laufend, start: l.start, ende: nil, text: d.bezeichnung(l) + (p > 0 ? pausenText(p) : ""), offen: l.projektId == nil, netto: l.netto(z.jetzt)))
        }
        return out.sorted { $0.start > $1.start }
    }
}

private struct Bearbeiten: View {
    @Environment(Zustand.self) private var z
    @State private var projektOffen = false
    @State private var unterOffen = false
    var body: some View {
        let lauf = z.bearbeite == .laufend
        let e = z.d.eintraege.first { z.bearbeite == .eintrag($0.id) }
        let start = lauf ? z.d.laufend?.start ?? 0 : e?.start ?? 0, ende = lauf ? z.jetzt : e?.ende ?? 0
        let pause = lauf ? z.d.laufend?.pausen(z.jetzt) ?? 0 : e?.pause ?? 0, zu = z.d.zuordnung(z.bearbeite)
        let ueber = z.d.eintraege.filter { $0.id != e?.id && $0.start < ende && $0.ende > start }
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(lauf ? T("Laufender Eintrag") : T("Eintrag vom {d}", ["d": mitMuster(start, Sprache.aktuell == .en ? "EE d MMM" : "EE, d.M.")])).font(.geist(14, .halbfett)).foregroundStyle(Color.ink)
                Spacer()
                Kapsel(T("Fertig"), hervor: true) { NSApp.keyWindow?.makeFirstResponder(nil); z.bearbeite = .auswahl }
            }
            HStack(spacing: 10) {
                waehler(T("Projekt"), z.d.projekt(zu.projektId)?.name ?? T("– wählen –"), .projekt, $projektOffen)
                waehler(T("Unterprojekt"), z.d.unterprojekt(zu.unterprojektId)?.name ?? T("– ohne –"), .unterprojekt, $unterOffen).disabled(zu.projektId == nil)
            }
            HStack(spacing: 8) {
                if !lauf { DatumFeld(name: T("Datum"), wert: tagSchluessel(start), bis: jetztMs()) { if let t = $0 { verschieben(auf: t, start, ende) } }.fixedSize(horizontal: true, vertical: false) }
                Feld(name: T("von")) { Eingabe(wert: uhr(start)) { s in uhrzeitLesen(s).map { z.zeiten(start: mitUhrzeit(start, $0.0, $0.1), ende: lauf ? nil : ende); return true } ?? false } }
                if !lauf {
                    Feld(name: T("bis")) { Eingabe(wert: uhr(ende)) { s in uhrzeitLesen(s).map { z.zeiten(start: start, ende: mitUhrzeit(ende, $0.0, $0.1)); return true } ?? false } }
                    Feld(name: T("Pause") + " (" + T("Min.") + ")") { Eingabe(wert: pause > 0 ? String(Int((pause / MINUTE).rounded())) : "", platzhalter: "0") { s in
                        let m = s.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : Int(s) ?? -1
                        guard m >= 0 else { return false }
                        z.zeiten(start: start, ende: ende, pause: Double(m) * MINUTE); return true
                    } }
                }
            }
            HStack {
                Text(T("Dauer {d} h", ["d": dauer(ende - start - pause)]) + (ueber.isEmpty ? "" : T(" · überschneidet {x}", ["x": ueber.prefix(3).map { "\(uhr($0.start))–\(uhr($0.ende))" }.joined(separator: ", ")])))
                    .font(.geist(12)).monospacedDigit().foregroundStyle(ueber.isEmpty ? Color.mut : Color.acc)
                Spacer()
                Verweis(T("Eintrag löschen"), warn: true) { z.eintragLoeschen() }
            }
        }.padding(14).background(rund(22).stroke(Color.acc, lineWidth: 1.5))
    }
    private func waehler(_ name: String, _ wert: String, _ ebene: Ebene, _ offen: Binding<Bool>) -> some View {
        Button { offen.wrappedValue = true } label: {
            Feld(name: name) { HStack { Text(wert).font(.geist(14, .mittel)).foregroundStyle(Color.ink).lineLimit(1); Spacer(); Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(Color.mut) } }
        }.buttonStyle(.tasten).popover(isPresented: offen, arrowEdge: .bottom) { Auswahlliste(ebene: ebene, ziel: z.bearbeite) { offen.wrappedValue = false } }
    }
    /// Anderer Tag: Uhrzeiten und Dauer bleiben
    private func verschieben(auf tag: String, _ start: Ms, _ ende: Ms) {
        let c = kal().dateComponents([.hour, .minute], from: date(start)), neu = mitUhrzeit(tagBeginn(tag), c.hour!, c.minute!)
        z.zeiten(start: neu, ende: neu + ende - start)
    }
}

// MARK: Rechts

private struct Auswertungskarte: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        let lz = z.d.leistungszeitraum(z.jetzt), aktiv = z.d.zeitraum == "lz" && lz == nil ? "w0" : z.d.zeitraum, b = z.d.bericht(z.jetzt)
        Karte {
            Titel(T("Auswertung"))
            VStack(spacing: 6) {
                Segmente(werte: zeitraeume(z.jetzt).map { ($0.id, $0.name) }, auswahl: aktiv, spalten: 2, waehle: setzen)
                Segmente(werte: [("lz", lz?.name ?? T("Leistungszeitraum (erst Projekt wählen)"))], auswahl: aktiv, spalten: 1, gesperrt: lz == nil ? ["lz"] : [], waehle: setzen)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("\(datum(b.z.von)) – \(datum(b.letzterTag))")
                (Text("\(T(b.eintraege.count == 1 ? "1 Eintrag" : "{n} Einträge", ["n": b.eintraege.count])) · \(dauer(b.summe)) h") + Text(b.offen > 0 ? T(" · {d} h offen", ["d": dauer(b.offen)]) : "").foregroundStyle(Color.acc))
                if let k = b.konto { Text(T("Überstunden im Zeitraum {a} h", ["a": vorzeichen(k.u.saldo)])) }
            }.font(.geist(13)).monospacedDigit().foregroundStyle(Color.mut)
            HStack(spacing: 10) {
                Kapsel("PDF", symbol: "arrow.down.to.line", hervor: true) { z.exportieren("pdf") }
                Kapsel("MD") { z.exportieren("md") }
                Kapsel("CSV") { z.exportieren("csv") }
            }
        }
    }
    private func setzen(_ id: String) { z.tu { $0.zeitraum = id; return nil } }
}

private struct Sollkarte: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        Karte {
            VStack(alignment: .leading, spacing: 2) { Titel(T("Sollarbeitszeit")); Hinweis(T("Stunden pro Tag, leer = frei. Hinweis bei erreichtem Soll und bei 10 h.")) }
            HStack(spacing: 5) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 1) {
                        Text(T(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"][i])).font(.geist(11)).foregroundStyle(Color.mut)
                        Eingabe(wert: z.d.soll?[i].map(zahl) ?? "", platzhalter: "–", ausrichtung: .center, groesse: 15) { setzen(i, $0) }
                    }.padding(.vertical, 6).eingelassen(rund(12), 3)
                }
            }
            if let stand = z.d.kontostand(z.jetzt), let konto = z.d.konto {
                HStack(alignment: .firstTextBaseline) {
                    Text(T("Überstundenkonto")).font(.geist(14)).foregroundStyle(Color.ink); Spacer()
                    Text(vorzeichen(stand) + " h").font(.geist(19, .halbfett)).monospacedDigit().foregroundStyle((stand / MINUTE).rounded() > 0 ? Color.acc : Color.ink)
                }
                HStack(spacing: 10) {
                    DatumFeld(name: T("Konto ab"), wert: konto.ab, bis: jetztMs()) { t in if let t { z.tu { $0.konto?.ab = t; return nil } } }
                    Feld(name: T("Anfangssaldo (h)")) { Eingabe(wert: konto.start == 0 ? "" : vorzeichen(konto.start), platzhalter: "0:00") { s in
                        guard let t = stundenLesen(s) else { z.zeige(T("Anfangssaldo z. B. als 3:30, -1:15 oder 2,5")); return false }
                        z.tu { $0.konto?.start = t; return nil }; return true
                    } }
                }
                Kapsel(T("Freie Tage") + (z.d.frei.isEmpty ? " …" : " (\(z.d.frei.count)) …")) { z.blatt = .frei }
            }
        }
    }
    private func setzen(_ i: Int, _ text: String) -> Bool {
        let leer = text.trimmingCharacters(in: .whitespaces).isEmpty, h = zahlLesen(text)
        guard leer || (h != nil && h! <= 24) else { z.zeige(T("Bitte Stunden zwischen 0 und 24 eintragen")); return false }
        z.tu { d in
            var s = d.soll ?? Array(repeating: nil, count: 7)
            s[i] = leer ? nil : h
            d.soll = s.contains { $0 != nil } ? s : nil
            if d.soll != nil, d.konto == nil { d.konto = Konto(ab: tagSchluessel(jetztMs()), start: 0) }
            return nil
        }
        return true
    }
}

private struct Fuss: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        let tage = z.d.gesichert.map { Int((z.jetzt - $0) / (24 * STUNDE)) }
        HStack(spacing: 18) {
            let ort = z.abgleich == nil ? T("Daten bleiben nur auf diesem Mac.") : z.abgleich?.gekoppelt != true ? T("Abgleich wartet auf das iPhone")
                : z.abgleichFehler ? T("Abgleich gerade ohne Verbindung (zuletzt {t})", ["t": z.abgleichZuletzt]) : T("Mit dem iPhone abgeglichen ({t})", ["t": z.abgleichZuletzt])
            Hinweis(ort + " · Version " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""))
            Spacer()
            Verweis(T(z.abgleich == nil ? "Mit iPhone abgleichen" : "Abgleich mit dem iPhone")) { z.blatt = .iphone }
            Verweis(T(tage == nil ? "Sicherung speichern" : tage == 0 ? "Sicherung speichern (zuletzt heute)" : tage == 1 ? "Sicherung speichern (zuletzt gestern)" : "Sicherung speichern (zuletzt vor {n} Tagen)", ["n": tage ?? 0]),
                    warn: !z.d.eintraege.isEmpty && (tage ?? 99) > 14) { z.sicherungSpeichern() }
            Verweis(T("Sicherung laden")) { z.sicherungLaden() }
        }
    }
}
