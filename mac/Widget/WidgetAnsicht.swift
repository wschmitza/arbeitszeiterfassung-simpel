// Aussehen des Widgets: Uhr, Projekt, Unterprojekt, Pause. Mittel (Uhr links) und groß (Uhr oben).
import SwiftUI
import WidgetKit

struct ZeitStand: TimelineEntry { var date: Date; var daten: Daten; var fehler = false; var thema: String? }

extension ZeitStand { var schema: ColorScheme? { thema.map { $0 == "dark" ? .dark : .light } } }

struct WidgetAnsicht: View {
    @Environment(\.widgetRenderingMode) private var modus
    @Environment(\.colorScheme) private var system
    var stand: ZeitStand, gross: Bool

    var body: some View {
        let d = stand.daten
        Group {
            if stand.fehler { Text(T("Bitte die App öffnen")).font(.geist(14, .halbfett)).foregroundStyle(Color.ink) }
            else if gross {
                VStack(spacing: 14) {
                    zifferblatt(d).overlay(alignment: .bottomTrailing) { pause(d, 44) }
                    balken(d, .projekt, 44); balken(d, .unterprojekt, 44)
                }.padding(18)
            } else {
                HStack(spacing: 11) {
                    zifferblatt(d)
                    VStack(spacing: 9) {
                        balken(d, .projekt, 36); balken(d, .unterprojekt, 36)
                        HStack { Text(T("Heute {ist} h", ["ist": dauer(d.heuteMs(jetzt))])).font(.geist(11, .halbfett)).monospacedDigit().foregroundStyle(Color.mut); Spacer(); pause(d, 32) }.padding(.leading, 8).padding(.trailing, 4).frame(height: 32)
                    }
                }.padding(12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.flach, modus != .fullColor)
        .environment(\.colorScheme, modus == .fullColor ? stand.schema ?? system : system) // im Hintergrund färbt macOS selbst
    }
    private var jetzt: Ms { ms(stand.date) }

    private func zifferblatt(_ d: Daten) -> some View {
        let netto = d.laufend?.netto(jetzt) ?? 0, lage = d.lage, status = d.statusText(jetzt, kurz: true)
        return Button(intent: UmschaltenIntent()) {
            Zifferblatt(anteil: (netto / STUNDE).truncatingRemainder(dividingBy: 1), aktiv: lage != .pause, bogen: lage != .bereit) { s in
                VStack(spacing: s) {
                    // Läuft die Zeit, zählt macOS den Text selbst sekündlich hoch
                    Group { if lage == .laeuft { Text(stand.date.addingTimeInterval(-netto / 1000), style: .timer) } else { Text(dauerSek(netto)) } }
                        .font(.geist(27 * s, .halbfett)).monospacedDigit().multilineTextAlignment(.center).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.7).frame(width: 128 * s).padding(.vertical, -4 * s).schein(s)
                    Text(status.text).font(.geist(max(8, 9 * s), status.hervor ? .halbfett : .normal)).foregroundStyle(status.hervor ? Color.acc : Color.mut).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: 122 * s).schein(s)
                    Plakette(symbol: lage == .laeuft ? "stop.fill" : "play.fill", text: lage == .laeuft ? T("Stopp") : lage == .pause ? T("Weiter") : T("Start"), hervor: lage != .bereit, s: s).padding(.top, s)
                }
            }
        }.buttonStyle(.plain)
    }
    @ViewBuilder private func pause(_ d: Daten, _ groesse: CGFloat) -> some View {
        if d.lage != .bereit {
            Button(intent: PauseIntent()) { RundSymbol(symbol: d.lage == .pause ? "stop.fill" : "pause.fill", groesse: groesse) }.buttonStyle(.plain)
                .accessibilityLabel(d.lage == .pause ? T("Pause beenden, nicht weiterarbeiten") : T("Pause"))
        }
    }
    private func balken(_ d: Daten, _ ebene: Ebene, _ h: CGFloat) -> some View {
        let name = ebene == .projekt ? d.projekt(d.auswahl.projektId)?.name : d.unterprojekt(d.auswahl.unterprojektId)?.name
        let leer = ebene == .projekt ? (d.projekte.isEmpty ? T("in der App anlegen") : T("– wählen –")) : d.auswahl.projektId == nil ? T("zuerst Projekt") : T("– ohne –")
        let kann = d.kannBlaettern(ebene)
        return HStack(spacing: 5) {
            pfeil(ebene, -1, h - 8)
            VStack(spacing: 0) {
                Text(ebene == .projekt ? T("Projekt") : T("Unterprojekt")).font(.geist(h > 40 ? 10 : 8.5)).foregroundStyle(Color.mut)
                Text(name ?? leer).font(.geist(h > 40 ? 15 : 12.5, name == nil ? .mittel : .halbfett)).foregroundStyle(name == nil ? Color.mut : Color.ink).lineLimit(1).minimumScaleFactor(0.7)
            }.padding(.horizontal, h > 40 ? 8 : 6).frame(maxWidth: .infinity, maxHeight: .infinity).eingelassen(Capsule(), 3)
            pfeil(ebene, 1, h - 8)
        }.disabled(!kann).frame(height: h)
    }
    private func pfeil(_ ebene: Ebene, _ richtung: Int, _ g: CGFloat) -> some View {
        Button(intent: BlaetternIntent(ebene, richtung)) { RundSymbol(symbol: richtung > 0 ? "chevron.right" : "chevron.left", groesse: g) }.buttonStyle(.plain)
            .opacity(stand.daten.kannBlaettern(ebene) ? 1 : 0.4)
            .accessibilityLabel(ebene == .projekt ? (richtung > 0 ? T("Nächstes Projekt") : T("Voriges Projekt")) : (richtung > 0 ? T("Nächstes Unterprojekt") : T("Voriges Unterprojekt")))
    }
}
