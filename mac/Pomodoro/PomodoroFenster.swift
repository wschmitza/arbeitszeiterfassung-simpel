// Symbol in der Menüleiste und das Fenster darunter. MenuBarExtra schließt sein Fenster, sobald man woanders hinklickt;
// dieses hier bleibt über allen Fenstern stehen, bis man das Symbol erneut anklickt. Es lässt sich an freien Stellen verschieben.
import SwiftUI

@MainActor final class PomodoroFenster: NSObject {
    static let eines = PomodoroFenster()
    private let symbol = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private lazy var tafel: Tafel = {
        let t = Tafel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 480), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        t.level = .floating; t.hidesOnDeactivate = false; t.isReleasedWhenClosed = false; t.isMovableByWindowBackground = true
        t.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary] // .stationary: bleibt auch bei „Schreibtisch einblenden“ (Klick auf den Hintergrund)
        t.isOpaque = false; t.backgroundColor = .clear; t.hasShadow = true; t.title = "Pomodoro"
        let h = Sofort(rootView: AnyView(Inhalt().environment(PomodoroZustand.einer).environment(Zustand.einer))); h.sizingOptions = []
        t.contentView = h
        return t
    }()

    func einrichten() {
        symbol.button?.target = self; symbol.button?.action = #selector(umschalten); symbol.button?.imagePosition = .imageLeading
        symbol.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        zeichnen()
    }
    /// Zeichnet das Symbol und meldet sich für die nächste Änderung an
    private func zeichnen() {
        withObservationTracking {
            let z = PomodoroZustand.einer
            symbol.button?.image = PomodoroLeiste.ring(z.p.angefangen ? z.p.anteil(z.jetzt) : 0, pause: z.p.phase != .fokus)
            symbol.button?.title = z.p.angefangen ? " " + z.restText : ""
        } onChange: { DispatchQueue.main.async { MainActor.assumeIsolated { PomodoroFenster.eines.zeichnen() } } }
    }
    @objc private func umschalten() {
        if tafel.isVisible { tafel.orderOut(nil); symbol.button?.highlight(false); return }
        if let k = symbol.button, let f = k.window {
            let s = f.convertToScreen(k.convert(k.bounds, to: nil)), sicht = (f.screen ?? NSScreen.main)?.visibleFrame ?? .zero
            tafel.setFrameTopLeftPoint(NSPoint(x: min(max(s.midX - tafel.frame.width / 2, sicht.minX + 8), sicht.maxX - tafel.frame.width - 8), y: s.minY - 6))
        }
        tafel.orderFrontRegardless()
        DispatchQueue.main.async { self.symbol.button?.highlight(true) } // nach dem Loslassen der Maus
    }
    /// Neue Höhe (Timer oder Einstellungen); die Oberkante bleibt stehen
    fileprivate func hoehe(_ h: CGFloat) {
        guard h > 0, abs(h - tafel.frame.height) > 0.5 else { return }
        var f = tafel.frame; f.origin.y = f.maxY - h; f.size.height = h
        tafel.setFrame(f, display: true); tafel.invalidateShadow()
    }

    private final class Tafel: NSPanel { override var canBecomeKey: Bool { true } }
    /// Knöpfe reagieren auf den ersten Klick, auch wenn gerade eine andere App vorn ist
    private final class Sofort: NSHostingView<AnyView> { override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true } }
    private struct Inhalt: View {
        @Environment(Zustand.self) private var z
        var body: some View {
            PomodoroAnsicht().id(z.sprache).fixedSize().clipShape(rund(18))
                .background { GeometryReader { g in Color.clear.onAppear { melden(g.size.height) }.onChange(of: g.size.height) { melden(g.size.height) } } }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        private func melden(_ h: CGFloat) { DispatchQueue.main.async { PomodoroFenster.eines.hoehe(h) } }
    }
}
