// PDF-Bericht im Aufbau der iPhone-App: Übersicht, Kontingente, Überstunden, Einträge.
import AppKit

private let ORANGE = NSColor(srgbRed: 1, green: 106 / 255, blue: 61 / 255, alpha: 1)
private let ROT = NSColor(srgbRed: 217 / 255, green: 72 / 255, blue: 15 / 255, alpha: 1)

private struct Zelle { var text: String; var fett = false; var farbe = NSColor.black
    init(_ text: String, fett: Bool = false, farbe: NSColor = .black) { self.text = text; self.fett = fett; self.farbe = farbe }
}
private struct Spalte { var breite: CGFloat; var rechts = false }

private final class Blatt {
    let seite = CGRect(x: 0, y: 0, width: 595.3, height: 841.9)
    let links: CGFloat = 51, breite: CGFloat = 493, unten: CGFloat = 790
    var y: CGFloat = 0
    private let ctx: CGContext, seitenzahl: Int
    private(set) var nummer = 0

    init(_ ctx: CGContext, seiten: Int) { self.ctx = ctx; seitenzahl = seiten; neueSeite() }

    func neueSeite() {
        if nummer > 0 { ctx.endPDFPage() }
        ctx.beginPDFPage(nil); nummer += 1
        ctx.translateBy(x: 0, y: seite.height); ctx.scaleBy(x: 1, y: -1)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        text(T("Seite {i} von {n}", ["i": nummer, "n": seitenzahl]), x: links, y: 806, breite: breite, groesse: 8, farbe: .gray, rechts: true)
        y = 54
    }
    func ende() { ctx.endPDFPage() }

    private func satz(_ s: String, _ groesse: CGFloat, fett: Bool, farbe: NSColor, rechts: Bool) -> NSAttributedString {
        let p = NSMutableParagraphStyle(); p.alignment = rechts ? .right : .left
        return NSAttributedString(string: s, attributes: [.font: NSFont(name: fett ? "Helvetica-Bold" : "Helvetica", size: groesse)!, .foregroundColor: farbe, .paragraphStyle: p])
    }
    @discardableResult
    func text(_ s: String, x: CGFloat, y: CGFloat, breite: CGFloat, groesse: CGFloat, fett: Bool = false, farbe: NSColor = .black, rechts: Bool = false, zeichnen: Bool = true) -> CGFloat {
        let a = satz(s, groesse, fett: fett, farbe: farbe, rechts: rechts)
        let h = ceil(a.boundingRect(with: CGSize(width: breite, height: 5000), options: [.usesLineFragmentOrigin]).height)
        if zeichnen { a.draw(with: CGRect(x: x, y: y, width: breite, height: h), options: [.usesLineFragmentOrigin]) }
        return h
    }
    func titel(_ s: String, _ stand: String = "") {
        if y > unten - 70 { neueSeite() } // Titel nicht allein am Seitenende
        text(s, x: links, y: y, breite: breite, groesse: 12, fett: true)
        let b = satz(s, 12, fett: true, farbe: .black, rechts: false).size().width
        text(stand, x: links + b + 8, y: y + 2.5, breite: breite - b - 8, groesse: 9, farbe: .darkGray)
        y += 19
    }
    private func linie(_ staerke: CGFloat, _ farbe: NSColor) {
        ctx.setStrokeColor(farbe.cgColor); ctx.setLineWidth(staerke)
        ctx.move(to: CGPoint(x: links, y: y)); ctx.addLine(to: CGPoint(x: links + breite, y: y)); ctx.strokePath()
    }
    private func zeile(_ z: [Zelle], _ spalten: [Spalte]) {
        let rand: CGFloat = 5
        func lauf(_ zeichnen: Bool) -> CGFloat {
            var x = links, h: CGFloat = 0
            for (c, s) in zip(z, spalten) { h = max(h, text(c.text, x: x + rand, y: y + 4, breite: s.breite - 2 * rand, groesse: 10, fett: c.fett, farbe: c.farbe, rechts: s.rechts, zeichnen: zeichnen)); x += s.breite }
            return h + 9
        }
        let h = lauf(false)
        if y + h > unten { neueSeite(); kopfzeile?() }
        _ = lauf(true); y += h
    }
    private var kopfzeile: (() -> Void)?
    func tabelle(_ spalten: [Spalte], kopf: [String], _ zeilen: [[Zelle]], fuss: [Zelle]? = nil) {
        let k = { [unowned self] in zeile(kopf.map { Zelle($0, fett: true) }, spalten); linie(1.2, .black) }
        k(); kopfzeile = k
        for z in zeilen { zeile(z, spalten); linie(0.5, NSColor(white: 0.82, alpha: 1)) }
        if let fuss { linie(1.4, .black); zeile(fuss, spalten) }
        kopfzeile = nil; y += 22
    }
}

