// Zustand des Hauptfensters: Daten, Bearbeiten, Meldungen. Jede Änderung läuft über `tu` (Speicher.aendern).
import SwiftUI
import WidgetKit
import UniformTypeIdentifiers

@MainActor @Observable
final class Zustand {
    static let einer = Zustand()

    private(set) var d = Daten()
    private(set) var jetzt = jetztMs()
    private(set) var meldung: String?
    var bearbeite: Ziel = .auswahl // .auswahl = nichts in Bearbeitung
    var blatt: Blatt?
    private var notizWahl: String? // ausdrücklich gezeigte Notiz (Reiter, Systemsuche); nil = die der Auswahl
    private var entwurf: (id: String, text: String)? // getippt, aber noch nicht gespeichert
    var sprache = Sprache.aktuell
    enum Blatt: Equatable { case projekt(neu: Bool), unterprojekte, frei, iphone }
    private(set) var abgleich = AbgleichStand.laden() // nil = nicht gekoppelt
    private(set) var abgleichFehler = false

    @ObservationIgnored private var waechter: DispatchSourceFileSystemObject?
    @ObservationIgnored private var uhrwerk: Timer?
    @ObservationIgnored private var meldungNr = 0
    @ObservationIgnored private var notizUhr: Timer?
    @ObservationIgnored private var abgleichLaeuft = false
    @ObservationIgnored private var naechsterAbgleich: Ms = 0
    @ObservationIgnored private var gewarnt = (tag: "", soll: false, max: false)

    private init() {
        do { d = try Speicher.laden() } catch Speicher.Fehler.defekt {
            // Beiseitelegen statt überschreiben, dann mit leeren Daten weiter
            if let name = try? Speicher.beiseite() { DispatchQueue.main.async { self.zeige(T("Daten nicht lesbar – alte Datei aufgehoben als {n}", ["n": name]), 12) } }
        } catch { let text = error.localizedDescription; DispatchQueue.main.async { self.zeige(text, 12) } }
        beobachten()
        let t = Timer(timeInterval: 1, repeats: true) { _ in MainActor.assumeIsolated { Zustand.einer.tick() } }
        t.tolerance = 0.1; RunLoop.main.add(t, forMode: .common); uhrwerk = t
    }

