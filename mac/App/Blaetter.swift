// Eingabefenster über dem Hauptfenster: Projekt, Unterprojekte, freie Tage, Abgleich mit dem iPhone.
import SwiftUI
import CoreImage.CIFilterBuiltins

struct BlattEbene: View {
    @Environment(Zustand.self) private var z
    var body: some View {
        ZStack {
            if let b = z.blatt {
                Color.black.opacity(0.28).onTapGesture { z.blatt = nil }.transition(.opacity)
                VStack(alignment: .leading, spacing: 14) {
                    switch b {
                    case .projekt(let neu): reiter(neu ? "neu" : "bearbeiten"); ProjektBlatt(neu: neu).id(neu)
                    case .unterprojekte: reiter("unter"); UnterprojektBlatt()
                    case .frei: FreiBlatt()
                    case .iphone: IPhoneBlatt()
                    }
                }
                .padding(24).frame(width: 470).background(rund(32).fill(Color.bg).shadow(color: .black.opacity(0.3), radius: 30, y: 12))
                .overlay(alignment: .topTrailing) { if b == .frei || b == .iphone { Button { z.blatt = nil } label: { RundSymbol(symbol: "xmark", groesse: 30) }.buttonStyle(.tasten).padding(18).accessibilityLabel(T("Schließen")) } }
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }.animation(.spring(duration: 0.3), value: z.blatt)
    }
    private func reiter(_ aktiv: String) -> some View {
        Segmente(werte: [("neu", T("Neues Projekt")), ("unter", T("Unterprojekte")), ("bearbeiten", T("Bearbeiten"))], auswahl: aktiv, spalten: 3,
                 gesperrt: z.d.auswahl.projektId == nil ? ["unter", "bearbeiten"] : []) { z.blatt = $0 == "unter" ? .unterprojekte : .projekt(neu: $0 == "neu") }
    }
}

private struct ProjektBlatt: View {
    @Environment(Zustand.self) private var z
    var neu: Bool
    @State private var name = ""
    @State private var kunde = ""
    @State private var kontingent: [Frist: String] = [:]
    @State private var von: String?
    @State private var bis: String?
    @FocusState private var fokus: Bool

