// Knöpfe im Widget. Sie ändern dieselbe Datei wie die App; danach zeichnet macOS das Widget neu.
import AppIntents

struct UmschaltenIntent: AppIntent {
    static let title: LocalizedStringResource = "Zeiterfassung starten oder stoppen"
    static let isDiscoverable = false
    func perform() async throws -> some IntentResult { try Speicher.aendern { $0.umschalten() }; return .result() }
}
struct PauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause"
    static let isDiscoverable = false
    func perform() async throws -> some IntentResult { try Speicher.aendern { $0.pauseKnopf() }; return .result() }
}
struct BlaetternIntent: AppIntent {
    static let title: LocalizedStringResource = "Projekt oder Unterprojekt wechseln"
    static let isDiscoverable = false
    @Parameter(title: "Ebene") var ebene: String
    @Parameter(title: "Richtung") var richtung: Int
    init() {}
    init(_ e: Ebene, _ r: Int) { ebene = e.rawValue; richtung = r }
    func perform() async throws -> some IntentResult { try Speicher.aendern { $0.blaettern(Ebene(rawValue: ebene) ?? .projekt, richtung) }; return .result() }
}