func pdf(_ b: Bericht, _ d: Daten) -> Data {
    let seiten = zeichnen(b, d, seiten: 0).seiten // erster Durchgang nur zum Zählen
    return zeichnen(b, d, seiten: seiten).daten
}

private func zeichnen(_ b: Bericht, _ d: Daten, seiten: Int) -> (daten: Data, seiten: Int) {
    let ziel = NSMutableData()
    var box = CGRect(x: 0, y: 0, width: 595.3, height: 841.9)
    let ctx = CGContext(consumer: CGDataConsumer(data: ziel)!, mediaBox: &box, [kCGPDFContextTitle: b.z.titel] as CFDictionary)!
    let vorher = NSGraphicsContext.current
    defer { NSGraphicsContext.current = vorher }
    let s = Blatt(ctx, seiten: seiten)
    s.y += s.text(T("Arbeitszeiten {t}", ["t": b.z.titel]), x: s.links, y: s.y, breite: s.breite, groesse: 18, fett: true) + 4
    s.text("\(b.z.unter)\(datum(b.z.von)) – \(datum(b.letzterTag))" + T(" · erstellt am {d}", ["d": datum(jetztMs())]), x: s.links, y: s.y, breite: s.breite, groesse: 10, farbe: .darkGray)
    s.y += 32

    s.titel(T("Übersicht"))
    var zeilen: [[Zelle]] = [], letzter: String?
    for g in b.zeilen {
        if g.projekt != letzter {
            let summe = b.zeilen.filter { $0.projekt == g.projekt }.reduce(0) { $0 + $1.ms }
            zeilen.append([Zelle(g.projekt, fett: true, farbe: g.offen ? ORANGE : .black), Zelle(g.kunde, farbe: .darkGray), Zelle(dauer(summe), fett: true)])
            letzter = g.projekt
        }
        if !g.unter.isEmpty { zeilen.append([Zelle("    " + g.unter), Zelle(""), Zelle(dauer(g.ms))]) }
    }
    s.tabelle([.init(breite: 250), .init(breite: 163), .init(breite: 80, rechts: true)], kopf: [T("Projekt / Unterprojekt"), T("Kunde"), T("Stunden")], zeilen,
              fuss: [Zelle(T("Summe"), fett: true), Zelle(""), Zelle(dauer(b.summe) + " h", fett: true)])

    if !b.kontingente.isEmpty {
        s.titel(T("Kontingente"), T("Stand {d}, erfasst im gesamten Leistungszeitraum", ["d": datum(jetztMs())]))
        s.tabelle([.init(breite: 153), .init(breite: 145), .init(breite: 70, rechts: true), .init(breite: 62, rechts: true), .init(breite: 63, rechts: true)],
                  kopf: [T("Projekt"), T("Leistungszeitraum"), T("Kontingent"), T("erfasst"), T("Rest")],
                  b.kontingente.map { k in [Zelle(k.p.name + (k.kunde.isEmpty ? "" : "\n" + k.kunde)), Zelle(k.zeitraum.isEmpty ? "–" : k.zeitraum), Zelle(k.stand.soll.map { dauer($0) + " h" } ?? "–"),
                                            Zelle(dauer(k.stand.ms) + " h"), Zelle(k.stand.soll == nil ? "–" : Bericht.rest(k.stand) + " h", fett: true, farbe: (k.stand.rest ?? 0) < 0 ? ROT : .black)] })
    }
    if let k = b.konto {
        s.titel(T("Überstunden"), T("Konto ab {a}, Stand {b}", ["a": datum(tagBeginn(k.ab)), "b": datum(jetztMs())]))
        s.tabelle(Array(repeating: Spalte(breite: 123.25, rechts: true), count: 4), kopf: [T("Soll"), T("Ist"), T("Saldo im Zeitraum"), T("Kontostand gesamt")],
                  [[Zelle(dauer(k.u.soll) + " h"), Zelle(dauer(k.u.ist) + " h"), Zelle(vorzeichen(k.u.saldo) + " h"), Zelle(vorzeichen(k.stand) + " h", fett: true)]])
        if !k.frei.isEmpty {
            s.y -= 14
            s.y += s.text(T("Freie Tage: {x}", ["x": k.frei.joined(separator: ", ")]), x: s.links + 5, y: s.y, breite: s.breite - 10, groesse: 9, farbe: .darkGray) + 18
        }
    }
    s.titel(T("Einträge"))
    s.tabelle([.init(breite: 78), .init(breite: 135), .init(breite: 220), .init(breite: 60, rechts: true)], kopf: [T("Datum"), T("Zeit"), T("Zuordnung"), T("Dauer")],
              b.eintraege.map { e in [Zelle(datum(e.start)), Zelle(Bericht.zeit(e)), Zelle(d.bezeichnung(e), farbe: e.projektId == nil ? ORANGE : .black), Zelle(dauer(e.netto))] })
    s.ende(); ctx.closePDF()
    return (ziel as Data, s.nummer)
}
