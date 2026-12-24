// Datenmodell – gleiches JSON-Format wie die iPhone-App (js/daten.js, `zeiterfassung.v1`), damit Sicherungen
// in beide Richtungen passen und ein späterer Abgleich ohne Umrechnung auskommt.
import Foundation

typealias Ms = Double // Zeiten in ms seit 1970 bzw. Dauern in ms, wie in JavaScript

let MINUTE: Ms = 60e3, STUNDE: Ms = 3600e3

func jetztMs() -> Ms { (Date().timeIntervalSince1970 * 1000).rounded() }
func neueId() -> String { UUID().uuidString.lowercased() }

struct Kunde: Codable, Identifiable, Equatable { var id: String; var name: String }

struct Projekt: Codable, Identifiable, Equatable, Kontingentiert {
    var id: String
    var kundeId: String?
    var name: String
    var von: String? // Leistungszeitraum 'JJJJ-MM-TT'
    var bis: String?
    var kontingent: Double? // Stunden insgesamt
    var kontingentTag: Double? // Stunden je Tag, Woche (Mo–So), Monat
    var kontingentWoche: Double?
    var kontingentMonat: Double?
}

struct Unterprojekt: Codable, Identifiable, Equatable, Kontingentiert {
    var id: String
    var projektId: String
    var name: String
    var kontingent: Double?
    var kontingentTag: Double? // Stunden je Tag, Woche (Mo–So), Monat
    var kontingentWoche: Double?
    var kontingentMonat: Double?
}

/// Frist eines Stundenkontingents (FRISTEN in js/daten.js)
enum Frist: String, CaseIterable { case gesamt, tag, woche, monat }
protocol Kontingentiert {
    var kontingent: Double? { get set }
    var kontingentTag: Double? { get set }
    var kontingentWoche: Double? { get set }
    var kontingentMonat: Double? { get set }
}
extension Kontingentiert {
    subscript(_ f: Frist) -> Double? {
        get { switch f { case .gesamt: return kontingent; case .tag: return kontingentTag; case .woche: return kontingentWoche; case .monat: return kontingentMonat } }
        set { switch f { case .gesamt: kontingent = newValue; case .tag: kontingentTag = newValue; case .woche: kontingentWoche = newValue; case .monat: kontingentMonat = newValue } }
    }
}

protocol Zugeordnet {
    var projektId: String? { get set }
    var unterprojektId: String? { get set }
}

struct Zuordnung: Codable, Equatable, Zugeordnet { var projektId: String?; var unterprojektId: String? }

struct Eintrag: Codable, Identifiable, Equatable, Zugeordnet {
    var id: String
    var start: Ms
    var ende: Ms
    var projektId: String?
    var unterprojektId: String?
    var ort: String?
    var pause: Ms? // abzuziehende Pausen
    var netto: Ms { ende - start - (pause ?? 0) }
}

struct Laufend: Codable, Equatable, Zugeordnet {
    var id: String
    var start: Ms
    var projektId: String?
    var unterprojektId: String?
    var ort: String?
    var gewaehlt: Ms?
    var pause: Ms?
    var pauseSeit: Ms? // gerade in Pause
    func pausen(_ jetzt: Ms) -> Ms { (pause ?? 0) + (pauseSeit.map { jetzt - $0 } ?? 0) }
    func netto(_ jetzt: Ms) -> Ms { jetzt - start - pausen(jetzt) }
}

struct Ort: Codable, Identifiable, Equatable { var id: String; var name: String; var lat: Double; var lon: Double; var radius: Double }
struct Konto: Codable, Equatable { var ab: String; var start: Ms }

