// Zifferblatt (Maße aus index.html, 200er-Raster): Ring, vier Striche, Bogen, Zeiger mit Punkt, Nabe.
import SwiftUI

struct Zifferblatt<Inhalt: View>: View {
    var anteil: Double // 0…1, eine Runde
    var aktiv: Bool // Bogen in Akzentfarbe, sonst grau
    var bogen: Bool
    @ViewBuilder var inhalt: (CGFloat) -> Inhalt // bekommt den Maßstab (1 = 200 pt)

    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height), s = d / 200
            ZStack {
                Erhaben(form: Circle(), tiefe: max(4, 6.25 * s))
                Circle().stroke(Color.line.opacity(0.22), lineWidth: 3.6 * s).frame(width: 152 * s, height: 152 * s)
                Path { p in
                    for i in 0..<4 {
                        let a = Double(i) / 4 * 2 * .pi
                        p.move(to: punkt(a, 73, s)); p.addLine(to: punkt(a, 84, s))
                    }
                }.stroke(Color.ink, style: StrokeStyle(lineWidth: 1.2 * s, lineCap: .round))
                if bogen {
                    Circle().trim(from: 0, to: anteil).stroke(aktiv ? Color.acc : Color.mut, style: StrokeStyle(lineWidth: 3.6 * s, lineCap: .round))
                        .rotationEffect(.degrees(-90)).frame(width: 152 * s, height: 152 * s)
                }
                ZStack {
                    Path { p in p.move(to: CGPoint(x: 100 * s, y: 92 * s)); p.addLine(to: CGPoint(x: 100 * s, y: 39 * s)) }
                        .stroke(Color.ink, style: StrokeStyle(lineWidth: 1.6 * s, lineCap: .round))
                    Circle().fill(aktiv || !bogen ? Color.acc : Color.mut).frame(width: 8.4 * s, height: 8.4 * s).position(x: 100 * s, y: 24 * s)
                }.rotationEffect(.degrees(anteil * 360))
                Erhaben(form: Circle(), tiefe: 1.5 * s).frame(width: 15 * s, height: 15 * s)
                inhalt(s).offset(y: 34 * s)
            }
            .frame(width: d, height: d).position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
    private func punkt(_ a: Double, _ r: Double, _ s: CGFloat) -> CGPoint { CGPoint(x: (100 + sin(a) * r) * s, y: (100 - cos(a) * r) * s) }
}

extension View {
    /// Hintergrundschein, damit Schrift über dem Zeiger lesbar bleibt
    func schein(_ s: CGFloat) -> some View { shadow(color: .bg, radius: 2 * s).shadow(color: .bg, radius: 4 * s).zIndex(1) }
}

/// Knopf-Plakette im Zifferblatt (Start, Stopp, Weiter)
struct Plakette: View {
    var symbol: String, text: String, hervor: Bool, s: CGFloat
    var body: some View {
        let t = HStack(spacing: 4.5 * s) { Image(systemName: symbol).font(.system(size: 7.5 * s, weight: .bold)); Text(text).font(.geist(max(8, 9 * s), .halbfett)) }.lineLimit(1).fixedSize()
            .padding(.horizontal, 9 * s).padding(.vertical, 4 * s)
        if hervor { t.akzent(Capsule()) } else { t.foregroundStyle(Color.ink).erhaben(Capsule(), 2 * s) }
    }
}

/// Balken in den Vertiefungen, rechter Rand als Welle
struct Welle: Shape {
    var anteil: Double, hub: CGFloat, phase: Double
    func path(in r: CGRect) -> Path {
        let x = r.width * min(1, max(0, anteil))
        guard x >= 2 else { return Path() }
        var p = Path(); p.move(to: .zero); p.addLine(to: CGPoint(x: x, y: 0))
        for y in stride(from: CGFloat(0), through: r.height, by: 3) {
            p.addLine(to: CGPoint(x: x + sin(y / r.height * .pi * 2.4 + phase) * hub * sin(.pi * y / r.height), y: y))
        }
        p.addLine(to: CGPoint(x: 0, y: r.height)); p.closeSubpath()
        return p
    }
}
let FLUESSIG = LinearGradient(colors: [.acc2.opacity(0.55), Color(red: 1, green: 0.333, blue: 0.153).opacity(0.55)], startPoint: .leading, endPoint: .trailing)
