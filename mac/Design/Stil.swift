// „Liquid Neumorphism“: erhabene und eingelassene Flächen, Schrift Geist, Farben aus app.css.
import SwiftUI
import CoreText

extension Color {
    static let bg = Color("bg", bundle: buendel), ink = Color("ink", bundle: buendel), mut = Color("mut", bundle: buendel), line = Color("line", bundle: buendel)
    static let well = Color("well", bundle: buendel), dk = Color("dk", bundle: buendel), hl = Color("hl", bundle: buendel)
    static let acc = Color("acc", bundle: buendel), acc2 = Color("acc2", bundle: buendel), warn = Color("warn", bundle: buendel)
}
let AKZENT = LinearGradient(colors: [.acc, .acc2], startPoint: .leading, endPoint: .trailing)

enum Schrift {
    /// Einmal je Prozess anmelden (App, Widget, Tests)
    static let geladen: Bool = {
        for s in ["Regular", "Medium", "SemiBold", "Bold"] {
            if let u = buendel.url(forResource: "Geist-\(s)", withExtension: "ttf", subdirectory: "Schriften") { CTFontManagerRegisterFontsForURL(u as CFURL, .process, nil) }
        }
        return true
    }()
}
extension Font {
    enum Staerke: String { case normal = "Regular", mittel = "Medium", halbfett = "SemiBold", fett = "Bold" }
    static func geist(_ groesse: CGFloat, _ s: Staerke = .normal) -> Font { _ = Schrift.geladen; return .custom("Geist-\(s.rawValue)", fixedSize: groesse) }
}

/// Auf dem Schreibtisch zeigt macOS Widgets im Hintergrund einfarbig; dort würden Schatten zu Matsch, daher flach.
private struct FlachKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var flach: Bool { get { self[FlachKey.self] } set { self[FlachKey.self] = newValue } } }

struct Erhaben<S: Shape>: View {
    @Environment(\.flach) private var flach
    var form: S
    var tiefe: CGFloat = 10 // Versatz in px wie in app.css (.up = 10, .upS = 5)
    var body: some View {
        if flach { form.fill(.primary.opacity(0.10)) } else {
            form.fill(Color.bg.shadow(.drop(color: .dk, radius: tiefe * 1.1, x: tiefe, y: tiefe)).shadow(.drop(color: .hl, radius: tiefe * 1.1, x: -tiefe, y: -tiefe)))
        }
    }
}
struct Eingelassen<S: Shape>: View {
    @Environment(\.flach) private var flach
    var form: S
    var tiefe: CGFloat = 6
    var body: some View {
        if flach { form.fill(.primary.opacity(0.06)) } else {
            form.fill(Color.well.shadow(.inner(color: .dk, radius: tiefe, x: tiefe, y: tiefe)).shadow(.inner(color: .hl, radius: tiefe, x: -tiefe, y: -tiefe)))
        }
    }
}
extension View {
    func erhaben<S: Shape>(_ form: S, _ tiefe: CGFloat = 10) -> some View { background(Erhaben(form: form, tiefe: tiefe)) }
    func eingelassen<S: Shape>(_ form: S, _ tiefe: CGFloat = 6) -> some View { background(Eingelassen(form: form, tiefe: tiefe)) }
    func akzent<S: Shape>(_ form: S) -> some View { foregroundStyle(.white).background(form.fill(AKZENT)) }
}
func rund(_ r: CGFloat) -> RoundedRectangle { RoundedRectangle(cornerRadius: r, style: .continuous) }

/// Knopf ohne eigenes Aussehen, gibt beim Drücken leicht nach
struct Tasten: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).scaleEffect(configuration.isPressed ? 0.97 : 1).opacity(configuration.isPressed ? 0.85 : 1)
    }
}
extension ButtonStyle where Self == Tasten { static var tasten: Tasten { Tasten() } }

/// Runder erhabener Knopf mit Symbol – nur das Aussehen, damit ihn auch das Widget mit seinen Intents nutzen kann
struct RundSymbol: View {
    var symbol: String
    var groesse: CGFloat = 44
    var body: some View {
        Image(systemName: symbol).font(.system(size: groesse * 0.34, weight: .semibold)).foregroundStyle(Color.ink)
            .frame(width: groesse, height: groesse).erhaben(Circle(), groesse * 0.11).contentShape(Circle())
    }
}
