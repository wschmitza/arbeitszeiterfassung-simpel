// Abgleich mit der iPhone-App über ein verschlüsseltes Postfach (Dienst: abgleich/worker.js, Gegenstück: js/abgleich.js).
// Der Mac erzeugt das Geheimnis; daraus entstehen Postfachnummer, Zugang und Schlüssel. Beim Dienst kommen nur Nummer, Zugang
// und verschlüsselte Daten an. Zusammengeführt wird auf den Geräten, siehe Zusammen.swift.
import Foundation
import CryptoKit

/// Liegt als abgleich.json neben den Daten, nur für den angemeldeten Benutzer lesbar.
/// Nicht im Schlüsselbund: Ohne feste Signatur fragte macOS dort nach jedem Update nach dem Passwort.
struct AbgleichStand: Codable, Equatable {
    var geheim: String
    var version: Double = 0 // Nummer von `basis` im Postfach
    var basis: Satz? // letzter gemeinsamer Stand
    var zuletzt: Ms?
    var gekoppelt: Bool? // das iPhone hat schon einmal geschrieben
    var code: String { "zeitgeld1:" + geheim }

    static func neu() -> AbgleichStand { AbgleichStand(geheim: SymmetricKey(size: .bits256).withUnsafeBytes { Abgleich.b64(Data($0)) }) }

    private static var datei: URL { Speicher.ordner.appendingPathComponent("abgleich.json") }
    static func laden() -> AbgleichStand? { (try? Data(contentsOf: datei)).flatMap { try? JSONDecoder().decode(Self.self, from: $0) } }
    func sichern() throws { try Speicher.schreiben(JSONEncoder().encode(self), nach: Self.datei, nurIch: true) }
    static func loeschen() { try? FileManager.default.removeItem(at: datei) }
}

enum Abgleich {
    static let adresse = "https://zeitgeld-abgleich.wschmitza.workers.dev"
    enum Fehler: Error { case beendet, dienst }

    /// Ein Abgleich der Datendatei; gibt den neuen Stand zurück. Wurde der Abgleich währenddessen beendet, bleibt er es.
    static func lauf(_ s: AbgleichStand) async throws -> AbgleichStand {
        var neu = s
        try await lauf(s, { f in try Speicher.aendern(f) }) { if AbgleichStand.laden()?.geheim == s.geheim { try $0.sichern() }; neu = $0 }
        return neu
    }

    /// Zugriff auf die eigenen Daten: in der App `Speicher.aendern`, in den Tests ein gedachtes Gerät
    typealias Aendern = ((inout Daten) throws -> Void) throws -> Void

    struct Schluessel {
        var id: String, zugang: String, aes: SymmetricKey
        init(_ geheim: String) throws {
            guard let roh = Abgleich.ausB64(geheim), roh.count == 32 else { throw Fehler.dienst }
            func ab(_ info: String, _ n: Int) -> SymmetricKey { HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: roh), info: Data("zeitgeld \(info)".utf8), outputByteCount: n) }
            func hex(_ k: SymmetricKey) -> String { k.withUnsafeBytes { $0.map { String(format: "%02x", $0) }.joined() } }
            id = hex(ab("postfach", 16)); zugang = hex(ab("zugang", 32)); aes = ab("inhalt", 32)
        }
        /// JSON → gepackt → verschlüsselt: 12 Byte Zufall, dann Inhalt mit Prüfsumme (AES-256-GCM)
        func packen(_ d: Satz) throws -> Data {
            let klar = try (JSONEncoder().encode(d) as NSData).compressed(using: .zlib) as Data
            return try AES.GCM.seal(klar, using: aes, authenticating: Data(id.utf8)).combined!
        }
        func auspacken(_ b: Data) throws -> Satz {
            let klar = try AES.GCM.open(AES.GCM.SealedBox(combined: b), using: aes, authenticating: Data(id.utf8))
            return try JSONDecoder().decode(Satz.self, from: (klar as NSData).decompressed(using: .zlib) as Data)
        }
        func ruf(_ art: String, _ version: Double, _ inhalt: Data? = nil) async throws -> (status: Int, inhalt: Data, version: Double) {
            var r = URLRequest(url: URL(string: "\(Abgleich.adresse)/p/\(id)")!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            r.httpMethod = art; r.httpBody = inhalt
            r.setValue("Bearer " + zugang, forHTTPHeaderField: "Authorization"); r.setValue(String(Int(version)), forHTTPHeaderField: "X-Version")
            let (d, a) = try await Abgleich.netz.data(for: r)
            guard let a = a as? HTTPURLResponse else { throw Fehler.dienst }
            if a.statusCode == 410 { throw Fehler.beendet }
            guard [200, 204, 404, 409].contains(a.statusCode) else { throw Fehler.dienst }
            return (a.statusCode, d, a.value(forHTTPHeaderField: "X-Version").flatMap(Double.init) ?? 0)
        }
    }
    private static let netz = URLSession(configuration: .ephemeral)
    static func b64(_ d: Data) -> String { d.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
    static func ausB64(_ s: String) -> Data? {
        let t = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        return Data(base64Encoded: t + String(repeating: "=", count: (4 - t.count % 4) % 4))
    }

    /// Ein Abgleich. Ergebnis ist der neue Stand; `melde` bekommt ihn schon, sobald die Daten übernommen sind.
    static func lauf(_ anfang: AbgleichStand, _ aendern: Aendern, _ melde: (AbgleichStand) throws -> Void) async throws {
        let k = try Schluessel(anfang.geheim)
        var s = anfang
        for _ in 0..<6 {
            if s.basis == nil { s.version = 0 }
            let a = try await k.ruf("POST", s.version)
            var fern: Satz?
            if a.status == 200 {
                fern = try k.auspacken(a.inhalt)
                guard fern!["version"] == .zahl(1) else { throw Fehler.dienst }
                s.version = a.version; s.gekoppelt = true
            } else if a.status == 204 { fern = s.basis } else { s.version = 0 } // noch leer oder verfallen: (neu) anlegen
            let b = s.basis, r = fern
            func eigen(_ d: Daten) throws -> Satz { let x = try d.nutzlast(); return b == nil && r != nil ? Zusammen.namenAngleichen(x, r!) : x }
            var lokal = Satz()
            try aendern { lokal = try eigen($0) }
            let m = r.map { Zusammen.fuehren(b, lokal, $0) } ?? lokal
            if m != r {
                let p = try await k.ruf("PUT", s.version, k.packen(m))
                if p.status != 200 { if p.status == 404 { s.version = 0 }; continue } // das iPhone war schneller
                s.version = p.version
            }
            var neu = Satz()
            try aendern { d in
                let jetzt = try eigen(d)
                neu = jetzt == lokal ? m : Zusammen.fuehren(lokal, jetzt, m) // Eingaben während der Übertragung
                if try neu != d.nutzlast() { d = try d.mit(nutzlast: neu) }
                neu = try d.nutzlast()
            }
            s.basis = m; s.zuletzt = jetztMs()
            try melde(s)
            if neu == m { return }
        }
    }
    static func beenden(_ s: AbgleichStand) async throws { _ = try await Schluessel(s.geheim).ruf("DELETE", 0) }
}
