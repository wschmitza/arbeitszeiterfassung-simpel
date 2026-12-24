// Notizen in der Mitte des Fensters: endloses Textfeld je Projekt/Unterprojekt mit Befehlen („/to-do“ …) und Kästchen zum Abhaken.
// Die Regeln (Listen fortsetzen, Befehle) stehen in Kern/Notiz.swift, hier nur Darstellung und Tasten.
import SwiftUI

struct Notizen: View {
    @Environment(Zustand.self) private var z
    @State private var menue = NotizMenue()

    var body: some View {
        let id = z.notizId, aktuell = z.d.notizZiel
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Titel(T("Notizen"))
                if let id, let zu = z.d.zuordnung(notiz: id) {
                    if zu.projektId == z.d.auswahl.projektId, let p = z.d.projekt(zu.projektId), let u = z.d.unterprojekt(z.d.auswahl.unterprojektId), id == p.id || id == u.id {
                        reiter(p.id, p.name, id); reiter(u.id, u.name, id)
                    } else {
                        Text(z.d.bezeichnung(zu)).font(.geist(12)).foregroundStyle(Color.mut).lineLimit(1)
                        // Über die Suche geöffnet: Die Auswahl (und damit eine laufende Zeit) bleibt unberührt
                        if id != aktuell { Spacer(minLength: 0); Verweis(aktuell == nil ? T("Schließen") : T("Zur Auswahl")) { z.notizZeigen(nil) }.fixedSize() }
                    }
                }
                Spacer(minLength: 0)
            }.frame(height: 24)
            if let id {
                let leer = z.notiz(id).isEmpty
                NotizFeld(id: id, text: z.notiz(id), menue: menue) { z.notizSchreiben(id, $0) }
                    .overlay(alignment: .topLeading) {
                        if leer { Text(T("Notiz schreiben … „/“ zeigt die Befehle")).font(.geist(13.5)).foregroundStyle(Color.mut.opacity(0.8)).lineLimit(1).padding(.leading, 14).padding(.top, 10).allowsHitTesting(false) }
                    }
                    .clipShape(rund(20)).eingelassen(rund(20), 4)
                    .overlay { GeometryReader { g in befehle(g.size) } }
            } else {
                Hinweis(T("Zuerst ein Projekt wählen; jedes Projekt und Unterprojekt hat eigene Notizen."))
                Spacer(minLength: 0)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func reiter(_ id: String, _ name: String, _ aktiv: String) -> some View {
        Button { z.notizZeigen(id) } label: {
            Text(name).font(.geist(12, id == aktiv ? .halbfett : .normal)).foregroundStyle(id == aktiv ? Color.ink : Color.mut).lineLimit(1)
                .padding(.horizontal, 11).frame(height: 24).background { if id == aktiv { Eingelassen(form: Capsule(), tiefe: 2.5) } }
        }.buttonStyle(.tasten).accessibilityAddTraits(id == aktiv ? .isSelected : []).accessibilityLabel(T("Notizen") + ": " + name)
    }

    @ViewBuilder private func befehle(_ platz: CGSize) -> some View {
        if !menue.treffer.isEmpty {
            let h = CGFloat(menue.treffer.count) * 27 + 12, unten = menue.stelle.maxY + 4
            let y = unten + h <= platz.height ? unten : menue.stelle.minY - 4 - h
            VStack(spacing: 0) {
                ForEach(Array(menue.treffer.enumerated()), id: \.element) { i, b in
                    Button { menue.waehle?(b) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: symbol(b)).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.acc).frame(width: 16)
                            Text(b.name).font(.geist(13, .halbfett)).foregroundStyle(Color.ink); Spacer(minLength: 8)
                            Text(erklaerung(b)).font(.geist(11)).foregroundStyle(Color.mut)
                        }.lineLimit(1).padding(.horizontal, 9).frame(height: 27).background { if i == menue.index { rund(9).fill(Color.well) } }
                    }.buttonStyle(.tasten)
                }
            }.padding(6).frame(width: 264).background(rund(15).fill(Color.bg).shadow(color: .black.opacity(0.28), radius: 12, y: 5))
                .offset(x: max(0, min(menue.stelle.minX - 10, platz.width - 268)), y: y)
        }
    }
    private func symbol(_ b: NotizBefehl) -> String {
        switch b { case .aufgabe: return "checkmark.square"; case .liste: return "list.bullet"; case .nummern: return "list.number"; case .ueberschrift: return "textformat.size"; case .text: return "text.alignleft"; case .datum: return "calendar" }
    }
    private func erklaerung(_ b: NotizBefehl) -> String {
        switch b { case .aufgabe: return T("Aufgaben zum Abhaken"); case .liste: return T("Liste mit Punkten"); case .nummern: return T("Nummerierte Liste"); case .ueberschrift: return T("Große Zeile"); case .text: return T("Gewöhnlicher Text"); case .datum: return T("Heutiges Datum") }
    }
}

