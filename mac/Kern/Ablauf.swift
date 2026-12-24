// Abläufe Start/Stopp, Pause, Auswahl – gemeinsam für App und Widget; gleiche Regeln wie js/app.js.
import Foundation

let NEU_ZUORDNEN_MS: Ms = 2 * MINUTE // so lange gilt eine neue Auswahl noch für den laufenden Eintrag
let MIN_EINTRAG_MS: Ms = MINUTE // kürzere Einträge (versehentlich) werden verworfen

enum Ebene: String { case projekt, unterprojekt }
enum Ziel: Equatable { case auswahl, laufend, eintrag(String) }

extension Daten {
    enum Lage { case bereit, laeuft, pause }
    var lage: Lage { laufend == nil ? .bereit : laufend!.pauseSeit == nil ? .laeuft : .pause }

    mutating func start(_ jetzt: Ms = jetztMs()) {
        laufend = Laufend(id: neueId(), start: jetzt, projektId: auswahl.projektId, unterprojektId: auswahl.unterprojektId, gewaehlt: jetzt)
    }
    /// Beendet den laufenden Eintrag; false, wenn er zu kurz war und verworfen wurde
    @discardableResult mutating func stopp(_ jetzt: Ms = jetztMs()) -> Bool {
        guard let l = laufend else { return false }
        laufend = nil
        let ende = min(jetzt, l.pauseSeit ?? jetzt) // Stopp in der Pause: Arbeit endete mit Pausenbeginn
        if ende - l.start - (l.pause ?? 0) < MIN_EINTRAG_MS { return false }
        eintraege.append(Eintrag(id: l.id, start: l.start, ende: ende, projektId: l.projektId, unterprojektId: l.unterprojektId, ort: l.ort, pause: (l.pause ?? 0) > 0 ? l.pause : nil))
        return true
    }

    // Die folgenden Funktionen geben die Meldung für die Oberfläche zurück (nil = keine).

    /// Zifferblatt: starten, stoppen bzw. nach der Pause fortsetzen
    @discardableResult mutating func umschalten(_ jetzt: Ms = jetztMs()) -> String? {
        switch lage {
        case .pause: return fortsetzen(jetzt)
        case .laeuft: return stopp(jetzt) ? nil : T("Unter einer Minute – verworfen")
        case .bereit: start(jetzt); return nil
        }
    }
    @discardableResult mutating func fortsetzen(_ jetzt: Ms = jetztMs()) -> String? {
        guard let seit = laufend?.pauseSeit else { return nil }
        laufend!.pause = (laufend!.pause ?? 0) + jetzt - seit
        laufend!.pauseSeit = nil
        return T("Weiter nach {d} h Pause", ["d": dauer(jetzt - seit)])
    }
    /// Kleiner Knopf: Pause beginnen; in der Pause: Eintrag beenden
    @discardableResult mutating func pauseKnopf(_ jetzt: Ms = jetztMs()) -> String? {
        switch lage {
        case .bereit: return nil
        case .laeuft: laufend!.pauseSeit = jetzt; return T("Pause – zum Fortsetzen auf „Weiter“")
        case .pause: return stopp(jetzt) ? T("Beendet") : T("Unter einer Minute – verworfen")
        }
    }

    func zuordnung(_ ziel: Ziel) -> Zuordnung {
        switch ziel {
        case .auswahl: return auswahl
        case .laufend: return Zuordnung(projektId: laufend?.projektId, unterprojektId: laufend?.unterprojektId)
        case .eintrag(let id): let e = eintraege.first { $0.id == id }; return Zuordnung(projektId: e?.projektId, unterprojektId: e?.unterprojektId)
        }
    }

