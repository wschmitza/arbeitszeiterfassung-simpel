// Zeichnet das Widget und das PDF als Dateien zur Ansicht (Ordner aus ZEIT_BILDER).
import SwiftUI
import XCTest

final class BilderTests: XCTestCase {
    @MainActor func testBilder() throws {
        guard let o = ProcessInfo.processInfo.environment["ZEIT_BILDER"] else { throw XCTSkip("kein Zielordner") }
        Sprache.aktuell = .de
        var d = Daten()
        let t = jetztMs()
        d.projekte = [Projekt(id: "p", name: "Website-Relaunch"), Projekt(id: "q", name: "Intern")]
        d.unterprojekte = [Unterprojekt(id: "u", projektId: "p", name: "Konzeption")]
        d.auswahl = Zuordnung(projektId: "p", unterprojektId: "u")
        var lauf = d; lauf.laufend = Laufend(id: "l", start: t - 37 * MINUTE, projektId: "p", unterprojektId: "u")
        var pause = lauf; pause.laufend!.pauseSeit = t - 5 * MINUTE
        for (schema, s) in [(ColorScheme.light, "hell"), (.dark, "dunkel")] {
            for (name, x) in [("bereit", d), ("laeuft", lauf), ("pause", pause)] {
                for (gross, w, h) in [(false, 344.0, 164.0), (true, 344.0, 360.0)] {
                    let r = ImageRenderer(content: WidgetAnsicht(stand: ZeitStand(date: Date(), daten: x), gross: gross).frame(width: w, height: h).background(Color.bg).environment(\.colorScheme, schema))
                    r.scale = 2
                    let bild = try XCTUnwrap(r.nsImage?.tiffRepresentation.flatMap(NSBitmapImageRep.init)?.representation(using: .png, properties: [:]))
                    try bild.write(to: URL(fileURLWithPath: "\(o)/widget-\(gross ? "gross" : "mittel")-\(name)-\(s).png"))
                }
            }
        }
        // In der App festgelegtes Hell/Dunkel schlägt das des Systems
        func bild(_ thema: String?, _ system: ColorScheme) throws -> Data {
            try XCTUnwrap(ImageRenderer(content: WidgetAnsicht(stand: ZeitStand(date: date(t), daten: d, thema: thema), gross: false).frame(width: 344, height: 164).environment(\.colorScheme, system)).nsImage?.tiffRepresentation)
        }
        XCTAssertEqual(try bild("dark", .light), try bild(nil, .dark)); XCTAssertEqual(try bild("light", .dark), try bild(nil, .light)); XCTAssertNotEqual(try bild(nil, .light), try bild(nil, .dark))
        XCTAssertNotNil(NSFont(name: "Geist-SemiBold", size: 12), "Schrift geladen")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: buendel.url(forResource: "vergleich", withExtension: "json")!)) as! [String: Any]
        var v = try Daten.lesen(JSONSerialization.data(withJSONObject: json["daten"]!)); v.zeitraum = "w0"
        for i in 0..<60 { var e = v.eintraege[3 + i % 3]; e.id = "x\(i)"; v.eintraege.append(e) } // Seitenumbruch
        try pdf(v.bericht(json["jetzt"] as! Double), v).write(to: URL(fileURLWithPath: "\(o)/bericht.pdf"))
    }
}
