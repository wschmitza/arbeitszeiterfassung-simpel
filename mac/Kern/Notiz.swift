// Notizen je Projekt/Unterprojekt: reiner Text, eine Zeile je Punkt. Marken am Zeilenanfang geben die Art an:
// „☐ “ offen, „☑ “ erledigt, „• “ Liste, „1.“ + geschütztes Leerzeichen nummeriert, „# “ Überschrift.
// (Das geschützte Leerzeichen unterscheidet eine Nummer von einem getippten Datum wie „24. Dezember“.)
import Foundation

struct NotizAenderung: Equatable { var bereich: NSRange; var text: String; var cursor: Int } // Positionen in UTF-16 wie NSTextView

enum NotizBefehl: String, CaseIterable {
    case aufgabe, liste, nummern, ueberschrift, text, datum
    var namen: [String] {
        switch self {
        case .aufgabe: return ["to-do", "todo", "aufgabe"]
        case .liste: return ["liste", "list"]
        case .nummern: return ["nummern", "numbers"]
        case .ueberschrift: return ["überschrift", "ueberschrift", "heading"]
        case .text: return ["text"]
        case .datum: return ["datum", "date"]
        }
    }
    /// Der angezeigte Name in der eingestellten Sprache
    var name: String { "/" + (Sprache.aktuell == .en && self != .aufgabe ? namen.last! : namen[0]) }
    var marke: String {
        switch self { case .aufgabe: return Notiz.OFFEN; case .liste: return "• "; case .nummern: return "1.\u{A0}"; case .ueberschrift: return "# "; case .text, .datum: return "" }
    }
}

enum Notiz {
    static let OFFEN = "☐ ", FERTIG = "☑ "

    /// Marke am Anfang einer Zeile, sonst ""
    static func marke(_ zeile: String) -> String {
        zeile.range(of: "^(?:[☐☑•#] |\\d{1,4}\\.\u{A0})", options: .regularExpression).map { String(zeile[$0]) } ?? ""
    }
    /// Zeile um die Position, ohne Umbruch am Ende
    static func zeile(_ t: NSString, _ pos: Int) -> NSRange {
        var a = 0, e = 0
        t.getLineStart(&a, end: nil, contentsEnd: &e, for: NSRange(location: min(pos, t.length), length: 0))
        return NSRange(location: a, length: e - a)
    }

    /// Enter in einer Liste: nächster Punkt; in einem leeren Punkt endet die Liste. nil = gewöhnlicher Umbruch
    static func umbruch(_ text: String, _ auswahl: NSRange) -> NotizAenderung? {
        let t = text as NSString, z = zeile(t, auswahl.location), inhalt = t.substring(with: z), m = marke(inhalt), ab = z.location + m.utf16.count
        guard !m.isEmpty, m != "# ", auswahl.location >= ab else { return nil }
        if inhalt.dropFirst(m.count).allSatisfy(\.isWhitespace) { return NotizAenderung(bereich: z, text: "", cursor: z.location) }
        let naechste = m == FERTIG ? OFFEN : Int(m.dropLast(2)).map { "\($0 + 1).\u{A0}" } ?? m
        return NotizAenderung(bereich: auswahl, text: "\n" + naechste, cursor: auswahl.location + 1 + naechste.utf16.count)
    }
    /// Rücktaste direkt hinter einer Marke entfernt die ganze Marke
    static func ruecktaste(_ text: String, _ auswahl: NSRange) -> NotizAenderung? {
        guard auswahl.length == 0 else { return nil }
        let t = text as NSString, z = zeile(t, auswahl.location), n = marke(t.substring(with: z)).utf16.count
        guard n > 0, auswahl.location > z.location, auswahl.location <= z.location + n else { return nil }
        return NotizAenderung(bereich: NSRange(location: z.location, length: n), text: "", cursor: z.location)
    }
    /// Kästchen abhaken bzw. wieder öffnen
    static func abhaken(_ text: String, _ pos: Int) -> NotizAenderung? {
        let t = text as NSString, z = zeile(t, pos), m = marke(t.substring(with: z))
        guard m == OFFEN || m == FERTIG else { return nil }
        return NotizAenderung(bereich: NSRange(location: z.location, length: 2), text: m == OFFEN ? FERTIG : OFFEN, cursor: pos)
    }

    /// Angefangener Befehl vor dem Cursor: „/“ am Zeilenanfang oder nach einem Leerzeichen, danach nur Buchstaben und Striche
    static func angefangen(_ text: String, _ cursor: Int) -> (bereich: NSRange, treffer: [NotizBefehl])? {
        let t = text as NSString, z = zeile(t, cursor)
        guard cursor <= t.length, cursor > z.location else { return nil }
        let vor = t.substring(with: NSRange(location: z.location, length: cursor - z.location))
        guard let r = vor.range(of: #"(?<![^\s])/[\p{L}-]*$"#, options: .regularExpression) else { return nil }
        let wort = vor[r].dropFirst().lowercased(), b = NSRange(r, in: vor)
        let treffer = NotizBefehl.allCases.filter { $0.namen.contains { $0.hasPrefix(wort) } }
        return treffer.isEmpty ? nil : (NSRange(location: z.location + b.location, length: b.length), treffer)
    }
    /// Vollständig ausgeschriebener Befehl vor dem Cursor (wird mit Leertaste ausgeführt)
    static func ausgeschrieben(_ text: String, _ cursor: Int) -> NotizBefehl? {
        guard let a = angefangen(text, cursor) else { return nil }
        let wort = (text as NSString).substring(with: a.bereich).dropFirst().lowercased()
        return a.treffer.first { $0.namen.contains(wort) }
    }
    /// Ersetzt den Befehlstext: Listenarten gelten für die ganze Zeile, das Datum kommt an die Stelle des Befehls
    static func ausfuehren(_ b: NotizBefehl, _ text: String, _ cursor: Int, _ jetzt: Ms = jetztMs()) -> NotizAenderung? {
        guard let a = angefangen(text, cursor) else { return nil }
        if b == .datum { let d = datum(jetzt); return NotizAenderung(bereich: a.bereich, text: d, cursor: a.bereich.location + d.utf16.count) }
        let t = text as NSString, z = zeile(t, cursor), alt = marke(t.substring(with: z)).utf16.count
        let vor = t.substring(with: NSRange(location: z.location + alt, length: max(0, a.bereich.location - z.location - alt)))
        let nach = t.substring(with: NSRange(location: cursor, length: NSMaxRange(z) - cursor))
        return NotizAenderung(bereich: z, text: b.marke + vor + nach, cursor: z.location + (b.marke + vor).utf16.count)
    }
}

extension Daten {
    /// Notizen gehören zum Unterprojekt, wenn eins gewählt ist, sonst zum Projekt
    var notizZiel: String? { auswahl.unterprojektId ?? auswahl.projektId }
    func zuordnung(notiz id: String) -> Zuordnung? {
        if let u = unterprojekt(id) { return Zuordnung(projektId: u.projektId, unterprojektId: id) }
        return projekt(id).map { Zuordnung(projektId: $0.id) }
    }
}