    /// Ändert die Daten auf Grundlage des neuesten Stands auf der Platte. Der Rückgabetext wird als Meldung gezeigt.
    func tu(widget: Bool = true, _ f: (inout Daten) -> String?) {
        do {
            let r = try Speicher.aendern(f)
            uebernehmen(r.daten)
            if let m = r.ergebnis { zeige(m) }
            if widget { WidgetCenter.shared.reloadAllTimelines() }
        } catch { zeige(T("Speichern fehlgeschlagen: {f}", ["f": error.localizedDescription]), 8) }
    }
    private func uebernehmen(_ neu: Daten) {
        jetzt = jetztMs()
        if neu != d {
            if neu.auswahl != d.auswahl { notizWahl = nil }
            d = neu; NotizSuche.abgleichen(neu)
            naechsterAbgleich = min(naechsterAbgleich, jetzt + 1000) // Änderungen hier oder im Widget gleich weitergeben
        }
        switch bearbeite {
        case .laufend where d.laufend == nil: bearbeite = .auswahl
        case .eintrag(let id) where !d.eintraege.contains { $0.id == id }: bearbeite = .auswahl
        default: break
        }
    }
    /// Änderungen durch das Widget (Datei im Ordner wird ersetzt)
    private func beobachten() {
        try? FileManager.default.createDirectory(at: Speicher.ordner, withIntermediateDirectories: true)
        let fd = open(Speicher.ordner.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let w = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
        w.setEventHandler { MainActor.assumeIsolated { if let neu = try? Speicher.laden() { Zustand.einer.uebernehmen(neu) } } }
        w.setCancelHandler { close(fd) }
        w.resume(); waechter = w
    }

    private func tick() {
        jetzt = jetztMs()
        sollPruefen()
        if abgleich != nil, jetzt >= naechsterAbgleich { abgleichen() }
    }
    // Hinweise je Tag nur einmal
    private func sollPruefen() {
        let tag = tagSchluessel(jetzt)
        if gewarnt.tag != tag { gewarnt = (tag, false, false) }
        guard d.lage == .laeuft, let soll = d.sollAm(jetzt) else { return }
        let ist = d.heuteMs(jetzt)
        if !gewarnt.max, ist >= HOECHST_MS { gewarnt.max = true; gewarnt.soll = true; hinweis(T("10 Stunden erreicht – gesetzliche Höchstgrenze")) }
        else if !gewarnt.soll, soll > 0, ist >= soll { gewarnt.soll = true; hinweis(T("Soll von {d} h erreicht – alles darüber sind Überstunden", ["d": dauer(soll)])) }
    }
    private func hinweis(_ text: String) {
        zeige(text, 8)
        if !NSApp.isActive { Mitteilung.senden(T("Zeitgeld"), text) }
    }

    func zeige(_ text: String, _ sekunden: Double = 3) {
        meldungNr += 1; let nr = meldungNr
        withAnimation(.spring(duration: 0.4)) { meldung = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + sekunden) { if self.meldungNr == nr { withAnimation(.spring(duration: 0.4)) { self.meldung = nil } } }
    }
    func bestaetigt(_ frage: String, _ knopf: String) -> Bool {
        let a = NSAlert(); a.messageText = frage; a.addButton(withTitle: knopf).hasDestructiveAction = true; a.addButton(withTitle: T("Abbrechen"))
        return a.runModal() == .alertFirstButtonReturn
    }
    func spracheWechseln() { Sprache.setzen(sprache == .en ? .de : .en); sprache = Sprache.aktuell; WidgetCenter.shared.reloadAllTimelines() }

    // MARK: Notizen

    var notizId: String? { notizWahl.flatMap { d.zuordnung(notiz: $0) == nil ? nil : $0 } ?? d.notizZiel }
    func notiz(_ id: String) -> String { entwurf?.id == id ? entwurf!.text : d.notizen[id] ?? "" }
    func notizZeigen(_ id: String?) { notizSichern(); notizWahl = id }
    /// Merkt den Text sofort und speichert ihn nach einer kurzen Tipppause
    func notizSchreiben(_ id: String, _ text: String) {
        if entwurf?.id != id { notizSichern() }
        entwurf = (id, text)
        notizUhr?.invalidate()
        let t = Timer(timeInterval: 0.8, repeats: false) { _ in MainActor.assumeIsolated { Zustand.einer.notizSichern() } }
        RunLoop.main.add(t, forMode: .common); notizUhr = t
    }
    func notizSichern() {
        notizUhr?.invalidate(); notizUhr = nil
        guard let (id, text) = entwurf else { return }
        tu(widget: false) { d in if d.zuordnung(notiz: id) != nil { d.notizen[id] = text.isEmpty ? nil : text }; return nil }
        // Schlug das Speichern fehl, bleibt der Entwurf stehen
        if d.zuordnung(notiz: id) == nil || d.notizen[id] ?? "" == text { entwurf = nil }
    }

    // MARK: Einträge

    func nachtragen() {
        let ende = (jetztMs() / MINUTE).rounded(.down) * MINUTE, start = max(mitternacht(ende), ende - STUNDE)
        guard ende - start >= MIN_EINTRAG_MS else { return zeige(T("Kurz nach Mitternacht – bitte später nachtragen")) }
        let e = Eintrag(id: neueId(), start: start, ende: ende)
        tu { $0.eintraege.append(e); return nil }
        bearbeite = .eintrag(e.id)
    }
    /// Beginn/Ende/Pause prüfen und übernehmen; Beginn und Ende liegen am selben Tag wie bisher
    func zeiten(start: Ms, ende: Ms?, pause: Ms? = nil) {
        let bis = ende ?? jetztMs()
        if start >= bis { return zeige(T("Beginn muss vor dem Ende liegen")) }
        if bis > jetztMs() + MINUTE { return zeige(T("Ende liegt in der Zukunft")) }
        let ziel = bearbeite
        tu { d in
            switch ziel {
            case .laufend:
                guard let l = d.laufend else { return nil }
                if start >= (l.pauseSeit ?? bis) - (l.pause ?? 0) { return T("Pause ist länger als die Zeitspanne") }
                d.laufend!.start = start
            case .eintrag(let id):
                guard let i = d.eintraege.firstIndex(where: { $0.id == id }) else { return nil }
                let p = pause ?? d.eintraege[i].pause ?? 0
                if p >= bis - start { return T("Pause ist länger als die Zeitspanne") }
                d.eintraege[i].start = start; d.eintraege[i].ende = bis; d.eintraege[i].pause = p > 0 ? p : nil
            case .auswahl: break
            }
            return nil
        }
    }
    func eintragLoeschen() {
        guard bestaetigt(T("Diesen Eintrag löschen?"), T("Löschen")) else { return }
        let ziel = bearbeite
        tu { d in
            if case .eintrag(let id) = ziel { d.eintraege.removeAll { $0.id == id } } else if ziel == .laufend { d.laufend = nil }
            return T("Eintrag gelöscht")
        }
    }

    // MARK: Abgleich mit dem iPhone

    /// Läuft kurz nach jeder Änderung und sonst alle 30 Sekunden; beim ersten Koppeln öfter, damit das Fenster es gleich zeigt
    func abgleichen() {
        guard !abgleichLaeuft, let s = abgleich else { return }
        abgleichLaeuft = true; naechsterAbgleich = .infinity
        Task {
            do {
                let neu = try await Abgleich.lauf(s)
                if abgleich?.geheim == s.geheim {
                    if s.gekoppelt != true, neu.gekoppelt == true { zeige(T("Gekoppelt – ab jetzt gleichen sich beide Geräte ab"), 5) }
                    abgleich = neu; abgleichFehler = false
                }
                let vorher = d
                uebernehmen(try Speicher.laden())
                if d != vorher { WidgetCenter.shared.reloadAllTimelines() }
            } catch Abgleich.Fehler.beendet {
                if abgleich?.geheim == s.geheim { abgleichVergessen(); zeige(T("Der Abgleich wurde beendet"), 5) }
            } catch { abgleichFehler = true }
            abgleichLaeuft = false
            naechsterAbgleich = min(naechsterAbgleich, jetztMs() + (blatt == .iphone && abgleich?.gekoppelt != true ? 3000 : 30_000))
        }
    }
    func koppeln() {
        let s = AbgleichStand.neu()
        do { try s.sichern(); abgleich = s; abgleichFehler = false; abgleichen() } catch { zeige(T("Speichern fehlgeschlagen: {f}", ["f": error.localizedDescription]), 8) }
    }
    private func abgleichVergessen() { AbgleichStand.loeschen(); abgleich = nil; abgleichFehler = false }
    func abgleichBeenden() {
        guard let s = abgleich, bestaetigt(T("Abgleich beenden? Das verschlüsselte Postfach wird gelöscht. Alle Daten bleiben auf beiden Geräten erhalten."), T("Abgleich beenden")) else { return }
        Task {
            do { try await Abgleich.beenden(s) } catch Abgleich.Fehler.beendet {} catch { return zeige(T("Keine Verbindung – bitte noch einmal versuchen"), 5) }
            abgleichVergessen(); blatt = nil; zeige(T("Abgleich beendet"))
        }
    }
    var abgleichZuletzt: String {
        guard let t = abgleich?.zuletzt else { return "–" }
        return (tagSchluessel(t) == tagSchluessel(jetzt) ? "" : datum(t) + ", ") + uhr(t)
    }

    // MARK: Dateien

    private func speichern(_ name: String, _ typ: UTType, _ inhalt: Data) -> Bool {
        let p = NSSavePanel(); p.nameFieldStringValue = name; p.allowedContentTypes = [typ]; p.canCreateDirectories = true
        guard p.runModal() == .OK, let u = p.url else { return false }
        do { try inhalt.write(to: u, options: .atomic); zeige(T("{n} gespeichert", ["n": u.lastPathComponent])); return true }
        catch { zeige(T("Export fehlgeschlagen: {f}", ["f": error.localizedDescription]), 8); return false }
    }
    func exportieren(_ art: String) {
        let b = d.bericht()
        guard !b.eintraege.isEmpty else { return zeige(T("Keine Einträge in diesem Zeitraum")) }
        switch art {
        case "pdf": _ = speichern(b.dateiname("pdf"), .pdf, pdf(b, d))
        case "md": _ = speichern(b.dateiname("md"), UTType(filenameExtension: "md") ?? .plainText, Data(b.markdown(d).utf8))
        default: _ = speichern(b.dateiname("csv"), .commaSeparatedText, Data(b.csv(d).utf8))
        }
    }
    func sicherungSpeichern() {
        notizSichern()
        var kopie = d; kopie.gesichert = jetztMs()
        guard let j = try? kopie.json(lesbar: true) else { return }
        if speichern("\(T("Zeitgeld-Sicherung"))_\(tagSchluessel(jetztMs())).json", .json, j) { tu { $0.gesichert = kopie.gesichert; return nil } }
    }
    func sicherungLaden() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.json]
        guard p.runModal() == .OK, let u = p.url else { return }
        do {
            let neu: Daten
            do { neu = try Daten.lesen(Data(contentsOf: u)) } catch is DecodingError { throw NSError(domain: "", code: 0, userInfo: [NSLocalizedDescriptionKey: T("keine Sicherung dieser App")]) }
            let dazu = abgleich != nil
            guard dazu ? bestaetigt(T("Sicherung mit {n} Einträgen laden? Solange der Abgleich mit dem iPhone läuft, wird sie mit den jetzigen Daten zusammengeführt.", ["n": neu.eintraege.count]), T("Zusammenführen"))
                : bestaetigt(T("Sicherung mit {n} Einträgen laden? Die jetzigen Daten auf diesem Gerät werden ersetzt.", ["n": neu.eintraege.count]), T("Ersetzen")) else { return }
            bearbeite = .auswahl; notizSichern(); notizWahl = nil
            tu { d in
                if dazu {
                    guard let a = try? neu.nutzlast(), let b = try? d.nutzlast(), let m = try? d.mit(nutzlast: Zusammen.fuehren(nil, a, b)) else { return T("keine Sicherung dieser App") }
                    d = m
                } else { d = neu }
                return T("Sicherung geladen")
            }
        } catch { zeige(T("Laden fehlgeschlagen: {f}", ["f": error.localizedDescription]), 8) }
    }
}
