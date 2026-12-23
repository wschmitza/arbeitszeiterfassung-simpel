// Pomodoro: Symbol mit Restzeit in der Menüleiste, Zifferblatt und Bedienung im Aufklappfenster.
import SwiftUI

struct PomodoroLeiste: View {
    @Environment(PomodoroZustand.self) private var z
    var body: some View {
        Image(nsImage: Self.ring(z.p.angefangen ? z.p.anteil(z.jetzt) : 0, pause: z.p.phase != .fokus))
        if z.p.angefangen { Text(z.restText).monospacedDigit() }
    }
    /// Kleines Zifferblatt als einfarbiges Menüleisten-Symbol; in der Pause mit Punkt in der Mitte
    private static func ring(_ anteil: Double, pause: Bool) -> NSImage {
        let bild = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let m = NSPoint(x: 9, y: 9)
            let kreis = NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 14, height: 14)); kreis.lineWidth = 1.6
            NSColor.black.withAlphaComponent(anteil > 0 ? 0.35 : 1).setStroke(); kreis.stroke()
            NSColor.black.setStroke(); NSColor.black.setFill()
            let w = 90 - anteil * 360
            if anteil > 0 { let b = NSBezierPath(); b.appendArc(withCenter: m, radius: 7, startAngle: 90, endAngle: w, clockwise: true); b.lineWidth = 2.2; b.lineCapStyle = .round; b.stroke() }
            if pause { NSBezierPath(ovalIn: NSRect(x: 6.5, y: 6.5, width: 5, height: 5)).fill() } else {
                let z = NSBezierPath(); z.move(to: m); z.line(to: NSPoint(x: 9 + cos(w * .pi / 180) * 4.6, y: 9 + sin(w * .pi / 180) * 4.6)); z.lineWidth = 1.6; z.lineCapStyle = .round; z.stroke()
            }
            return true
        }
        bild.isTemplate = true; bild.accessibilityDescription = "Pomodoro"
        return bild
    }
}

