// Zusammenführen zweier Stände (Mac und iPhone). Gleiche Regeln wie js/zusammen.js, dort auch die Erklärung;
// gemeinsame Prüfwerte aus werkzeuge/abgleich.mjs. Gearbeitet wird auf dem JSON, damit beide Seiten Feld für Feld gleich rechnen.
import Foundation

enum Json: Codable, Equatable {
    case null, ja(Bool), zahl(Double), text(String), liste([Json]), objekt([String: Json])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let x = try? c.decode(Bool.self) { self = .ja(x) }
        else if let x = try? c.decode(Double.self) { self = .zahl(x) }
        else if let x = try? c.decode(String.self) { self = .text(x) }
        else if let x = try? c.decode([Json].self) { self = .liste(x) }
        else { self = .objekt(try c.decode([String: Json].self)) }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .ja(let x): try c.encode(x)
        case .zahl(let x): try c.encode(x)
        case .text(let x): try c.encode(x)
        case .liste(let x): try c.encode(x)
        case .objekt(let x): try c.encode(x)
        }
    }
    var felder: Satz { if case .objekt(let x) = self { x } else { [:] } }
    var elemente: [Json] { if case .liste(let x) = self { x } else { [] } }
    var text: String? { if case .text(let x) = self { x } else { nil } }
    var zahl: Double? { if case .zahl(let x) = self { x } else { nil } }
    /// Ohne leere Felder: null und fehlend bedeuten dasselbe (in Listen bleibt null stehen)
    var sauber: Json {
        switch self {
        case .liste(let x): .liste(x.map(\.sauber))
        case .objekt(let x): .objekt(x.filter { $0.value != .null }.mapValues(\.sauber))
        default: self
        }
    }
}
typealias Satz = [String: Json]
extension Satz {
    var id: String { self["id"]?.text ?? "" }
    func liste(_ k: String) -> [Satz] { self[k]?.elemente.map(\.felder) ?? [] }
    func satz(_ k: String) -> Satz? { self[k].map(\.felder) }
}

extension Daten {
    private static let nurHier = ["zeitraum", "gesichert"] // gelten je Gerät
    /// Der Teil der Daten, der abgeglichen wird
    func nutzlast() throws -> Satz {
        try JSONDecoder().decode(Json.self, from: json()).sauber.felder.filter { !Self.nurHier.contains($0.key) }
    }
    /// Übernimmt Abgeglichenes; was nur dieses Gerät betrifft, bleibt
    func mit(nutzlast m: Satz) throws -> Daten {
        var d = try Daten.lesen(JSONEncoder().encode(m))
        d.zeitraum = zeitraum; d.gesichert = gesichert
        return d
    }
}

enum Zusammen {
    private static let zuordnung = ["projektId", "unterprojektId"]
    private static let gruppen: [String: [[String]]] = ["eintraege": [["start", "ende", "pause"], zuordnung], "laufend": [["pause", "pauseSeit"], zuordnung + ["gewaehlt"]]]
    private static let listen = ["kunden", "projekte", "unterprojekte", "eintraege", "orte"]

