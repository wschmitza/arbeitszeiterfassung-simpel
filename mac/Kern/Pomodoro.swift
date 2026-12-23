// Pomodoro-Ablauf ohne Oberfläche: Fokus und Pausen im Wechsel, nach mehreren Runden eine lange Pause.
import Foundation

struct Pomodoro: Codable, Equatable {
    enum Phase: String, Codable { case fokus, kurz, lang }
    struct Regeln: Codable, Equatable { var fokus = 25, kurz = 5, lang = 15, runden = 4; var auto = false, ton = true
        func minuten(_ p: Phase) -> Int { p == .fokus ? fokus : p == .kurz ? kurz : lang }
    }
    var regeln = Regeln()
    var phase = Phase.fokus
    var erledigt = 0 // abgeschlossene Fokuszeiten im laufenden Durchgang
    var ende: Ms? // läuft bis …
    var rest: Ms = 25 * MINUTE // Restzeit, solange nicht gestartet bzw. angehalten
    var tag = "", heute = 0 // abgeschlossene Fokuszeiten am Tag

    var laeuft: Bool { ende != nil }
    var gesamt: Ms { Double(regeln.minuten(phase)) * MINUTE }
    var angefangen: Bool { laeuft || rest < gesamt }
    func verbleibend(_ jetzt: Ms) -> Ms { max(0, ende.map { $0 - jetzt } ?? rest) }
    func anteil(_ jetzt: Ms) -> Double { gesamt > 0 ? min(1, max(0, 1 - verbleibend(jetzt) / gesamt)) : 0 }
    func heuteFertig(_ jetzt: Ms) -> Int { tag == tagSchluessel(jetzt) ? heute : 0 }

    mutating func umschalten(_ jetzt: Ms) { if laeuft { rest = verbleibend(jetzt); ende = nil } else { ende = jetzt + rest } }
    mutating func zurueck() { ende = nil; rest = gesamt } // aktuelle Phase von vorn
    mutating func neuerDurchgang() { phase = .fokus; erledigt = 0; zurueck() }
    /// Weiter zur nächsten Phase. Übersprungene Fokuszeiten zählen nicht.
    mutating func weiter(_ jetzt: Ms, fertig: Bool, starten: Bool) {
        if phase == .fokus {
            if fertig {
                let k = tagSchluessel(jetzt)
                heute = (tag == k ? heute : 0) + 1; tag = k
                erledigt += 1
            }
            phase = fertig && erledigt >= regeln.runden ? .lang : .kurz
        } else {
            if phase == .lang { erledigt = 0 }
            phase = .fokus
        }
        zurueck()
        if starten { ende = jetzt + rest }
    }
    /// Regelmäßig aufrufen; gibt die gerade abgelaufene Phase zurück
    mutating func pruefen(_ jetzt: Ms) -> Phase? {
        guard let e = ende, jetzt >= e else { return nil }
        let alt = phase
        // Nach dem Ruhezustand nicht unbemerkt in die nächste Phase laufen
        weiter(jetzt, fertig: true, starten: regeln.auto && jetzt - e < 5000)
        return alt
    }
    mutating func setzen(_ neu: Regeln) {
        let war = angefangen
        regeln = neu
        if !war { rest = gesamt } // eine angefangene Phase läuft mit ihrer alten Länge zu Ende
    }
}