    var body: some View {
        let p = neu ? nil : z.d.projekt(z.d.auswahl.projektId)
        Group {
            Hinweis(neu ? T("Kunde, Leistungszeitraum und Kontingent sind optional.") : T("„{n}“ bearbeiten", ["n": p?.name ?? ""]))
            Feld(name: T("Name")) { text($name, T("z. B. Website-Relaunch")).focused($fokus) }
            Feld(name: T("Kunde")) {
                HStack {
                    text($kunde, T("optional"))
                    if !z.d.kunden.isEmpty { Menu("") { ForEach(z.d.kunden.sorted { $0.name < $1.name }) { k in Button(k.name) { kunde = k.name } } }.menuStyle(.borderlessButton).frame(width: 18).accessibilityLabel(T("Kunde")) }
                }
            }
            HStack(spacing: 10) { DatumFeld(name: T("Leistung ab"), wert: von, leerbar: true) { von = $0 }; DatumFeld(name: T("bis"), wert: bis, leerbar: true) { bis = $0 } }
            Hinweis(T("Stundenkontingent (Stunden, optional)")).padding(.bottom, -6)
            HStack(spacing: 8) { ForEach(Frist.allCases, id: \.self) { f in Feld(name: f.jeFrist) { text(Binding(get: { kontingent[f] ?? "" }, set: { kontingent[f] = $0 }), "–") } } }
            HStack {
                if let p { Verweis(T("Projekt entfernen"), warn: true) { entfernen(p) } }
                Spacer()
                Kapsel(T("Abbrechen")) { z.blatt = nil }
                Kapsel(neu ? T("Anlegen") : T("Speichern"), hervor: true) { speichern(p) }
            }
        }
        .onSubmit { speichern(p) }
        .onAppear {
            if let p { name = p.name; kunde = z.d.kunde(p.kundeId)?.name ?? ""; von = p.von; bis = p.bis; for f in Frist.allCases { kontingent[f] = p[f].map(zahl) } }
            DispatchQueue.main.async { fokus = true }
        }
    }
    private func text(_ t: Binding<String>, _ platzhalter: String) -> some View {
        TextField("", text: t, prompt: Text(platzhalter).foregroundStyle(Color.mut.opacity(0.7))).textFieldStyle(.plain).font(.geist(14, .mittel)).foregroundStyle(Color.ink)
    }
    private func speichern(_ alt: Projekt?) {
        let n = name.trimmingCharacters(in: .whitespaces), k = kunde.trimmingCharacters(in: .whitespaces), kt = kontingent.mapValues { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.value.isEmpty }
        if n.isEmpty { return z.zeige(T("Bitte einen Projektnamen eingeben")) }
        if kt.values.contains(where: { (zahlLesen($0) ?? 0) <= 0 }) { return z.zeige(T("Kontingent bitte als Zahl in Stunden, z. B. 40 oder 37,5")) }
        if let von, let bis, von > bis { return z.zeige(T("Leistungszeitraum: Beginn liegt nach dem Ende")) }
        if z.d.projekte.contains(where: { $0.id != alt?.id && $0.name.lowercased() == n.lowercased() }) { return z.zeige(T("Projekt „{n}“ gibt es schon", ["n": n])) }
        z.tu { d in
            var kundeId: String?
            if !k.isEmpty {
                kundeId = d.kunden.first { $0.name.lowercased() == k.lowercased() }?.id
                if kundeId == nil { let neuer = Kunde(id: neueId(), name: k); d.kunden.append(neuer); kundeId = neuer.id }
            }
            var p = Projekt(id: alt?.id ?? neueId(), kundeId: kundeId, name: n, von: von, bis: bis)
            for (f, t) in kt { p[f] = zahlLesen(t) }
            if let i = d.projekte.firstIndex(where: { $0.id == p.id }) { d.projekte[i] = p; d.kundenAufraeumen(); return T("„{n}“ gespeichert", ["n": n]) }
            d.projekte.append(p); d.kundenAufraeumen()
            d.waehle(.projekt, p.id)
            return T("Projekt „{n}“ angelegt", ["n": n])
        }
        z.blatt = nil
    }
    private func entfernen(_ p: Projekt) {
        if z.d.benutzt(projekt: p.id) { return z.zeige(T("„{n}“ hat erfasste Zeiten – nur ändern möglich", ["n": p.name])) }
        guard z.bestaetigt(T(z.d.unterprojekteVon(p.id).isEmpty ? "„{n}“ entfernen?" : "„{n}“ samt Unterprojekten entfernen?", ["n": p.name]) + notizHinweis([p.id] + z.d.unterprojekteVon(p.id).map(\.id)), T("Entfernen")) else { return }
        z.tu { $0.entfernen(projekt: p.id); return T("„{n}“ entfernt", ["n": p.name]) }
        z.blatt = nil
    }
}

@MainActor private func notizHinweis(_ ids: [String]) -> String {
    ids.contains { Zustand.einer.d.notizen[$0] != nil } ? " " + T("Die Notizen dazu werden mit gelöscht.") : ""
}

private struct UnterprojektBlatt: View {
    @Environment(Zustand.self) private var z
    @State private var neu = ""
    @State private var offen: String? // Unterprojekt mit aufgeklappten Kontingenten
    @FocusState private var fokus: Bool
    var body: some View {
        let p = z.d.projekt(z.d.auswahl.projektId), liste = z.d.unterprojekteVon(p?.id)
        Hinweis(T("Neues Unterprojekt für „{n}“", ["n": p?.name ?? ""]))
        HStack(spacing: 10) {
            TextField("", text: $neu, prompt: Text(T("Unterprojektname …")).foregroundStyle(Color.mut.opacity(0.7))).textFieldStyle(.plain).font(.geist(14, .mittel)).foregroundStyle(Color.ink).focused($fokus).onSubmit(anlegen)
                .padding(.horizontal, 16).frame(height: 40).eingelassen(Capsule(), 3.5)
            Kapsel(T("Anlegen"), hervor: true, tu: anlegen)
        }.onAppear { DispatchQueue.main.async { fokus = true } }
        if !liste.isEmpty {
            Hinweis(T("Zum Umbenennen in den Namen klicken. Die Uhr öffnet das Stundenkontingent."))
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(liste) { u in
                        HStack {
                            Eingabe(wert: u.name) { umbenennen(u, $0) }
                            let hat = Frist.allCases.contains { u[$0] != nil }
                            Button { offen = offen == u.id ? nil : u.id } label: { RundSymbol(symbol: hat ? "clock.fill" : "clock", groesse: 26) }.buttonStyle(.tasten).help(T("Stundenkontingent")).accessibilityLabel(T("Stundenkontingent") + ": " + u.name)
                            Button { entfernen(u) } label: { RundSymbol(symbol: "xmark", groesse: 26) }.buttonStyle(.tasten).accessibilityLabel(T("„{n}“ entfernen?", ["n": u.name]))
                        }.padding(.leading, 14).padding(.trailing, 7).frame(height: 38).eingelassen(Capsule(), 3)
                        if offen == u.id {
                            HStack(spacing: 8) {
                                ForEach(Frist.allCases, id: \.self) { f in Feld(name: f.jeFrist) { Eingabe(wert: u[f].map(zahl) ?? "", platzhalter: "–") { kontingent(u, f, $0) } } }
                            }.padding(.bottom, 4)
                        }
                    }
                }.padding(2)
            }.frame(maxHeight: 260).fixedSize(horizontal: false, vertical: true)
        }
        HStack { Spacer(); Kapsel(T("Fertig")) { NSApp.keyWindow?.makeFirstResponder(nil); z.blatt = nil } }
    }
    private func doppelt(_ n: String, ausser id: String? = nil) -> Bool { z.d.unterprojekteVon(z.d.auswahl.projektId).contains { $0.id != id && $0.name.lowercased() == n.lowercased() } }
    private func anlegen() {
        let n = neu.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, let p = z.d.auswahl.projektId else { return }
        if doppelt(n) { return z.zeige(T("„{n}“ gibt es hier schon", ["n": n])) }
        z.tu { d in
            let u = Unterprojekt(id: neueId(), projektId: p, name: n)
            d.unterprojekte.append(u); d.waehle(.unterprojekt, u.id)
            return T("Unterprojekt „{n}“ angelegt", ["n": n])
        }
        neu = ""
    }
    private func umbenennen(_ u: Unterprojekt, _ text: String) -> Bool {
        let n = text.trimmingCharacters(in: .whitespaces)
        if n.isEmpty { return false }
        if doppelt(n, ausser: u.id) { z.zeige(T("„{n}“ gibt es hier schon", ["n": n])); return false }
        z.tu { d in if let i = d.unterprojekte.firstIndex(where: { $0.id == u.id }) { d.unterprojekte[i].name = n }; return nil }
        return true
    }
    private func kontingent(_ u: Unterprojekt, _ f: Frist, _ text: String) -> Bool {
        let leer = text.trimmingCharacters(in: .whitespaces).isEmpty, h = zahlLesen(text)
        guard leer || (h ?? 0) > 0 else { z.zeige(T("Kontingent bitte als Zahl in Stunden, z. B. 40 oder 37,5")); return false }
        z.tu { d in if let i = d.unterprojekte.firstIndex(where: { $0.id == u.id }) { d.unterprojekte[i][f] = leer ? nil : h }; return nil }
        return true
    }
    private func entfernen(_ u: Unterprojekt) {
        if z.d.benutzt(unterprojekt: u.id) { return z.zeige(T("„{n}“ hat erfasste Zeiten – nur ändern möglich", ["n": u.name])) }
        guard z.bestaetigt(T("„{n}“ entfernen?", ["n": u.name]) + notizHinweis([u.id]), T("Entfernen")) else { return }
        z.tu { $0.entfernen(unterprojekt: u.id); return T("„{n}“ entfernt", ["n": u.name]) }
    }
}

