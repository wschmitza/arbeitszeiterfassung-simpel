import SwiftUI
import WidgetKit

@main
struct ZeitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "zeit", provider: Quelle()) { stand in
            Rahmen(stand: stand).containerBackground(for: .widget) { Color.bg }
        }
        .configurationDisplayName(T("Zeiterfassung"))
        .description(T("Zeit starten, pausieren und einem Projekt zuordnen."))
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
private struct Rahmen: View {
    @Environment(\.widgetFamily) private var familie
    var stand: ZeitStand
    var body: some View { WidgetAnsicht(stand: stand, gross: familie == .systemLarge) }
}

struct Quelle: TimelineProvider {
    private func stand(_ t: Date = .now) -> ZeitStand {
        Sprache.aktuell = Sprache.gespeichert()
        do { return ZeitStand(date: t, daten: try Speicher.laden()) } catch { return ZeitStand(date: t, daten: Daten(), fehler: true) }
    }
    func placeholder(in _: Context) -> ZeitStand { ZeitStand(date: .now, daten: Daten()) }
    func getSnapshot(in _: Context, completion: @escaping (ZeitStand) -> Void) { completion(stand()) }
    func getTimeline(in _: Context, completion: @escaping (Timeline<ZeitStand>) -> Void) {
        let erster = stand()
        // Ziffern zählen von selbst; Zeiger und Bogen rücken jede Minute vor. Ohne laufende Zeit genügt ein Bild bis Mitternacht.
        if erster.daten.lage == .laeuft {
            let bilder = (0..<60).map { i in var e = erster; e.date = erster.date.addingTimeInterval(Double(i) * 60); return e }
            completion(Timeline(entries: bilder, policy: .atEnd))
        } else { completion(Timeline(entries: [erster], policy: .after(date(plusTage(mitternacht(jetztMs()), 1))))) }
    }
}
