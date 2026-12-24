// Nachschlagen und Rechnen, entspricht den Funktionen in js/daten.js.
import Foundation

let FREI = ["urlaub": "Urlaub", "krank": "krank", "feiertag": "Feiertag"]
let HOECHST_MS: Ms = 10 * STUNDE // § 3 ArbZG: höchstens 10 h werktäglich
let KNAPP = 0.8

struct KontingentStand { var art = Frist.gesamt; var ms: Ms; var soll: Ms?; var phase: Phase
    enum Phase { case vor, laufend, nach }
    var rest: Ms? { soll.map { $0 - ms } }
    var anteil: Double? { soll.map { ms / $0 } }
}
struct Ueberstunden { var soll: Ms; var ist: Ms; var saldo: Ms }

extension Daten {
    func kunde(_ id: String?) -> Kunde? { id.flatMap { i in kunden.first { $0.id == i } } }
    func projekt(_ id: String?) -> Projekt? { id.flatMap { i in projekte.first { $0.id == i } } }
    func unterprojekt(_ id: String?) -> Unterprojekt? { id.flatMap { i in unterprojekte.first { $0.id == i } } }
    func unterprojekteVon(_ projektId: String?) -> [Unterprojekt] { unterprojekte.filter { $0.projektId == projektId } }
    func namen(_ z: Zugeordnet) -> (kunde: String, projekt: String, unter: String) {
        let p = projekt(z.projektId)
        return (kunde(p?.kundeId)?.name ?? "", p?.name ?? "", unterprojekt(z.unterprojektId)?.name ?? "")
    }
    func bezeichnung(_ z: Zugeordnet) -> String {
        guard z.projektId != nil else { return T("nicht zugeordnet") }
        let n = namen(z)
        return n.unter.isEmpty ? n.projekt : n.projekt + " · " + n.unter
    }

    var hatSoll: Bool { soll?.contains { ($0 ?? 0) > 0 } ?? false }
    /// Sollzeit eines Tages (freie Tage 0); nil ohne eingestellte Sollzeit
    func sollAm(_ t: Ms) -> Ms? {
        guard hatSoll, let soll else { return nil }
        return frei[tagSchluessel(t)] != nil ? 0 : (soll[wochentag(t)] ?? 0) * STUNDE
    }

    func heuteMs(_ jetzt: Ms = jetztMs(), passt: (Zugeordnet) -> Bool = { _ in true }) -> Ms {
        let ab = mitternacht(jetzt), bis = plusTage(ab, 1)
        var summe: Ms = 0
        for e in eintraege where e.start >= ab && e.start < bis && passt(e) { summe += e.netto }
        if let l = laufend, passt(l) { summe += min(l.netto(jetzt), jetzt - ab) }
        return summe
    }

    /// Überstunden im Zeitraum [von, bis), frühestens ab Kontobeginn, höchstens bis heute. Am laufenden Tag zählt nur Mehrarbeit.
    func ueberstunden(von: Ms = -.infinity, bis: Ms = .infinity, jetzt: Ms = jetztMs()) -> Ueberstunden? {
        guard hatSoll, let konto else { return nil }
        let heute = tagSchluessel(jetzt)
        var ist: [String: Ms] = [:]
        for e in eintraege { ist[tagSchluessel(e.start), default: 0] += e.netto }
        if let l = laufend { ist[tagSchluessel(l.start), default: 0] += l.netto(jetzt) }
        var tag = mitternacht(max(von, tagBeginn(konto.ab)))
        let ende = min(bis, plusTage(tagBeginn(heute), 1))
        var u = Ueberstunden(soll: 0, ist: 0, saldo: 0)
        while tag < ende {
            let k = tagSchluessel(tag), s = sollAm(tag) ?? 0, i = ist[k] ?? 0
            u.ist += i
            if k == heute { u.saldo += max(0, i - s); u.soll += min(s, i) } else { u.saldo += i - s; u.soll += s }
            tag = plusTage(tag, 1)
        }
        return u
    }
    func kontostand(_ jetzt: Ms = jetztMs()) -> Ms? { ueberstunden(jetzt: jetzt).map { $0.saldo + (konto?.start ?? 0) } }

    /// Stand eines Kontingents: Projekt samt Unterprojekten bzw. nur Unterprojekt `u`, im Leistungszeitraum; je Tag/Woche/Monat in der laufenden Frist
    func kontingentStand(_ p: Projekt, _ jetzt: Ms = jetztMs(), art: Frist = .gesamt, unter u: Unterprojekt? = nil) -> KontingentStand {
        let lab = p.von.map(tagBeginn) ?? -.infinity
        let lbis = p.bis.map { plusTage(tagBeginn($0), 1) } ?? .infinity
        let f = frist(art, jetzt), ab = max(lab, f.von), bis = min(lbis, f.bis)
        func passt(_ e: Zugeordnet) -> Bool { e.projektId == p.id && (u == nil || e.unterprojektId == u!.id) }
        var summe: Ms = 0
        for e in eintraege where passt(e) && e.start >= ab && e.start < bis { summe += e.netto }
        if let l = laufend, passt(l), l.start < bis, jetzt > ab { summe += max(0, min(jetzt, bis) - max(l.start, ab) - l.pausen(jetzt)) }
        let h = (u?[art] ?? (u == nil ? p[art] : nil)) ?? 0
        return KontingentStand(art: art, ms: summe, soll: h > 0 ? h * STUNDE : nil, phase: jetzt < lab ? .vor : jetzt >= lbis ? .nach : .laufend)
    }
    private func frist(_ art: Frist, _ jetzt: Ms) -> (von: Ms, bis: Ms) {
        let t = mitternacht(jetzt)
        switch art {
        case .gesamt: return (-.infinity, .infinity)
        case .tag: return (t, plusTage(t, 1))
        case .woche: let mo = plusTage(t, -wochentag(t)); return (mo, plusTage(mo, 7))
        case .monat:
            let k = kal(), m = k.date(from: k.dateComponents([.year, .month], from: date(t)))!
            return (ms(m), ms(k.date(byAdding: .month, value: 1, to: m)!))
        }
    }
    /// Alle eingetragenen Kontingente des Projekts bzw. des Unterprojekts
    func kontingente(_ p: Projekt, unter u: Unterprojekt? = nil, _ jetzt: Ms = jetztMs()) -> [KontingentStand] {
        Frist.allCases.map { kontingentStand(p, jetzt, art: $0, unter: u) }.filter { $0.soll != nil }
    }

    /// Freie Tage zu Bereichen gleicher Art zusammengefasst, neueste zuerst
    func freiBereiche() -> [(von: String, bis: String, art: String, tage: [String])] {
        var out: [(von: String, bis: String, art: String, tage: [String])] = []
        for k in frei.keys.sorted() {
            if let r = out.last, r.art == frei[k], tagSchluessel(plusTage(tagBeginn(r.bis), 1)) == k { out[out.count - 1].bis = k; out[out.count - 1].tage.append(k) }
            else { out.append((k, k, frei[k]!, [k])) }
        }
        return out.reversed()
    }
}
