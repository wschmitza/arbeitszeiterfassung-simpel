// Wiederkehrende Bedienelemente im Stil der iPhone-App.
import SwiftUI

struct Karte<Inhalt: View>: View {
    @ViewBuilder var inhalt: Inhalt
    var body: some View { VStack(alignment: .leading, spacing: 12) { inhalt }.padding(18).frame(maxWidth: .infinity, alignment: .leading).erhaben(rund(30)) }
}
struct Titel: View { var text: String; init(_ t: String) { text = t }; var body: some View { Text(text).font(.geist(15, .halbfett)).foregroundStyle(Color.ink) } }
struct Hinweis: View { var text: String; init(_ t: String) { text = t }; var body: some View { Text(text).font(.geist(12)).foregroundStyle(Color.mut).fixedSize(horizontal: false, vertical: true) } }

struct Verweis: View {
    var text: String, warn = false, tu: () -> Void
    init(_ t: String, warn: Bool = false, tu: @escaping () -> Void) { text = t; self.warn = warn; self.tu = tu }
    var body: some View { Button(action: tu) { Text(text).underline().font(.geist(12)).foregroundStyle(warn ? Color.warn : Color.mut) }.buttonStyle(.tasten) }
}
struct Kapsel: View {
    var text: String, symbol: String?, hervor: Bool, tu: () -> Void
    init(_ t: String, symbol: String? = nil, hervor: Bool = false, tu: @escaping () -> Void) { text = t; self.symbol = symbol; self.hervor = hervor; self.tu = tu }
    var body: some View {
        Button(action: tu) {
            let l = HStack(spacing: 6) { if let symbol { Image(systemName: symbol).font(.system(size: 12, weight: .semibold)) }; Text(text).font(.geist(13, .halbfett)).lineLimit(1) }
                .padding(.horizontal, 16).frame(minHeight: 36)
            if hervor { l.akzent(Capsule()) } else { l.foregroundStyle(Color.ink).erhaben(Capsule(), 5) }
        }.buttonStyle(.tasten)
    }
}

/// Umschalter mit eingelassener Mulde und erhabener Auswahl
struct Segmente<W: Hashable>: View {
    var werte: [(W, String)], auswahl: W, spalten: Int, gesperrt: Set<W> = [], waehle: (W) -> Void
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: spalten), spacing: 6) {
            ForEach(werte, id: \.0) { w, name in
                Button { waehle(w) } label: {
                    Text(name).font(.geist(13, w == auswahl ? .halbfett : .mittel)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background { if w == auswahl { Erhaben(form: rund(14), tiefe: 3) } }
                }.buttonStyle(.tasten).disabled(gesperrt.contains(w)).opacity(gesperrt.contains(w) ? 0.4 : 1)
                    .accessibilityAddTraits(w == auswahl ? .isSelected : [])
            }
        }.padding(6).eingelassen(rund(20), 4)
    }
}

/// Textfeld, das beim Verlassen oder mit Enter übernimmt. `uebernehmen` gibt false zurück, wenn die Eingabe ungültig war.
struct Eingabe: View {
    var wert: String, platzhalter = "", ausrichtung = TextAlignment.leading, groesse: CGFloat = 14
    var uebernehmen: (String) -> Bool
    @State private var text = ""
    @FocusState private var fokus: Bool
    var body: some View {
        TextField("", text: $text, prompt: Text(platzhalter).foregroundStyle(Color.mut.opacity(0.7)))
            .textFieldStyle(.plain).font(.geist(groesse, .mittel)).monospacedDigit().foregroundStyle(Color.ink).multilineTextAlignment(ausrichtung).focused($fokus)
            .onAppear { text = wert }
            .onChange(of: wert) { if !fokus { text = wert } }
            .onSubmit { fertig() }
            .onChange(of: fokus) { if !fokus { fertig() } }
    }
    private func fertig() { if text != wert, !uebernehmen(text) { text = wert } else if !fokus { DispatchQueue.main.async { if !fokus { text = wert } } } }
}

/// Beschriftetes Feld in einer Mulde
struct Feld<Inhalt: View>: View {
    var name: String; @ViewBuilder var inhalt: Inhalt
    var body: some View {
        VStack(alignment: .leading, spacing: 2) { Text(name).font(.geist(11)).foregroundStyle(Color.mut).lineLimit(1); inhalt }
            .padding(.horizontal, 14).padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading).eingelassen(rund(16), 3.5)
    }
}

/// Datum als Text; ein Klick öffnet einen Kalender
struct DatumFeld: View {
    var name: String, wert: String?, leerbar = false, bis: Ms? = nil, waehle: (String?) -> Void
    @State private var offen = false
    var body: some View {
        Button { offen = true } label: {
            Feld(name: name) { Text(wert.map { datum(tagBeginn($0)) } ?? "–").font(.geist(14, .mittel)).monospacedDigit().foregroundStyle(wert == nil ? Color.mut : Color.ink).lineLimit(1).fixedSize() }
        }.buttonStyle(.tasten)
            .popover(isPresented: $offen, arrowEdge: .bottom) {
                VStack(spacing: 10) {
                    let auswahl = Binding(get: { date(wert.map(tagBeginn) ?? jetztMs()) }, set: { waehle(tagSchluessel(ms($0))); offen = false })
                    Group {
                        if let bis { DatePicker("", selection: auswahl, in: ...date(bis), displayedComponents: .date) } else { DatePicker("", selection: auswahl, displayedComponents: .date) }
                    }.datePickerStyle(.graphical).labelsHidden().tint(Color.acc).environment(\.locale, gebiet())
                    if wert == nil { Verweis(T("Heute")) { waehle(tagSchluessel(jetztMs())); offen = false } }
                    else if leerbar { Verweis(T("Datum entfernen")) { waehle(nil); offen = false } }
                }.padding(14).background(Color.bg)
            }
    }
}

struct Schalter: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { withAnimation(.spring(duration: 0.35, bounce: 0.35)) { configuration.isOn.toggle() } } label: {
            HStack {
                configuration.label.font(.geist(13)).foregroundStyle(Color.ink)
                Spacer(minLength: 10)
                Eingelassen(form: Capsule(), tiefe: 3).overlay { Capsule().fill(AKZENT).opacity(configuration.isOn ? 1 : 0) }
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) { Circle().fill(Color.bg).shadow(color: .black.opacity(0.25), radius: 2, x: 1, y: 1).padding(3) }
                    .frame(width: 44, height: 24)
            }
        }.buttonStyle(.tasten).accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}