    private static func wert(_ b: Json?, _ l: Json?, _ r: Json?, fern: Bool = false) -> Json? {
        if l == r || b == r { return l }
        if b == l { return r }
        return l == nil ? r : r == nil ? l : fern ? r : l
    }
    private static func namen(_ a: Satz?, _ b: Satz?) -> [String] { Array(Set((a ?? [:]).keys).union((b ?? [:]).keys)) }
    private static func karte(_ b: Json?, _ l: Json?, _ r: Json?, fern: Bool = false) -> Json {
        var aus = Satz()
        for k in namen(l?.felder, r?.felder) { aus[k] = wert(b?.felder[k], l?.felder[k], r?.felder[k], fern: fern) }
        return .objekt(aus)
    }
    private static func felder(_ b: Satz, _ l: Satz, _ r: Satz, _ gruppen: [[String]]) -> Satz {
        func teil(_ x: Satz, _ g: [String]) -> Json { .objekt(x.filter { g.contains($0.key) }) }
        var aus = Satz()
        let einzeln = namen(l, r).filter { k in !gruppen.contains { $0.contains(k) } }.map { [$0] }
        for g in gruppen + einzeln { aus.merge(wert(teil(b, g), teil(l, g), teil(r, g))!.felder) { $1 } }
        return aus
    }
    private static func saetze(_ b: [Satz], _ l: [Satz], _ r: [Satz], _ gruppen: [[String]]) -> [Satz] {
        func nach(_ x: [Satz]) -> [String: Satz] { Dictionary(x.map { ($0.id, $0) }) { $1 } }
        let B = nach(b), L = nach(l), R = nach(r)
        var gesehen = Set<String>(), aus: [Satz] = []
        for id in (r + l).map(\.id) where gesehen.insert(id).inserted {
            let x = B[id]
            if let y = L[id], let z = R[id] { aus.append(felder(x ?? [:], y, z, gruppen)) }
            else if let y = L[id] ?? R[id], x == nil || x != y { aus.append(y) } // neu oder drüben geändert; sonst gelöscht
        }
        return aus
    }
    /// Beendet einen laufenden Eintrag; nil, wenn er zu kurz ist
    private static func beendet(_ l: Satz, _ ende: Ms) -> Satz? {
        let ende = min(ende, l["pauseSeit"]?.zahl ?? ende)
        if ende - (l["start"]?.zahl ?? 0) - (l["pause"]?.zahl ?? 0) < MIN_EINTRAG_MS { return nil }
        var e = l; e["gewaehlt"] = nil; e["pauseSeit"] = nil; e["ende"] = .zahl(ende)
        return e
    }

    /// b: letzter gemeinsamer Stand oder nil, l: dieses Gerät, r: das andere (jeweils als `nutzlast`)
    static func fuehren(_ b: Satz?, _ l: Satz, _ r: Satz, notizenFern: Bool = false) -> Satz {
        func leer(_ d: Satz) -> Bool { d.liste("eintraege").isEmpty && d.liste("projekte").isEmpty }
        // Plötzlich leere Daten sind ein Verlust, kein Auftrag, überall zu löschen
        var b = b ?? [:]
        if !b.liste("eintraege").isEmpty, leer(l) || leer(r) { b = [:] }
        var m = Satz(), L: [String: [Satz]] = [:]
        for k in namen(l, r) where !(listen + ["laufend", "auswahl", "frei", "notizen"]).contains(k) { m[k] = wert(b[k], l[k], r[k]) }
        for k in listen { L[k] = saetze(b.liste(k), l.liste(k), r.liste(k), gruppen[k] ?? []) }
        m["frei"] = karte(b["frei"], l["frei"], r["frei"]); m["notizen"] = karte(b["notizen"], l["notizen"], r["notizen"], fern: notizenFern)
        var auswahl = wert(b["auswahl"], l["auswahl"], r["auswahl"])?.felder ?? [:]

        // Es läuft höchstens ein Eintrag; ein bereits beendeter läuft nicht weiter
        let fertig = Set(L["eintraege"]!.map(\.id))
        var lauf = [wert(b["laufend"], l["laufend"], r["laufend"])?.felder]
        if let x = l.satz("laufend"), let y = r.satz("laufend"), x != y, b.satz("laufend") != x, b.satz("laufend") != y {
            let a = b.satz("laufend") ?? [:]
            lauf = x.id == y.id ? [felder(a.id == x.id ? a : [:], x, y, gruppen["laufend"]!)] : [x, y]
        }
        let uebrig = lauf.compactMap { $0 }.filter { !fertig.contains($0.id) }.sorted { ($0["start"]?.zahl ?? 0, $0.id) < ($1["start"]?.zahl ?? 0, $1.id) }
        if uebrig.count == 2 { // auf beiden Geräten gestartet: der ältere endet, wo der neuere beginnt
            if let e = beendet(uebrig[0], uebrig[1]["start"]?.zahl ?? 0) { L["eintraege"]!.append(e) }
            auswahl = uebrig[1].filter { zuordnung.contains($0.key) }
        }

        // Verweise auf hier Gelöschtes: wiederherstellen, wenn drüben noch darauf gebucht wurde
        func da(_ liste: String, _ id: String?) -> Bool { id == nil || L[liste]!.contains { $0.id == id } }
        func holen(_ liste: String, _ id: String?) -> Bool {
            if da(liste, id) { return true }
            for d in [l, r, b] { if let x = d.liste(liste).first(where: { $0.id == id }) { L[liste]!.append(x); return true } }
            return false
        }
        func pruefen(_ z: Satz) -> Satz {
            var z = z
            if !holen("projekte", z["projektId"]?.text) { z["projektId"] = nil }
            if !holen("unterprojekte", z["unterprojektId"]?.text) { z["unterprojektId"] = nil }
            return z
        }
        L["eintraege"] = L["eintraege"]!.map(pruefen)
        if let x = uebrig.last { m["laufend"] = .objekt(pruefen(x)) }
        L["unterprojekte"] = L["unterprojekte"]!.filter { holen("projekte", $0["projektId"]?.text) }
        L["projekte"] = L["projekte"]!.map { p in var p = p; if !holen("kunden", p["kundeId"]?.text) { p["kundeId"] = nil }; return p }
        if !da("projekte", auswahl["projektId"]?.text) { auswahl = [:] } else if !da("unterprojekte", auswahl["unterprojektId"]?.text) { auswahl["unterprojektId"] = nil }
        m["auswahl"] = .objekt(auswahl)
        for k in listen { m[k] = .liste(L[k]!.map { .objekt($0) }) }
        return m
    }