/// Vorschläge beim Tippen von „/“
@MainActor @Observable final class NotizMenue {
    var treffer: [NotizBefehl] = []
    var index = 0
    var stelle = CGRect.zero
    @ObservationIgnored var waehle: ((NotizBefehl) -> Void)?
    func zu() { if !treffer.isEmpty { treffer = [] }; index = 0 }
}

struct NotizFeld: NSViewRepresentable {
    var id: String, text: String, menue: NotizMenue, geaendert: (String) -> Void

    func makeCoordinator() -> Steuerung { Steuerung(menue) }
    func makeNSView(context: Context) -> NSScrollView {
        let t = NotizText(usingTextLayoutManager: false) // Kästchen und Klickstellen brauchen den klassischen NSLayoutManager
        t.isRichText = false; t.importsGraphics = false; t.allowsUndo = true; t.drawsBackground = false; t.focusRingType = .none
        t.isAutomaticDashSubstitutionEnabled = false; t.isAutomaticQuoteSubstitutionEnabled = false; t.isAutomaticTextReplacementEnabled = false; t.isAutomaticSpellingCorrectionEnabled = false
        t.isVerticallyResizable = true; t.isHorizontallyResizable = false; t.autoresizingMask = [.width]
        t.minSize = .zero; t.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        t.textContainer?.widthTracksTextView = true; t.textContainer?.lineFragmentPadding = 0
        t.textContainerInset = NSSize(width: 14, height: 10)
        t.insertionPointColor = Notizstil.farbe("acc"); t.typingAttributes = Notizstil.grund
        t.setAccessibilityLabel(T("Notizen"))
        let s = NSScrollView(); s.drawsBackground = false; s.hasVerticalScroller = true; s.autohidesScrollers = true; s.scrollerStyle = .overlay; s.documentView = t
        context.coordinator.verbinden(t)
        return s
    }
    func updateNSView(_ s: NSScrollView, context: Context) { context.coordinator.zeige(id, text, geaendert) }
    func sizeThatFits(_ p: ProposedViewSize, nsView _: NSScrollView, context _: Context) -> CGSize? { p.replacingUnspecifiedDimensions() } // nimmt den Platz, bestimmt ihn nie

    @MainActor final class Steuerung: NSObject, NSTextViewDelegate, NSTextStorageDelegate {
        private let menue: NotizMenue
        private weak var feld: NotizText?
        private var id = "", geaendert: (String) -> Void = { _ in }
        init(_ m: NotizMenue) { menue = m }

        func verbinden(_ t: NotizText) {
            feld = t; t.delegate = self; t.textStorage?.delegate = self
            menue.waehle = { [weak self] in self?.ausfuehren($0) }
        }
        func zeige(_ neu: String, _ text: String, _ f: @escaping (String) -> Void) {
            geaendert = f
            guard let t = feld, neu != id || t.string != text else { return }
            let andere = neu != id; id = neu
            t.string = text; t.undoManager?.removeAllActions(); t.breakUndoCoalescing()
            t.typingAttributes = Notizstil.grund
            if andere { t.setSelectedRange(NSRange(location: 0, length: 0)); t.scroll(.zero) }
            // Nicht während der Aktualisierung der Ansicht ändern
            DispatchQueue.main.async { [menue] in menue.zu() }
        }

        nonisolated func textStorage(_ s: NSTextStorage, didProcessEditing art: NSTextStorageEditActions, range: NSRange, changeInLength _: Int) {
            if art.contains(.editedCharacters) { Notizstil.anwenden(s, (s.string as NSString).paragraphRange(for: range)) }
        }
        func textDidChange(_: Notification) { guard let t = feld else { return }; t.needsDisplay = true; geaendert(t.string); vorschlagen() }
        func textViewDidChangeSelection(_: Notification) {
            guard let t = feld else { return }
            t.typingAttributes = Notizstil.beimTippen(t.string, t.selectedRange().location)
            if !menue.treffer.isEmpty { vorschlagen() }
        }
        func textDidEndEditing(_: Notification) { menue.zu(); Zustand.einer.notizSichern() }