struct PomodoroAnsicht: View {
    @Environment(PomodoroZustand.self) private var z
    @Environment(\.openWindow) private var oeffnen
    @State private var einstellungen = false

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Pomodoro").font(.geist(15, .halbfett)).foregroundStyle(Color.ink)
                    Text(T("heute {n} × Fokus", ["n": z.p.heuteFertig(jetztMs())])).font(.geist(12)).foregroundStyle(Color.mut)
                }
                Spacer()
                knopf(einstellungen ? "checkmark" : "slider.horizontal.3", einstellungen ? T("Fertig") : T("Einstellungen"), 34) { withAnimation(.spring(duration: 0.3)) { einstellungen.toggle() } }
            }
            if einstellungen { regler } else { timer }
            HStack {
                Verweis(T("Zeiterfassung öffnen")) { oeffnen(id: "haupt"); NSApp.activate(ignoringOtherApps: true) }
                Spacer()
                Verweis(T("App beenden")) { NSApp.terminate(nil) }
            }
        }
        .padding(20).frame(width: 300).background(Color.bg)
    }

    @ViewBuilder private var timer: some View {
        let p = z.p
        Segmente(werte: [(Pomodoro.Phase.fokus, T("Fokus")), (.kurz, T("Pause")), (.lang, T("Lange P."))], auswahl: p.phase, spalten: 3) { neu in
            guard neu != p.phase else { return }
            z.tu { $0.phase = neu; $0.zurueck() }
        }
        Button { z.tu { $0.umschalten(jetztMs()) } } label: {
            Zifferblatt(anteil: p.anteil(p.laeuft ? z.jetzt : jetztMs()), aktiv: p.laeuft, bogen: p.angefangen) { s in
                VStack(spacing: 2 * s) {
                    Text(z.restText).font(.geist(30 * s, .halbfett)).monospacedDigit().foregroundStyle(Color.ink).frame(height: 30 * s).schein(s)
                    Text(status).font(.geist(9 * s, p.angefangen && !p.laeuft ? .halbfett : .normal)).foregroundStyle(p.angefangen && !p.laeuft ? Color.acc : Color.mut).schein(s)
                    Plakette(symbol: p.laeuft ? "pause.fill" : "play.fill", text: p.laeuft ? T("Anhalten") : p.angefangen ? T("Weiter") : T("Start"), hervor: p.angefangen, s: s * 1.1).padding(.top, 2 * s)
                }
            }
        }.buttonStyle(.tasten).frame(width: 236, height: 236)
        HStack(spacing: 22) {
            knopf("arrow.counterclockwise", T("Von vorn"), 46) { z.tu { $0.zurueck() } }
            HStack(spacing: 9) {
                ForEach(0..<p.regeln.runden, id: \.self) { i in
                    Group { if i < p.erledigt { Circle().fill(AKZENT) } else { Eingelassen(form: Circle(), tiefe: 1.5) } }.frame(width: 12, height: 12)
                        .overlay { if i == p.erledigt, p.phase == .fokus { Circle().stroke(Color.acc, lineWidth: 1.5) } }
                }
            }.frame(maxWidth: .infinity).help(T("Runden bis zur langen Pause")).accessibilityElement().accessibilityLabel(T("Runde {i} von {n}", ["i": min(p.erledigt + 1, p.regeln.runden), "n": p.regeln.runden]))
                .contextMenu { Button(T("Durchgang neu beginnen")) { z.tu { $0.neuerDurchgang() } } }
            knopf("forward.end.fill", T("Überspringen"), 46) { z.tu { $0.weiter(jetztMs(), fertig: false, starten: $0.laeuft) } }
        }
    }
    private var status: String {
        let p = z.p
        if let e = p.ende { return T("bis {t}", ["t": uhr(e)]) }
        return p.angefangen ? T("angehalten") : p.phase == .fokus ? T("Runde {i} von {n}", ["i": min(p.erledigt + 1, p.regeln.runden), "n": p.regeln.runden]) : T("bereit")
    }

    @ViewBuilder private var regler: some View {
        VStack(spacing: 12) {
            zeile(T("Fokus"), \.fokus, 5...120, 5); zeile(T("Kurze Pause"), \.kurz, 1...30, 1); zeile(T("Lange Pause"), \.lang, 5...60, 5); zeile(T("Runden bis lange Pause"), \.runden, 2...8, 1, minuten: false)
        }
        VStack(spacing: 14) {
            Toggle(T("Nächste Phase von selbst starten"), isOn: bindung(\.auto))
            Toggle(T("Ton am Ende"), isOn: bindung(\.ton))
            Toggle(T("Beim Anmelden starten"), isOn: Binding(get: { z.beimAnmelden }, set: { z.anmeldenSetzen($0) }))
        }.toggleStyle(Schalter()).padding(.top, 4)
    }
    private func bindung(_ k: WritableKeyPath<Pomodoro.Regeln, Bool>) -> Binding<Bool> {
        Binding(get: { z.p.regeln[keyPath: k] }, set: { w in var r = z.p.regeln; r[keyPath: k] = w; z.tu { $0.setzen(r) } })
    }
    private func zeile(_ name: String, _ k: WritableKeyPath<Pomodoro.Regeln, Int>, _ grenzen: ClosedRange<Int>, _ schritt: Int, minuten: Bool = true) -> some View {
        let w = z.p.regeln[keyPath: k]
        func setze(_ n: Int) { var r = z.p.regeln; r[keyPath: k] = min(grenzen.upperBound, max(grenzen.lowerBound, n)); z.tu { $0.setzen(r) } }
        return HStack(spacing: 8) {
            Text(name).font(.geist(13)).foregroundStyle(Color.ink); Spacer()
            knopf("minus", T("Weniger: {n}", ["n": name]), 26) { setze(w - schritt) }
            Text(minuten ? "\(w) " + T("Min.") : "\(w)").font(.geist(13, .halbfett)).monospacedDigit().foregroundStyle(Color.ink).frame(width: 58)
            knopf("plus", T("Mehr: {n}", ["n": name]), 26) { setze(w + schritt) }
        }
    }
    private func knopf(_ symbol: String, _ name: String, _ groesse: CGFloat, _ tu: @escaping () -> Void) -> some View {
        Button(action: tu) { RundSymbol(symbol: symbol, groesse: groesse) }.buttonStyle(.tasten).help(name).accessibilityLabel(name)
    }
}
