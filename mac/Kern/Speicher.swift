// Eine JSON-Datei für App und Widget: ~/Library/Application Support/Zeiterfassung/daten.json.
// Jede Änderung liest den neuesten Stand, ändert ihn und schreibt ihn unter einer Dateisperre zurück,
// damit sich App und Widget nicht gegenseitig überschreiben.
import Foundation

enum Speicher {
    static let ordner: URL = {
        if let o = ProcessInfo.processInfo.environment["ZEIT_ORDNER"] { return URL(fileURLWithPath: o, isDirectory: true) }
        // Das Widget läuft in der Sandbox; NSHomeDirectory() wäre dort sein Container
        let heim = getpwuid(getuid()).flatMap { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: heim, isDirectory: true).appendingPathComponent("Library/Application Support/Zeiterfassung", isDirectory: true)
    }()
    static var datei: URL { ordner.appendingPathComponent("daten.json") }

    enum Fehler: LocalizedError {
        case defekt, sperre
        var errorDescription: String? { self == .defekt ? T("Die Datendatei ist nicht lesbar.") : T("Die Datendatei ist gesperrt.") }
    }

    /// Keine Datei → leere Daten. Unlesbare Datei → Fehler, damit sie nie mit leeren Daten überschrieben wird.
    static func laden() throws -> Daten {
        let inhalt: Data
        do { inhalt = try Data(contentsOf: datei) } catch let f as CocoaError where f.code == .fileReadNoSuchFile { return Daten() }
        do { return try Daten.lesen(inhalt) } catch { throw Fehler.defekt }
    }

    @discardableResult
    static func aendern<R>(_ f: (inout Daten) throws -> R) throws -> (daten: Daten, ergebnis: R) {
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        let fd = open(ordner.appendingPathComponent(".sperre").path, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0, flock(fd, LOCK_EX) == 0 else { if fd >= 0 { close(fd) }; throw Fehler.sperre }
        defer { flock(fd, LOCK_UN); close(fd) }
        let vorher = try laden()
        var d = vorher
        let r = try f(&d)
        if d != vorher { try schreiben(d.json(), nach: datei) }
        return (d, r)
    }

    /// Erst daneben schreiben, dann umbenennen: Die Datei ist nie halb geschrieben.
    static func schreiben(_ inhalt: Data, nach ziel: URL, nurIch: Bool = false) throws {
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        let neu = ordner.appendingPathComponent(".neu-\(UUID().uuidString)")
        try inhalt.write(to: neu)
        if nurIch { chmod(neu.path, 0o600) }
        if rename(neu.path, ziel.path) != 0 { let e = errno; try? FileManager.default.removeItem(at: neu); throw POSIXError(.init(rawValue: e) ?? .EIO) }
    }

    /// Unlesbare Datei beiseitelegen (nicht löschen). Gibt den neuen Namen zurück.
    static func beiseite() throws -> String {
        let name = "daten-defekt-\(Int(jetztMs())).json"
        try FileManager.default.moveItem(at: datei, to: ordner.appendingPathComponent(name))
        return name
    }
}