        private func vorschlagen() {
            guard let t = feld, !t.hasMarkedText(), t.selectedRange().length == 0, let a = Notiz.angefangen(t.string, t.selectedRange().location),
                  let l = t.layoutManager, let c = t.textContainer, let s = t.enclosingScrollView else { return menue.zu() }
            if menue.treffer != a.treffer { menue.treffer = a.treffer; menue.index = 0 }
            var r = l.boundingRect(forGlyphRange: l.glyphRange(forCharacterRange: a.bereich, actualCharacterRange: nil), in: c)
            r = r.offsetBy(dx: t.textContainerOrigin.x, dy: t.textContainerOrigin.y - s.contentView.bounds.minY)
            if menue.stelle != r { menue.stelle = r }
        }
        private func ausfuehren(_ b: NotizBefehl) {
            guard let t = feld else { return }
            menue.zu(); t.anwenden(Notiz.ausfuehren(b, t.string, t.selectedRange().location)); menue.zu()
        }

        func textView(_ t: NSTextView, shouldChangeTextIn r: NSRange, replacementString s: String?) -> Bool {
            // Leertaste nach einem ausgeschriebenen Befehl führt ihn aus
            if s == " ", r.length == 0, !t.hasMarkedText(), !menue.treffer.isEmpty, let b = Notiz.ausgeschrieben(t.string, r.location) { ausfuehren(b); return false }
            return true
        }
        func textView(_: NSTextView, doCommandBy tat: Selector) -> Bool {
            guard let t = feld else { return false }
            if !menue.treffer.isEmpty {
                switch tat {
                case #selector(NSResponder.moveDown(_:)): menue.index = (menue.index + 1) % menue.treffer.count; return true
                case #selector(NSResponder.moveUp(_:)): menue.index = (menue.index + menue.treffer.count - 1) % menue.treffer.count; return true
                case #selector(NSResponder.insertNewline(_:)), #selector(NSResponder.insertTab(_:)): ausfuehren(menue.treffer[menue.index]); return true
                case #selector(NSResponder.cancelOperation(_:)): menue.zu(); return true
                default: break
                }
            }
            switch tat {
            case #selector(NSResponder.insertNewline(_:)): return t.anwenden(Notiz.umbruch(t.string, t.selectedRange()))
            case #selector(NSResponder.deleteBackward(_:)): return t.anwenden(Notiz.ruecktaste(t.string, t.selectedRange()))
            case #selector(NSResponder.cancelOperation(_:)): return true // Esc soll keine Wortvorschläge öffnen
            default: return false
            }
        }
    }
}

final class NotizText: NSTextView {
    /// Über den gewöhnlichen Änderungsweg, damit Rückgängig (⌘Z) funktioniert
    @discardableResult func anwenden(_ a: NotizAenderung?) -> Bool {
        guard let a, shouldChangeText(in: a.bereich, replacementString: a.text) else { return false }
        breakUndoCoalescing()
        textStorage?.replaceCharacters(in: a.bereich, with: a.text); didChangeText()
        setSelectedRange(NSRange(location: min(a.cursor, string.utf16.count), length: 0)); scrollRangeToVisible(selectedRange())
        return true
    }

    /// Kästchen im sichtbaren Bereich: Position der Zeile, Rechteck, erledigt
    private func kaestchen(in r: NSRect) -> [(pos: Int, rect: NSRect, fertig: Bool)] {
        guard let l = layoutManager, let c = textContainer, !string.isEmpty else { return [] }
        let o = textContainerOrigin, t = string as NSString
        let sicht = l.characterRange(forGlyphRange: l.glyphRange(forBoundingRect: r.offsetBy(dx: -o.x, dy: -o.y), in: c), actualGlyphRange: nil)
        var liste: [(pos: Int, rect: NSRect, fertig: Bool)] = [], p = t.lineRange(for: NSRange(location: sicht.location, length: 0)).location
        while p < t.length, p <= NSMaxRange(sicht) {
            let z = Notiz.zeile(t, p), kopf = z.length >= 2 ? t.substring(with: NSRange(location: p, length: 2)) : ""
            if kopf == Notiz.OFFEN || kopf == Notiz.FERTIG {
                let zeile = l.lineFragmentUsedRect(forGlyphAt: l.glyphIndexForCharacter(at: p), effectiveRange: nil), g = Notizstil.KASTEN
                liste.append((p, NSRect(x: o.x, y: o.y + zeile.minY + (Notizstil.ZEILE - g) / 2, width: g, height: g), kopf == Notiz.FERTIG))
            }
            let naechste = NSMaxRange(t.lineRange(for: NSRange(location: p, length: 0)))
            if naechste <= p { break }
            p = naechste
        }
        return liste
    }
    override func draw(_ r: NSRect) {
        super.draw(r)
        for k in kaestchen(in: r) {
            let form = NSBezierPath(roundedRect: k.rect.insetBy(dx: 0.75, dy: 0.75), xRadius: 4.5, yRadius: 4.5)
            if k.fertig {
                Notizstil.farbe("acc").setFill(); form.fill()
                let h = NSBezierPath(), g = k.rect.width // Haken; y wächst nach unten
                h.move(to: NSPoint(x: k.rect.minX + g * 0.27, y: k.rect.minY + g * 0.53)); h.line(to: NSPoint(x: k.rect.minX + g * 0.44, y: k.rect.minY + g * 0.69)); h.line(to: NSPoint(x: k.rect.minX + g * 0.74, y: k.rect.minY + g * 0.33))
                h.lineWidth = 1.8; h.lineCapStyle = .round; h.lineJoinStyle = .round; NSColor.white.setStroke(); h.stroke()
            } else { Notizstil.farbe("bg").setFill(); form.fill(); Notizstil.farbe("mut").setStroke(); form.lineWidth = 1.4; form.stroke() }
        }
    }
    override func mouseDown(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil)
        if let k = kaestchen(in: visibleRect).first(where: { $0.rect.insetBy(dx: -4, dy: -4).contains(p) }) {
            let auswahl = selectedRange()
            if anwenden(Notiz.abhaken(string, k.pos)) { setSelectedRange(auswahl) }
        } else { super.mouseDown(with: e) }
    }
}

