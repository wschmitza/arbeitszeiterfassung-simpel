// Auswertung: Zeiträume, Bericht, CSV und Markdown – entspricht js/export.js. Das PDF zeichnet App/PDF.swift.
import Foundation

struct Zeitraum { var id: String; var name: String; var titel: String; var von: Ms; var bis: Ms
    var unter = ""; var projektId: String?; var datei: String?
}
struct Bericht {
    struct Zeile { var kunde: String; var projekt: String; var unter: String; var ms: Ms; var offen: Bool }
    struct Kontingent { var p: Projekt; var kunde: String; var zeitraum: String; var stand: KontingentStand }
    struct KontoTeil { var u: Ueberstunden; var stand: Ms; var ab: String; var frei: [String] }
    var z: Zeitraum
    var eintraege: [Eintrag]
    var zeilen: [Zeile]
    var summe: Ms, offen: Ms
    var kontingente: [Kontingent]
    var konto: KontoTeil?
    var letzterTag: Ms { z.bis - 1000 } // nicht 1 ms: DateFormatter rundet auf den nächsten Tag
}

func zeitraeume(_ jetzt: Ms = jetztMs()) -> [Zeitraum] {
    let k = kal(), t = mitternacht(jetzt), mo = plusTage(t, -wochentag(t))
    let m0 = ms(k.date(from: k.dateComponents([.year, .month], from: date(t)))!)
    let m1 = ms(k.date(byAdding: .month, value: -1, to: date(m0))!), m2 = ms(k.date(byAdding: .month, value: 1, to: date(m0))!)
    let monat = { mitMuster($0, "LLLL yyyy") }
    return [
        Zeitraum(id: "w0", name: T("Diese Woche"), titel: T("KW {n}", ["n": kw(mo)]), von: mo, bis: plusTage(mo, 7)),
        Zeitraum(id: "w1", name: T("Letzte Woche"), titel: T("KW {n}", ["n": kw(plusTage(mo, -7))]), von: plusTage(mo, -7), bis: mo),
        Zeitraum(id: "m0", name: T("Dieser Monat"), titel: monat(m0), von: m0, bis: m2),
        Zeitraum(id: "m1", name: T("Letzter Monat"), titel: monat(m1), von: m1, bis: m0),
    ]
}

func leistung(_ p: Projekt) -> String {
    let v = p.von.map { datum(tagBeginn($0)) }, b = p.bis.map { datum(tagBeginn($0)) }
    if let v, let b { return "\(v) – \(b)" }
    return v.map { T("ab {d}", ["d": $0]) } ?? b.map { T("bis {d}", ["d": $0]) } ?? ""
}

extension Daten {
    /// Leistungszeitraum des gewählten Projekts; fehlt Beginn oder Ende, gilt der erste Eintrag bzw. heute
    func leistungszeitraum(_ jetzt: Ms = jetztMs()) -> Zeitraum? {
        guard let p = projekt(auswahl.projektId) else { return nil }
        let erster = eintraege.filter { $0.projektId == p.id }.map(\.start).min() ?? jetzt
        let von = p.von.map(tagBeginn) ?? mitternacht(min(jetzt, erster))
        let bis = plusTage(p.bis.map(tagBeginn) ?? mitternacht(jetzt), 1)
        let k = kunde(p.kundeId).map { $0.name + " · " } ?? ""
        return Zeitraum(id: "lz", name: T("Leistungszeitraum · {n}", ["n": p.name]), titel: p.name, von: von, bis: max(bis, plusTage(von, 1)),
                        unter: k + T("Leistungszeitraum") + " ", projektId: p.id, datei: p.name)
    }

    func bericht(_ jetzt: Ms = jetztMs()) -> Bericht {
        let alle = zeitraeume(jetzt)
        let z = (zeitraum == "lz" ? leistungszeitraum(jetzt) : nil) ?? alle.first { $0.id == zeitraum } ?? alle[0]
        let liste = eintraege.filter { $0.start >= z.von && $0.start < z.bis && (z.projektId == nil || $0.projektId == z.projektId) }.sorted { $0.start < $1.start }
        var gruppen: [String: Bericht.Zeile] = [:]
        for e in liste {
            let n = e.projektId == nil ? (kunde: "", projekt: T("nicht zugeordnet"), unter: "") : namen(e)
            gruppen[n.projekt + "|" + n.unter, default: .init(kunde: n.kunde, projekt: n.projekt, unter: n.unter, ms: 0, offen: e.projektId == nil)].ms += e.netto
        }
        let zeilen = gruppen.values.sorted {
            if $0.offen != $1.offen { return !$0.offen }
            let v = $0.projekt.localizedStandardCompare($1.projekt)
            return v == .orderedSame ? $0.unter.localizedStandardCompare($1.unter) == .orderedAscending : v == .orderedAscending
        }
        let kontingente = projekte.filter { p in (p.kontingent != nil || p.von != nil || p.bis != nil) && liste.contains { $0.projektId == p.id } }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { Bericht.Kontingent(p: $0, kunde: kunde($0.kundeId)?.name ?? "", zeitraum: leistung($0), stand: kontingentStand($0, jetzt)) }
        var teil: Bericht.KontoTeil?
        if z.projektId == nil, let u = ueberstunden(von: z.von, bis: z.bis, jetzt: jetzt), let konto {
            let a = tagSchluessel(z.von), b = tagSchluessel(z.bis)
            teil = .init(u: u, stand: kontostand(jetzt) ?? 0, ab: konto.ab,
                         frei: frei.keys.filter { $0 >= a && $0 < b }.sorted().map { datum(tagBeginn($0)) + " " + T(FREI[frei[$0]!] ?? "") })
        }
        return Bericht(z: z, eintraege: liste, zeilen: zeilen, summe: liste.reduce(0) { $0 + $1.netto },
                       offen: liste.filter { $0.projektId == nil }.reduce(0) { $0 + $1.netto }, kontingente: kontingente, konto: teil)
    }
}