private struct FreiBlatt: View {
    @Environment(Zustand.self) private var z
    @State private var von: String?
    @State private var bis: String?
    @State private var art = "urlaub"
    var body: some View {
        VStack(alignment: .leading, spacing: 2) { Titel(T("Freie Tage")); Hinweis(T("Urlaub, Krankheit, Feiertag: an diesen Tagen gilt kein Soll.")) }
        HStack(spacing: 10) { DatumFeld(name: T("von"), wert: von, leerbar: true) { von = $0 }; DatumFeld(name: T("bis (optional)"), wert: bis, leerbar: true) { bis = $0 } }
        HStack(spacing: 12) {
            Segmente(werte: ["urlaub", "krank", "feiertag"].map { ($0, T(FREI[$0]!)) }, auswahl: art, spalten: 3) { art = $0 }
            Kapsel(T("Eintragen"), hervor: true, tu: eintragen)
        }
        let bereiche = z.d.freiBereiche()
        if !bereiche.isEmpty {
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(bereiche, id: \.von) { r in
                        HStack {
                            Text(r.von == r.bis ? datum(tagBeginn(r.von)) : "\(datum(tagBeginn(r.von))) – \(datum(tagBeginn(r.bis)))").font(.geist(13, .halbfett)).monospacedDigit().foregroundStyle(Color.ink)
                            Spacer(); Text(T(FREI[r.art] ?? r.art)).font(.geist(13)).foregroundStyle(Color.mut)
                            Button { z.tu { d in r.tage.forEach { d.frei[$0] = nil }; return nil } } label: { RundSymbol(symbol: "xmark", groesse: 26) }.buttonStyle(.tasten).accessibilityLabel(T("Freie Tage entfernen"))
                        }.padding(.horizontal, 6).frame(height: 34)
                    }
                }
            }.frame(maxHeight: 220).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func eintragen() {
        guard let von else { return z.zeige(T("Bitte ein Datum wählen")) }
        let ende = bis ?? von, art = art
        if ende < von { return z.zeige(T("„bis“ liegt vor „von“")) }
        z.tu { d in
            var t = tagBeginn(von), n = 0
            while tagSchluessel(t) <= ende, n < 366 { d.frei[tagSchluessel(t)] = art; t = plusTage(t, 1); n += 1 }
            return T(n == 1 ? "1 Tag eingetragen: {a}" : "{n} Tage eingetragen: {a}", ["n": n, "a": T(FREI[art]!)])
        }
        self.von = nil; bis = nil
    }
}

