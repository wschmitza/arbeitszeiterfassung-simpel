import XCTest

final class KernTests: XCTestCase {
    struct Vergleich: Decodable { struct Fall: Decodable { var csv: String; var md: String; var name: String }
        var jetzt: Ms; var kontostand: Ms; var kontingent: Ms; var netto: Ms; var fristen: [Ms]; var unter: [[Ms]]; var faelle: [String: Fall] }
    var v: Vergleich!, d: Daten!

    override func setUpWithError() throws {
        zeitzone = TimeZone(identifier: "Europe/Berlin")!
        Sprache.aktuell = .de
        let json = try Data(contentsOf: buendel.url(forResource: "vergleich", withExtension: "json")!)
        v = try JSONDecoder().decode(Vergleich.self, from: json)
        let o = try JSONSerialization.jsonObject(with: json) as! [String: Any]
        d = try Daten.lesen(JSONSerialization.data(withJSONObject: o["daten"]!))
    }

    /// Dieselben Ergebnisse wie die iPhone-App
    func testGleichWieIPhone() {
        XCTAssertEqual(d.kontostand(v.jetzt), v.kontostand)
        XCTAssertEqual(d.kontingentStand(d.projekte[0], v.jetzt).ms, v.kontingent)
        XCTAssertEqual([Frist.tag, .woche, .monat].map { d.kontingentStand(d.projekte[0], v.jetzt, art: $0).ms }, v.fristen)
        XCTAssertEqual(d.kontingente(d.projekte[0], unter: d.unterprojekte[0], v.jetzt).map { [$0.ms, $0.rest!] }, v.unter)
        XCTAssertEqual(d.laufend!.netto(v.jetzt), v.netto)
        for (k, f) in v.faelle {
            let t = k.split(separator: "-").map(String.init)
            Sprache.aktuell = Sprache(rawValue: t[0])!; d.zeitraum = t[1]
            let b = d.bericht(v.jetzt)
            gleich(b.csv(d), f.csv, k)
            // Nur das Standdatum hängt am heutigen Tag
            let ohneStand = { [v] (s: String) in [v!.jetzt, jetztMs()].reduce(s) { $0.replacingOccurrences(of: datum($1), with: "X") } }
            gleich(ohneStand(b.markdown(d)), ohneStand(f.md), k)
            XCTAssertEqual(b.dateiname("csv"), f.name, k)
        }
    }
    /// Zeilenweise, damit die Meldung die abweichende Zeile zeigt
    private func gleich(_ a: String, _ b: String, _ fall: String) {
        let x = a.components(separatedBy: "\n"), y = b.components(separatedBy: "\n")
        XCTAssertEqual(x.count, y.count, fall)
        for (i, j) in zip(x, y) { XCTAssertEqual(i.debugDescription, j.debugDescription, fall) }
    }
    func testJsonHinUndZurueck() throws { XCTAssertEqual(try Daten.lesen(d.json()), d) }