    /// Erstes Koppeln: getrennt angelegte Kunden, Projekte und Unterprojekte mit gleichem Namen werden eins.
    /// Gibt den eigenen Stand mit den Kennungen des anderen Geräts zurück.
    static func namenAngleichen(_ l: Satz, _ r: Satz) -> Satz {
        var neu: [String: String] = [:]
        func klein(_ s: Satz) -> String { (s["name"]?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        func suchen(_ liste: String, _ passt: (Satz, Satz) -> Bool) {
            var vergeben = Set(l.liste(liste).map(\.id))
            let R = r.liste(liste)
            for x in l.liste(liste) where !R.contains(where: { $0.id == x.id }) {
                if let y = R.first(where: { klein($0) == klein(x) && passt(x, $0) && !vergeben.contains($0.id) }) { neu[x.id] = y.id; vergeben.insert(y.id) }
            }
        }
        suchen("kunden") { _, _ in true }; suchen("projekte") { _, _ in true }
        suchen("unterprojekte") { x, z in let p = x["projektId"]?.text ?? ""; return neu[p] ?? p == z["projektId"]?.text }
        if neu.isEmpty { return l }
        func um(_ o: Satz) -> Satz {
            var o = o
            for k in ["id", "kundeId", "projektId", "unterprojektId"] { if let a = o[k]?.text, let n = neu[a] { o[k] = .text(n) } }
            return o
        }
        var aus = l
        for k in ["kunden", "projekte", "unterprojekte", "eintraege"] { aus[k] = .liste(l.liste(k).map { .objekt(um($0)) }) }
        for k in ["auswahl", "laufend"] { aus[k] = l.satz(k).map { .objekt(um($0)) } }
        aus["notizen"] = .objekt(Dictionary((l.satz("notizen") ?? [:]).map { (neu[$0.key] ?? $0.key, $0.value) }) { a, _ in a })
        return aus
    }
}