/// Koppeln per QR-Code; danach Stand und Beenden
private struct IPhoneBlatt: View {
    @Environment(Zustand.self) private var z
    @State private var codeZeigen = false
    var body: some View {
        Titel(T("Abgleich mit dem iPhone"))
        if let s = z.abgleich {
            if s.gekoppelt == true {
                Text(T("Gekoppelt") + " · " + T(z.abgleichFehler ? "zuletzt {t}, gerade keine Verbindung" : "zuletzt {t}", ["t": z.abgleichZuletzt])).font(.geist(14, .halbfett)).foregroundStyle(Color.ink)
                Hinweis(T("Läuft von selbst, solange die App offen ist. Übertragen wird verschlüsselt; lesen können die Daten nur deine Geräte."))
            } else {
                Hinweis(T("Am iPhone in der App ganz unten „Mit dem Mac abgleichen“ antippen und diesen Code scannen."))
            }
            if s.gekoppelt != true || codeZeigen {
                if z.abgleichFehler { Text(T("Keine Verbindung – wird von selbst wiederholt")).font(.geist(13, .halbfett)).foregroundStyle(Color.warn) }
                HStack { Spacer(); qr(s.code).accessibilityLabel(T("QR-Code zum Koppeln")); Spacer() }
                Hinweis(T("Nur dem eigenen iPhone zeigen: Wer den Code hat, kann die Daten lesen."))
            }
            HStack(spacing: 18) {
                Verweis(T("Abgleich beenden"), warn: true) { z.abgleichBeenden() }
                Spacer()
                if s.gekoppelt == true, !codeZeigen { Verweis(T("Code erneut zeigen")) { codeZeigen = true } }
                else { Kapsel(T("Code kopieren")) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s.code, forType: .string); z.zeige(T("Code kopiert")) } }
            }
        } else {
            Hinweis(T("Zeiten, Projekte und Notizen sind danach auf beiden Geräten gleich. Beim ersten Mal werden die Daten zusammengeführt, nichts wird ersetzt."))
            Hinweis(T("Übertragen wird verschlüsselt über ein eigenes Postfach im Internet. Den Schlüssel haben nur deine Geräte."))
            HStack { Spacer(); Kapsel(T("iPhone koppeln"), symbol: "qrcode", hervor: true) { z.koppeln() } }
        }
    }
    @ViewBuilder private func qr(_ text: String) -> some View {
        let f = CIFilter.qrCodeGenerator()
        let _ = (f.message = Data(text.utf8), f.correctionLevel = "M")
        if let b = f.outputImage, let c = CIContext().createCGImage(b, from: b.extent) {
            Image(decorative: c, scale: 1).interpolation(.none).resizable().frame(width: 200, height: 200).padding(16).background(rund(24).fill(.white))
        }
    }
}
