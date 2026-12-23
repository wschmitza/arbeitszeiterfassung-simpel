// Formatierer für Zeiten und Daten (deutsch/englisch), entspricht js/format.js.
import Foundation

private let kalender = Calendar(identifier: .gregorian)
/// Eine Zeitzone für Rechnen und Anzeigen; die Tests setzen sie fest
var zeitzone = TimeZone.autoupdatingCurrent
func kal() -> Calendar { var k = kalender; k.timeZone = zeitzone; k.firstWeekday = 2; k.minimumDaysInFirstWeek = 4; return k }

func date(_ t: Ms) -> Date { Date(timeIntervalSince1970: t / 1000) }
func ms(_ d: Date) -> Ms { (d.timeIntervalSince1970 * 1000).rounded() }
func zwei(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }

func tagSchluessel(_ t: Ms) -> String {
    let c = kal().dateComponents([.year, .month, .day], from: date(t))
    return "\(c.year!)-\(zwei(c.month!))-\(zwei(c.day!))"
}
/// 'JJJJ-MM-TT' → Tagesbeginn (lokale Zeit)
func tagBeginn(_ s: String) -> Ms {
    let t = s.split(separator: "-").compactMap { Int($0) }
    guard t.count == 3, let d = kal().date(from: DateComponents(year: t[0], month: t[1], day: t[2])) else { return 0 }
    return ms(d)
}
func mitternacht(_ t: Ms) -> Ms { ms(kal().startOfDay(for: date(t))) }
func plusTage(_ t: Ms, _ n: Int) -> Ms { ms(kal().date(byAdding: .day, value: n, to: date(t))!) }
/// Wochentag, Montag = 0
func wochentag(_ t: Ms) -> Int { (kal().component(.weekday, from: date(t)) + 5) % 7 }
func kw(_ t: Ms) -> Int { kal().component(.weekOfYear, from: date(t)) }

func uhr(_ t: Ms) -> String { let c = kal().dateComponents([.hour, .minute], from: date(t)); return "\(zwei(c.hour!)):\(zwei(c.minute!))" }
func gebiet() -> Locale { Locale(identifier: Sprache.aktuell == .en ? "en_GB" : "de_DE") }
func mitMuster(_ t: Ms, _ muster: String) -> String {
    let f = DateFormatter(); f.locale = gebiet(); f.calendar = kal(); f.timeZone = zeitzone; f.dateFormat = muster
    return f.string(from: date(t))
}
func datum(_ t: Ms) -> String { mitMuster(t, Sprache.aktuell == .en ? "d MMM yyyy" : "dd.MM.yyyy") }
func datumKurz(_ s: String) -> String { mitMuster(tagBeginn(s), Sprache.aktuell == .en ? "d MMM yy" : "dd.MM.yy") }

/// Dauer als h:mm
func dauer(_ t: Ms) -> String { let m = Int((t / MINUTE + 0.5).rounded(.down)); return "\(m / 60):\(zwei(abs(m % 60)))" }
/// Dauer als h:mm:ss (Zifferblatt)
func dauerSek(_ t: Ms) -> String { let s = max(0, Int(t / 1000)); return "\(s / 3600):\(zwei(s / 60 % 60)):\(zwei(s % 60))" }
func vorzeichen(_ t: Ms, minus: String = "−") -> String { ((t / MINUTE + 0.5).rounded(.down) < 0 ? minus : "+") + dauer(abs(t)) }
func dezimal(_ t: Ms) -> String { zahlText(String(format: "%.2f", t / STUNDE)) }
private func zahlText(_ s: String) -> String { Sprache.aktuell == .en ? s : s.replacingOccurrences(of: ".", with: ",") }
/// Zahl für Eingabefelder: 8, 7,5
func zahl(_ h: Double) -> String { zahlText(h == h.rounded() ? String(Int(h)) : String(h)) }
/// Zahl aus einem Eingabefeld; akzeptiert Komma und Punkt
func zahlLesen(_ s: String) -> Double? {
    let t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
    guard t.range(of: #"^\d*\.?\d+$|^\d+\.$"#, options: .regularExpression) != nil else { return nil }
    return Double(t)
}

/// „3:30“, „-1:15“, „2,5“, „+2“ in ms; nil bei ungültiger Eingabe
func stundenLesen(_ s: String) -> Ms? {
    var t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "−", with: "-")
    if t.isEmpty { return 0 }
    var vz = 1.0
    if t.hasPrefix("-") { vz = -1; t.removeFirst() } else if t.hasPrefix("+") { t.removeFirst() }
    let teile = t.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
    let h: Double
    if teile.count == 2 {
        guard let a = Int(teile[0]), let b = Int(teile[1]), a >= 0, (0..<60).contains(b) else { return nil }
        h = Double(a) + Double(b) / 60
    } else { guard teile.count == 1, let z = zahlLesen(t) else { return nil }; h = z }
    return (vz * h * 60).rounded() * MINUTE
}

/// Uhrzeit aus einem Feld: „9“, „9:30“, „930“, „0930“ → (Stunde, Minute)
func uhrzeitLesen(_ s: String) -> (Int, Int)? {
    let t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ".", with: ":")
    let h: Int?, m: Int?
    if t.contains(":") {
        let x = t.split(separator: ":", omittingEmptySubsequences: false); guard x.count == 2 else { return nil }
        h = Int(x[0]); m = Int(x[1])
    } else if t.count <= 2 { h = Int(t); m = 0 } else if t.count <= 4 { h = Int(t.dropLast(2)); m = Int(t.suffix(2)) } else { return nil }
    guard let h, let m, (0..<24).contains(h), (0..<60).contains(m) else { return nil }
    return (h, m)
}
func mitUhrzeit(_ tag: Ms, _ h: Int, _ m: Int) -> Ms { ms(kal().date(bySettingHour: h, minute: m, second: 0, of: date(tag)) ?? date(tag)) }