    @discardableResult mutating func waehle(_ ebene: Ebene, _ id: String?, ziel: Ziel = .auswahl, _ jetzt: Ms = jetztMs()) -> String? {
        var z = zuordnung(ziel)
        if ebene == .projekt { if z.projektId != id { z = Zuordnung(projektId: id) } } else { z.unterprojektId = id }
        switch ziel {
        case .eintrag(let e):
            if let i = eintraege.firstIndex(where: { $0.id == e }) { eintraege[i].projektId = z.projektId; eintraege[i].unterprojektId = z.unterprojektId }
            return nil
        case .laufend:
            guard laufend != nil else { return nil }
            laufend!.projektId = z.projektId; laufend!.unterprojektId = z.unterprojektId; laufend!.gewaehlt = jetzt
            auswahl = z
            return nil
        case .auswahl:
            auswahl = z
            // Kurz nach Start/letzter Wahl oder solange offen gilt die Wahl für den laufenden Eintrag, sonst beginnt ein neuer
            guard let l = laufend, l.projektId != z.projektId || l.unterprojektId != z.unterprojektId else { return nil }
            if l.projektId == nil || jetzt - (l.gewaehlt ?? l.start) < NEU_ZUORDNEN_MS {
                laufend!.projektId = z.projektId; laufend!.unterprojektId = z.unterprojektId; laufend!.gewaehlt = jetzt
                return nil
            }
            stopp(jetzt); start(jetzt)
            return T("Gewechselt zu {n}", ["n": bezeichnung(z)])
        }
    }

    func kannBlaettern(_ ebene: Ebene) -> Bool {
        ebene == .projekt ? projekte.count > 1 || (projekte.count == 1 && auswahl.projektId == nil) : !unterprojekteVon(auswahl.projektId).isEmpty
    }
    @discardableResult mutating func blaettern(_ ebene: Ebene, _ richtung: Int, _ jetzt: Ms = jetztMs()) -> String? {
        guard kannBlaettern(ebene) else { return nil }
        let ids: [String?] = ebene == .projekt ? projekte.map(\.id) : unterprojekteVon(auswahl.projektId).map(\.id) + [nil]
        let jetzige = ebene == .projekt ? auswahl.projektId : auswahl.unterprojektId
        let i = ids.firstIndex(of: jetzige) ?? (richtung > 0 ? -1 : 0)
        return waehle(ebene, ids[(i + richtung + ids.count) % ids.count], jetzt)
    }

    func benutzt(projekt id: String) -> Bool { eintraege.contains { $0.projektId == id } || laufend?.projektId == id }
    func benutzt(unterprojekt id: String) -> Bool { eintraege.contains { $0.unterprojektId == id } || laufend?.unterprojektId == id }
    mutating func kundenAufraeumen() { kunden.removeAll { k in !projekte.contains { $0.kundeId == k.id } } }
    mutating func entfernen(projekt id: String) {
        guard !benutzt(projekt: id) else { return }
        for u in unterprojekteVon(id) { notizen[u.id] = nil }
        notizen[id] = nil
        projekte.removeAll { $0.id == id }; unterprojekte.removeAll { $0.projektId == id }
        if auswahl.projektId == id { auswahl = Zuordnung() }
        kundenAufraeumen()
    }
    mutating func entfernen(unterprojekt id: String) {
        guard !benutzt(unterprojekt: id) else { return }
        unterprojekte.removeAll { $0.id == id }; notizen[id] = nil
        if auswahl.unterprojektId == id { auswahl.unterprojektId = nil }
    }

    /// Text unter der Uhr; hervor = in Akzentfarbe
    func statusText(_ jetzt: Ms = jetztMs(), kurz: Bool = false) -> (text: String, hervor: Bool) {
        guard let l = laufend else { return (T("bereit"), false) }
        if let p = l.pauseSeit { return (kurz ? T("Pause seit {t}", ["t": uhr(p)]) : T("Pause seit {t} · {d} h", ["t": uhr(p), "d": dauer(jetzt - p)]), true) }
        if l.projektId == nil { return (T("Projekt noch offen"), true) }
        let seit = T("seit {t}", ["t": uhr(l.start)])
        guard let soll = sollAm(jetzt), !kurz else { return (seit + (l.ort.map { " · " + $0 } ?? ""), false) }
        let ist = heuteMs(jetzt)
        if ist >= HOECHST_MS { return (T("über 10 h – Höchstgrenze"), true) }
        if ist > soll { return (T("+{d} h über Soll", ["d": dauer(ist - soll)]), true) }
        return (T("seit {t} · Soll um {s}", ["t": uhr(l.start), "s": uhr(jetzt + soll - ist)]), false)
    }
}
