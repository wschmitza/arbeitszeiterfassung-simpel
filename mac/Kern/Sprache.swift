// Deutsch/Englisch: Der deutsche Text ist der Schlüssel, en.json (aus js/sprache.js erzeugt, siehe werkzeuge/sprache.mjs)
// enthält die Übersetzung; fehlt sie, bleibt Deutsch.
import Foundation

/// Findet die Ressourcen des eigenen Bündels (App, Widget oder Tests).
final class Anker {}
let buendel = Bundle(for: Anker.self)

enum Sprache: String {
    case de, en

    /// Gespeichert als kleine Datei neben den Daten, damit auch das Widget sie kennt.
    private static var datei: URL { Speicher.ordner.appendingPathComponent("sprache") }
    static var aktuell: Sprache = gespeichert()
    static func gespeichert() -> Sprache {
        if let s = try? String(contentsOf: datei, encoding: .utf8), let w = Sprache(rawValue: s) { return w }
        return Locale.preferredLanguages.first?.hasPrefix("de") ?? true ? .de : .en
    }
    static func setzen(_ s: Sprache) { aktuell = s; try? Speicher.schreiben(Data(s.rawValue.utf8), nach: datei) }

    static let englisch: [String: String] = {
        guard let u = buendel.url(forResource: "en", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: d)) ?? [:]
    }()
}

func T(_ text: String, _ werte: [String: Any] = [:]) -> String {
    var s = Sprache.aktuell == .en ? Sprache.englisch[text] ?? text : text
    for (k, v) in werte { s = s.replacingOccurrences(of: "{\(k)}", with: "\(v)") }
    return s
}

/// Am Knopf festgelegtes Hell/Dunkel als kleine Datei neben den Daten, damit das Widget der App folgt; ohne Datei gilt das System
enum Thema {
    private static var datei: URL { Speicher.ordner.appendingPathComponent("thema") }
    static func gespeichert() -> String? { (try? String(contentsOf: datei, encoding: .utf8)).flatMap { ["light", "dark"].contains($0) ? $0 : nil } }
    /// true, wenn sich etwas geändert hat
    static func setzen(_ t: String?) -> Bool {
        guard t != gespeichert() else { return false }
        if let t { try? Speicher.schreiben(Data(t.utf8), nach: datei) } else { try? FileManager.default.removeItem(at: datei) }
        return true
    }
}
