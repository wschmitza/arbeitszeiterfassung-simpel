// Notizen in der Systemsuche (Spotlight). Der Index liegt nur auf diesem Mac; ein Klick auf den Treffer öffnet die Notiz in der App.
import CoreSpotlight
import OSLog
import UniformTypeIdentifiers

@MainActor enum NotizSuche {
    private struct Punkt: Equatable { var titel: String; var text: String }
    private static let BEREICH = "notizen"
    private nonisolated static let log = Logger(subsystem: "io.github.wschmitza.zeiterfassung", category: "suche")
    private static var stand: [String: Punkt]? // nil = seit dem Start noch nicht abgeglichen

    /// Bringt den Index auf den Stand der Daten; schreibt nur, was sich geändert hat (auch umbenannte Projekte)
    static func abgleichen(_ d: Daten) {
        var neu: [String: Punkt] = [:]
        for (id, text) in d.notizen { if let zu = d.zuordnung(notiz: id) { neu[id] = Punkt(titel: d.bezeichnung(zu), text: text) } }
        guard neu != stand else { return }
        let index = CSSearchableIndex.default(), alt = stand
        stand = neu
        let dazu = neu.filter { alt?[$0.key] != $0.value }.map { id, p in
            let a = CSSearchableItemAttributeSet(contentType: .text)
            a.title = p.titel; a.displayName = p.titel
            a.contentDescription = String(p.text.prefix(300)); a.textContent = p.text
            a.keywords = [T("Notizen"), T("Zeiterfassung"), T("Zeitgeld")]
            let x = CSSearchableItem(uniqueIdentifier: id, domainIdentifier: BEREICH, attributeSet: a)
            x.expirationDate = .distantFuture // sonst nach einem Monat gelöscht
            return x
        }
        let schreiben = { @Sendable in
            guard !dazu.isEmpty else { return }
            index.indexSearchableItems(dazu) { f in if let f { log.error("Index: \(f.localizedDescription, privacy: .public)") } else { log.notice("Index: \(dazu.count) Notizen") } }
        }
        if let alt {
            let weg = alt.keys.filter { neu[$0] == nil }
            if !weg.isEmpty { index.deleteSearchableItems(withIdentifiers: weg) { _ in } }
            schreiben()
        } else { index.deleteSearchableItems(withDomainIdentifiers: [BEREICH]) { _ in schreiben() } } // beim Start einmal neu aufbauen
    }
    static func geoeffnet(_ a: NSUserActivity) {
        guard a.activityType == CSSearchableItemActionType, let id = a.userInfo?[CSSearchableItemActivityIdentifier] as? String else { return }
        Zustand.einer.notizZeigen(id); Fenster.oeffnen()
    }
}
