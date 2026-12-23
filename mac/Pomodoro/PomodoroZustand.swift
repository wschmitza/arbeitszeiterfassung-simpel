// Zustand des Pomodoro-Timers in der Menüleiste; übersteht einen Neustart der App.
import SwiftUI
import ServiceManagement

@MainActor @Observable
final class PomodoroZustand {
    static let einer = PomodoroZustand()
    private static let SCHLUESSEL = "pomodoro"

    private(set) var p: Pomodoro
    private(set) var jetzt = jetztMs()
    private(set) var beimAnmelden = SMAppService.mainApp.status == .enabled
    @ObservationIgnored private var uhrwerk: Timer?
    @ObservationIgnored private var wach: NSObjectProtocol?

    private init() {
        p = UserDefaults.standard.data(forKey: Self.SCHLUESSEL).flatMap { try? JSONDecoder().decode(Pomodoro.self, from: $0) } ?? Pomodoro()
        antreiben()
    }
    func tu(_ f: (inout Pomodoro) -> Void) {
        jetzt = jetztMs(); f(&p); sichern(); antreiben()
        if p.laeuft { Mitteilung.erlaubnisHolen() }
    }
    private func sichern() { UserDefaults.standard.set(try? JSONEncoder().encode(p), forKey: Self.SCHLUESSEL) }

    /// Der Takt läuft nur, solange der Timer läuft
    private func antreiben() {
        if p.laeuft, uhrwerk == nil {
            // Verhindert, dass macOS die App im Hintergrund drosselt und das Signal zu spät kommt
            wach = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Pomodoro")
            let t = Timer(timeInterval: 0.5, repeats: true) { _ in MainActor.assumeIsolated { PomodoroZustand.einer.tick() } }
            RunLoop.main.add(t, forMode: .common); uhrwerk = t
        } else if !p.laeuft {
            uhrwerk?.invalidate(); uhrwerk = nil
            if let wach { ProcessInfo.processInfo.endActivity(wach) }; wach = nil
        }
    }
    private func tick() {
        jetzt = jetztMs()
        guard let fertig = p.pruefen(jetzt) else { return }
        sichern(); antreiben()
        if p.regeln.ton { NSSound(named: fertig == .fokus ? "Glass" : "Hero")?.play() }
        Mitteilung.senden(fertig == .fokus ? T("Fokuszeit geschafft") : T("Pause vorbei"),
                          fertig == .fokus ? T("Jetzt {m} Min. Pause.", ["m": p.regeln.minuten(p.phase)]) : T("Weiter mit {m} Min. Fokus.", ["m": p.regeln.fokus]))
    }
    func anmeldenSetzen(_ an: Bool) {
        do { if an { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch { NSSound.beep() }
        beimAnmelden = SMAppService.mainApp.status == .enabled
    }
    /// Restzeit m:ss, aufgerundet (bei 25 Min. beginnt die Anzeige mit 25:00)
    var restText: String { let s = Int((p.verbleibend(jetzt) / 1000).rounded(.up)); return "\(s / 60):\(zwei(s % 60))" }
}