extension Bericht {
    func dateiname(_ endung: String) -> String {
        let d = z.datei.map { String($0.precomposedStringWithCanonicalMapping.replacingOccurrences(of: #"[^\p{L}\p{N}]+"#, with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-")).prefix(40)) + "_" } ?? ""
        return "\(T("Arbeitszeiten"))_\(d)\(tagSchluessel(z.von))\(T("_bis_"))\(tagSchluessel(letzterTag)).\(endung)"
    }
    static func zeit(_ e: Eintrag) -> String { "\(uhr(e.start))–\(uhr(e.ende))" + (e.pause.map { T(" (Pause {d})", ["d": dauer($0)]) } ?? "") }
    static func rest(_ s: KontingentStand, minus: String = "−") -> String { s.rest.map { $0 >= 0 ? dauer($0) : minus + dauer(-$0) } ?? "" }

    func csv(_ d: Daten) -> String {
        // Englisch: Komma als Trenner, Punkt als Dezimalzeichen, ISO-Datum – sonst liest ein englisches Excel falsch
        let en = Sprache.aktuell == .en, tr = en ? "," : ";"
        let tag: (Ms) -> String = { en ? tagSchluessel($0) : datum($0) }
        let q: (String) -> String = { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        var z = [["Datum", "Beginn", "Ende", "Pause (h:mm)", "Dauer (h:mm)", "Dauer (Std.)", "Projekt", "Unterprojekt", "Kunde"].map { T($0) }.joined(separator: tr)]
        for e in eintraege {
            let n = e.projektId == nil ? (kunde: "", projekt: T("nicht zugeordnet"), unter: "") : d.namen(e)
            z.append([tag(e.start), uhr(e.start), uhr(e.ende), e.pause.map(dauer) ?? "", dauer(e.netto), dezimal(e.netto), q(n.projekt), q(n.unter), q(n.kunde)].joined(separator: tr))
        }
        if let k = konto {
            z += ["", ["Überstunden", "Soll", "Ist", "Saldo im Zeitraum", "Kontostand gesamt"].map { T($0) }.joined(separator: tr),
                  [T("ab {d}", ["d": tag(tagBeginn(k.ab))]), dauer(k.u.soll), dauer(k.u.ist), vorzeichen(k.u.saldo, minus: "-"), vorzeichen(k.stand, minus: "-")].joined(separator: tr)]
            if !k.frei.isEmpty { z.append(T("Freie Tage") + tr + q(k.frei.joined(separator: ", "))) }
        }
        return "\u{FEFF}" + z.joined(separator: "\r\n") + "\r\n" // BOM, damit Excel die Umlaute erkennt
    }

    func markdown(_ d: Daten) -> String {
        func kopf(_ s: String...) -> String { "| " + s.map { T($0) }.joined(separator: " | ") + " |" }
        func zelle(_ s: String) -> String { s.isEmpty ? "–" : s.replacingOccurrences(of: "|", with: "\\|") }
        var md = "# \(T("Arbeitszeiten {t}", ["t": z.titel]))\n\n\(z.unter)\(datum(z.von)) – \(datum(letzterTag))" + T(" · gesamt **{d} h** ({z} Std.)", ["d": dauer(summe), "z": dezimal(summe)])
        if offen > 0 { md += T(" · davon {d} h nicht zugeordnet", ["d": dauer(offen)]) }
        md += "\n\n## \(T("Übersicht"))\n\n\(kopf("Projekt", "Unterprojekt", "Kunde", "Stunden"))\n|---|---|---|---:|\n"
        for g in zeilen { md += "| \(zelle(g.projekt)) | \(zelle(g.unter)) | \(zelle(g.kunde)) | \(dauer(g.ms)) |\n" }
        md += "| **\(T("Summe"))** | | | **\(dauer(summe))** |\n"
        if !kontingente.isEmpty {
            md += "\n## \(T("Kontingente (Stand {d})", ["d": datum(jetztMs())]))\n\n\(kopf("Projekt", "Kunde", "Leistungszeitraum", "Kontingent", "erfasst", "Rest"))\n|---|---|---|---:|---:|---:|\n"
            for k in kontingente { md += "| \(zelle(k.p.name)) | \(zelle(k.kunde)) | \(zelle(k.zeitraum)) | \(k.stand.soll.map(dauer) ?? "–") | \(dauer(k.stand.ms)) | \(zelle(Self.rest(k.stand))) |\n" }
        }
        if let k = konto {
            md += "\n## \(T("Überstunden (Konto ab {d})", ["d": datum(tagBeginn(k.ab))]))\n\n\(kopf("Soll", "Ist", "Saldo im Zeitraum", "Kontostand gesamt"))\n|---:|---:|---:|---:|\n"
            md += "| \(dauer(k.u.soll)) | \(dauer(k.u.ist)) | \(vorzeichen(k.u.saldo)) | **\(vorzeichen(k.stand))** |\n"
            if !k.frei.isEmpty { md += "\n\(T("Freie Tage: {x}", ["x": k.frei.joined(separator: ", ")]))\n" }
        }
        md += "\n## \(T("Einträge"))\n\n\(kopf("Datum", "Zeit", "Dauer", "Zuordnung"))\n|---|---|---:|---|\n"
        for e in eintraege { md += "| \(datum(e.start)) | \(Self.zeit(e)) | \(dauer(e.netto)) | \(zelle(d.bezeichnung(e))) |\n" }
        return md
    }
}