struct Daten: Codable, Equatable {
    var version = 1
    var kunden: [Kunde] = []
    var projekte: [Projekt] = []
    var unterprojekte: [Unterprojekt] = []
    var eintraege: [Eintrag] = []
    var laufend: Laufend?
    var auswahl = Zuordnung()
    var orte: [Ort] = [] // nur iPhone; bleibt für Sicherung und Abgleich erhalten
    var auto = true
    var konto: Konto?
    var frei: [String: String] = [:] // 'JJJJ-MM-TT' → urlaub | krank | feiertag
    var soll: [Double?]? // Mo…So
    var notizen: [String: String] = [:] // Text je Projekt- bzw. Unterprojekt-ID
    var zeitraum = "w0"
    var gesichert: Ms?

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        guard version == 1 else { throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription: "unbekannte Version") }
        kunden = try c.decode([Kunde].self, forKey: .kunden)
        projekte = try c.decode([Projekt].self, forKey: .projekte)
        unterprojekte = try c.decode([Unterprojekt].self, forKey: .unterprojekte)
        eintraege = try c.decode([Eintrag].self, forKey: .eintraege)
        orte = try c.decode([Ort].self, forKey: .orte)
        laufend = try c.decodeIfPresent(Laufend.self, forKey: .laufend)
        auswahl = try c.decodeIfPresent(Zuordnung.self, forKey: .auswahl) ?? Zuordnung()
        auto = try c.decodeIfPresent(Bool.self, forKey: .auto) ?? true
        konto = try c.decodeIfPresent(Konto.self, forKey: .konto)
        frei = try c.decodeIfPresent([String: String].self, forKey: .frei) ?? [:]
        notizen = try c.decodeIfPresent([String: String].self, forKey: .notizen) ?? [:]
        soll = try c.decodeIfPresent([Double?].self, forKey: .soll)
        if let s = soll, s.count != 7 { soll = Array((s + Array(repeating: nil, count: 7)).prefix(7)) }
        zeitraum = try c.decodeIfPresent(String.self, forKey: .zeitraum) ?? "w0"
        gesichert = try c.decodeIfPresent(Ms.self, forKey: .gesichert)
        if konto == nil, soll?.contains(where: { ($0 ?? 0) > 0 }) == true { konto = Konto(ab: tagSchluessel(jetztMs()), start: 0) }
    }

    /// Liest eine Sicherung oder die eigene Datei; ältere Sicherungen mit reiner Kundenzuordnung werden wie in js/daten.js umgestellt.
    static func lesen(_ json: Data) throws -> Daten {
        guard var o = try JSONSerialization.jsonObject(with: json) as? [String: Any] else { throw CocoaError(.fileReadCorruptFile) }
        func alt(_ z: Any?) -> Bool { guard let z = z as? [String: Any] else { return false }; return z["kundeId"] is String && !(z["projektId"] is String) }
        let eintraege = o["eintraege"] as? [[String: Any]] ?? []
        guard eintraege.contains(where: alt) || alt(o["laufend"]) || alt(o["auswahl"]) else { return try JSONDecoder().decode(Daten.self, from: json) }
        let kunden = o["kunden"] as? [[String: Any]] ?? []
        var projekte = o["projekte"] as? [[String: Any]] ?? []
        func neu(_ z: [String: Any]) -> [String: Any] {
            guard alt(z), let k = z["kundeId"] as? String else { return z }
            let name = kunden.first { $0["id"] as? String == k }?["name"] as? String ?? "Projekt"
            var z = z
            if let p = projekte.first(where: { $0["kundeId"] as? String == k && $0["name"] as? String == name }) { z["projektId"] = p["id"] }
            else { let id = neueId(); projekte.append(["id": id, "kundeId": k, "name": name]); z["projektId"] = id }
            z["unterprojektId"] = nil
            return z
        }
        o["eintraege"] = eintraege.map(neu)
        for k in ["laufend", "auswahl"] { if let z = o[k] as? [String: Any] { o[k] = neu(z) } }
        o["projekte"] = projekte
        return try JSONDecoder().decode(Daten.self, from: JSONSerialization.data(withJSONObject: o))
    }

    func json(lesbar: Bool = false) throws -> Data {
        let e = JSONEncoder(); e.outputFormatting = lesbar ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes] : [.sortedKeys, .withoutEscapingSlashes]
        return try e.encode(self)
    }
}