    func testAlteSicherungMitKunden() throws {
        let alt = #"{"version":1,"kunden":[{"id":"k","name":"A"}],"projekte":[],"unterprojekte":[],"orte":[],"eintraege":[{"id":"e","kundeId":"k","start":0,"ende":3600000},{"id":"f","kundeId":"k","start":0,"ende":3600000}]}"#
        let x = try Daten.lesen(Data(alt.utf8))
        XCTAssertEqual(x.projekte.map(\.name), ["A"]); XCTAssertEqual(x.eintraege.map(\.projektId), [x.projekte[0].id, x.projekte[0].id])
        XCTAssertThrowsError(try Daten.lesen(Data(#"{"foo":1}"#.utf8)))
    }

    func testAblauf() {
        var x = Daten(); x.projekte = [Projekt(id: "a", name: "A"), Projekt(id: "b", name: "B")]
        let t0: Ms = 1_766_000_000_000
        x.umschalten(t0); XCTAssertEqual(x.lage, .laeuft)
        x.waehle(.projekt, "a", t0 + 30 * MINUTE); XCTAssertEqual(x.laufend?.projektId, "a", "offene Zeit wird zugeordnet"); XCTAssertEqual(x.eintraege.count, 0)
        x.blaettern(.projekt, 1, t0 + 31 * MINUTE); XCTAssertEqual(x.laufend?.projektId, "b", "innerhalb von 2 Min. gilt die Wahl für denselben Eintrag"); XCTAssertEqual(x.laufend?.start, t0)
        x.blaettern(.projekt, 1, t0 + 40 * MINUTE); XCTAssertEqual(x.eintraege.count, 1, "später beginnt ein neuer Eintrag"); XCTAssertEqual(x.eintraege[0].netto, 40 * MINUTE)
        x.pauseKnopf(t0 + 50 * MINUTE); XCTAssertEqual(x.lage, .pause)
        x.umschalten(t0 + 60 * MINUTE); XCTAssertEqual(x.laufend?.netto(t0 + 70 * MINUTE), 20 * MINUTE)
        x.pauseKnopf(t0 + 80 * MINUTE); x.pauseKnopf(t0 + 200 * MINUTE)
        XCTAssertEqual(x.lage, .bereit); XCTAssertEqual(x.eintraege[1].netto, 30 * MINUTE, "Stopp in der Pause endet mit Pausenbeginn")
        x.umschalten(t0); XCTAssertNotNil(x.umschalten(t0 + 30e3)); XCTAssertEqual(x.eintraege.count, 2, "unter 1 Minute verworfen")
        x.entfernen(projekt: "a"); XCTAssertEqual(x.projekte.count, 2, "benutztes Projekt bleibt")
    }

    func testEingaben() {
        XCTAssertEqual(stundenLesen("-1:15"), -75 * MINUTE); XCTAssertEqual(stundenLesen("2,5"), 150 * MINUTE); XCTAssertEqual(stundenLesen("+3:30"), 210 * MINUTE)
        XCTAssertEqual(stundenLesen(""), 0); XCTAssertNil(stundenLesen("1:75")); XCTAssertNil(stundenLesen("abc"))
        XCTAssertTrue(uhrzeitLesen("930")! == (9, 30)); XCTAssertTrue(uhrzeitLesen("9")! == (9, 0)); XCTAssertTrue(uhrzeitLesen("17.05")! == (17, 5)); XCTAssertNil(uhrzeitLesen("25:00")); XCTAssertNil(uhrzeitLesen("x"))
        XCTAssertEqual(zahlLesen("7,5"), 7.5); XCTAssertNil(zahlLesen("-1")); XCTAssertNil(zahlLesen(""))
    }

    func testNotizen() {
        func nach(_ t: String, _ a: NotizAenderung?) -> String? { a.map { (t as NSString).replacingCharacters(in: $0.bereich, with: $0.text) } }
        func ende(_ t: String) -> NSRange { NSRange(location: t.utf16.count, length: 0) }
        // „/to-do“ macht die Zeile zur Aufgabe, Enter setzt die Liste fort, ein leerer Punkt beendet sie
        XCTAssertEqual(Notiz.ausgeschrieben("Heute\n/to-do", 12), .aufgabe); XCTAssertNil(Notiz.ausgeschrieben("/to", 3))
        XCTAssertEqual(Notiz.ausfuehren(.aufgabe, "/to-do", 6), NotizAenderung(bereich: NSRange(location: 0, length: 6), text: "☐ ", cursor: 2))
        XCTAssertEqual(nach("Milch /to-do", Notiz.ausfuehren(.aufgabe, "Milch /to-do", 12)), "☐ Milch ")
        XCTAssertEqual(nach("☐ Milch", Notiz.umbruch("☐ Milch", ende("☐ Milch"))), "☐ Milch\n☐ ")
        XCTAssertEqual(nach("☑ Milch", Notiz.umbruch("☑ Milch", ende("☑ Milch"))), "☑ Milch\n☐ ", "neue Aufgabe ist offen")
        XCTAssertEqual(nach("☐ Milch\n☐ ", Notiz.umbruch("☐ Milch\n☐ ", ende("☐ Milch\n☐ "))), "☐ Milch\n")
        XCTAssertEqual(nach("9.\u{A0}a", Notiz.umbruch("9.\u{A0}a", ende("9.\u{A0}a"))), "9.\u{A0}a\n10.\u{A0}")
        XCTAssertNil(Notiz.umbruch("24. Dezember", ende("24. Dezember")), "getipptes Datum ist keine Liste"); XCTAssertNil(Notiz.umbruch("# Titel", ende("# Titel")))
        XCTAssertEqual(nach("a\n☐ b", Notiz.ruecktaste("a\n☐ b", NSRange(location: 4, length: 0))), "a\nb"); XCTAssertNil(Notiz.ruecktaste("☐ b", ende("☐ b")))
        XCTAssertEqual(nach("☐ a 😀\n☐ b", Notiz.abhaken("☐ a 😀\n☐ b", 8)), "☐ a 😀\n☑ b")
        XCTAssertNil(Notiz.angefangen("und/oder", 4), "Schrägstrich im Wort ist kein Befehl"); XCTAssertNil(Notiz.angefangen("/xyz", 4)); XCTAssertNil(Notiz.angefangen("", 0))
        XCTAssertEqual(Notiz.angefangen("/", 1)?.treffer.count, NotizBefehl.allCases.count); XCTAssertEqual(Notiz.angefangen("☐ /ü", 4)?.treffer, [.ueberschrift])
        XCTAssertEqual(nach("☐ x /text", Notiz.ausfuehren(.text, "☐ x /text", 9)), "x ")
        var x = d!; x.eintraege = []; x.laufend = nil; x.notizen = ["p1": "a", "u1": "b", "p2": "c"]
        XCTAssertEqual(x.notizZiel, "u1"); XCTAssertEqual(x.zuordnung(notiz: "u1")?.projektId, "p1")
        x.entfernen(projekt: "p1"); XCTAssertEqual(x.notizen, ["p2": "c"], "Notizen gehen mit dem Projekt")
    }

    func testPomodoro() {
        var p = Pomodoro(); let t0: Ms = 1_766_000_000_000; var t = t0
        p.umschalten(t); t += 10 * MINUTE; p.umschalten(t); XCTAssertEqual(p.verbleibend(t + STUNDE), 15 * MINUTE, "angehalten")
        p.umschalten(t); XCTAssertNil(p.pruefen(t + 14 * MINUTE)); t += 15 * MINUTE
        XCTAssertEqual(p.pruefen(t), .fokus); XCTAssertEqual(p.phase, .kurz); XCTAssertFalse(p.laeuft, "ohne Automatik wartet die Pause")
        p.regeln.auto = true
        for i in 2...4 {
            p.weiter(t, fertig: true, starten: true); XCTAssertEqual(p.phase, .fokus); t += 25 * MINUTE
            XCTAssertEqual(p.pruefen(t), .fokus); XCTAssertEqual(p.phase, i == 4 ? .lang : .kurz); XCTAssertTrue(p.laeuft)
        }
        t += 15 * MINUTE; XCTAssertEqual(p.pruefen(t), .lang); XCTAssertEqual(p.phase, .fokus); XCTAssertEqual(p.erledigt, 0); XCTAssertEqual(p.heuteFertig(t), 4)
        XCTAssertEqual(p.pruefen(t + 3 * STUNDE), .fokus); XCTAssertFalse(p.laeuft, "nach dem Ruhezustand nicht von selbst weiter")
        p = Pomodoro(); p.weiter(t, fertig: false, starten: false); XCTAssertEqual(p.erledigt, 0, "übersprungen zählt nicht")
    }

    /// Zusammenführen wie js/zusammen.js, Verschlüsselung wie js/abgleich.js (Prüfwerte aus werkzeuge/abgleich.mjs)
    struct AbgleichFaelle: Decodable { struct Fall: Decodable { var b: Satz?; var l: Satz; var r: Satz; var fern: Bool; var aus: Satz }
        var geheim: String; var id: String; var zugang: String; var block: Data; var faelle: [Fall] }
    func abgleichFaelle() throws -> AbgleichFaelle { try JSONDecoder().decode(AbgleichFaelle.self, from: Data(contentsOf: buendel.url(forResource: "abgleich", withExtension: "json")!)) }

    func testZusammenfuehren() throws {
        let a = try abgleichFaelle()
        XCTAssertGreaterThan(a.faelle.count, 100)
        for (i, f) in a.faelle.enumerated() {
            let l = f.b == nil ? Zusammen.namenAngleichen(f.l, f.r) : f.l
            let m = Zusammen.fuehren(f.b, l, f.r, notizenFern: f.fern)
            for k in Set(m.keys).union(f.aus.keys) { XCTAssertEqual(m[k], f.aus[k], "Fall \(i), \(k)") }
            // Durch das Datenmodell des Macs geht nichts verloren
            var da = try Daten().mit(nutzlast: f.aus); if f.aus["konto"] == nil { da.konto = nil }
            XCTAssertEqual(try da.nutzlast(), f.aus, "Fall \(i)")
        }
    }

    /// Ein in JavaScript verschlüsselter Block lässt sich hier lesen (und zurück)
    func testVerschluesselung() throws {
        let a = try abgleichFaelle(), k = try Abgleich.Schluessel(a.geheim)
        XCTAssertEqual(k.id, a.id); XCTAssertEqual(k.zugang, a.zugang)
        XCTAssertEqual(try k.auspacken(a.block), a.faelle[0].aus)
        XCTAssertEqual(try k.auspacken(k.packen(a.faelle[1].aus)), a.faelle[1].aus)
        XCTAssertThrowsError(try Abgleich.Schluessel(AbgleichStand.neu().geheim).auspacken(a.block), "fremder Schlüssel")
        XCTAssertEqual(AbgleichStand.neu().geheim.count, 43)
    }

    /// Zwei gedachte Geräte über den echten Dienst; das Postfach wird am Ende gelöscht
    func testAbgleichUeberDienst() async throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment["ZEIT_ORDNER"] == nil)
        final class Geraet { var d: Daten, s: AbgleichStand; init(_ d: Daten, _ s: AbgleichStand) { self.d = d; self.s = s }
            func sync() async throws { try await Abgleich.lauf(s, { try $0(&self.d) }) { self.s = $0 } } }
        let s = AbgleichStand.neu(), a = Geraet(d, s), b = Geraet(Daten(), s)
        do {
            try await a.sync(); try await b.sync()
            XCTAssertEqual(b.d.eintraege, a.d.eintraege); XCTAssertEqual(b.d.laufend, a.d.laufend); XCTAssertEqual(b.s.gekoppelt, true)
            b.d.stopp(); a.d.projekte[0].name = "Neu"
            try await b.sync(); try await a.sync(); try await b.sync()
            XCTAssertNil(a.d.laufend); XCTAssertEqual(a.d.eintraege.count, d.eintraege.count + 1); XCTAssertEqual(b.d.projekte[0].name, "Neu")
        } catch { try? await Abgleich.beenden(s); throw error }
        try await Abgleich.beenden(s)
        do { try await b.sync(); XCTFail("sollte beendet sein") } catch Abgleich.Fehler.beendet {}
    }

    func testSpeicher() async throws {
        // ZEIT_ORDNER zeigt in den Tests auf einen eigenen Ordner (siehe Workflow), nie auf echte Daten
        try XCTSkipIf(ProcessInfo.processInfo.environment["ZEIT_ORDNER"] == nil)
        try? FileManager.default.removeItem(at: Speicher.ordner)
        XCTAssertEqual(try Speicher.laden(), Daten())
        DispatchQueue.concurrentPerform(iterations: 40) { i in _ = try? Speicher.aendern { $0.kunden.append(Kunde(id: "\(i)", name: "")) } }
        XCTAssertEqual(try Speicher.laden().kunden.count, 40, "gleichzeitige Änderungen gehen nicht verloren")
        try Speicher.aendern { $0.projekte = [Projekt(id: "a", name: "A"), Projekt(id: "b", name: "B")] }
        // Die Knöpfe des Widgets
        _ = try await BlaetternIntent(.projekt, 1).perform(); XCTAssertEqual(try Speicher.laden().auswahl.projektId, "a")
        _ = try await BlaetternIntent(.projekt, -1).perform(); XCTAssertEqual(try Speicher.laden().auswahl.projektId, "b")
        _ = try await UmschaltenIntent().perform(); XCTAssertEqual(try Speicher.laden().laufend?.projektId, "b")
        _ = try await PauseIntent().perform(); XCTAssertEqual(try Speicher.laden().lage, .pause)
        // Defekte Datei wird nie überschrieben
        try Data("kaputt".utf8).write(to: Speicher.datei)
        XCTAssertThrowsError(try Speicher.aendern { $0.start() })
        XCTAssertEqual(try String(contentsOf: Speicher.datei, encoding: .utf8), "kaputt")
    }
}