/// Schrift und Farben je Zeile nach ihrer Marke
enum Notizstil {
    static let ZEILE: CGFloat = 21, KASTEN: CGFloat = 15
    static func farbe(_ n: String) -> NSColor { NSColor(named: n, bundle: buendel) ?? .labelColor }
    private static func schrift(_ g: CGFloat, _ s: Font.Staerke = .normal) -> NSFont { _ = Schrift.geladen; return NSFont(name: "Geist-\(s.rawValue)", size: g) ?? .systemFont(ofSize: g) }
    private static func absatz(_ einzug: CGFloat = 0, hoehe: CGFloat = ZEILE) -> NSParagraphStyle {
        let p = NSMutableParagraphStyle(); p.minimumLineHeight = hoehe; p.maximumLineHeight = hoehe; p.headIndent = einzug; return p
    }
    static var grund: [NSAttributedString.Key: Any] { [.font: schrift(13.5), .foregroundColor: farbe("ink"), .paragraphStyle: absatz()] }
    private static var titel: [NSAttributedString.Key: Any] { [.font: schrift(17, .halbfett), .foregroundColor: farbe("ink"), .paragraphStyle: absatz(hoehe: 28)] }
    static func beimTippen(_ s: String, _ pos: Int) -> [NSAttributedString.Key: Any] {
        let t = s as NSString; return Notiz.marke(t.substring(with: Notiz.zeile(t, pos))) == "# " ? titel : grund
    }
    static func anwenden(_ s: NSTextStorage, _ bereich: NSRange) {
        (s.string as NSString).enumerateSubstrings(in: bereich, options: [.byParagraphs]) { zeile, r, mit, _ in
            guard let zeile else { return }
            let m = Notiz.marke(zeile), n = m.utf16.count, kopf = NSRange(location: r.location, length: n), rest = NSRange(location: r.location + n, length: r.length - n)
            s.setAttributes(m == "# " ? titel : grund, range: mit)
            guard n > 0 else { return }
            if m == "# " { s.addAttributes([.font: schrift(0.1), .foregroundColor: NSColor.clear], range: kopf); return } // Marke ausgeblendet
            // Die Marke auf feste Breite bringen, damit umbrochene Zeilen bündig stehen
            let breit = ceil((m as NSString).size(withAttributes: [.font: schrift(13.5)]).width), soll: CGFloat = m == "• " ? 16 : m.hasPrefix("☐") || m.hasPrefix("☑") ? 24 : max(22, breit + 4)
            s.addAttribute(.paragraphStyle, value: absatz(soll), range: mit)
            s.addAttribute(.kern, value: soll - breit, range: NSRange(location: r.location + n - 1, length: 1))
            if m == Notiz.OFFEN || m == Notiz.FERTIG { s.addAttribute(.foregroundColor, value: NSColor.clear, range: kopf) } // gezeichnet in NotizText.draw
            else { s.addAttributes([.foregroundColor: farbe("acc")], range: kopf) }
            if m == Notiz.FERTIG { s.addAttributes([.foregroundColor: farbe("mut"), .strikethroughStyle: NSUnderlineStyle.single.rawValue, .strikethroughColor: farbe("mut")], range: rest) }
        }
    }
}
