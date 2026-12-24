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
        let s = Rollfeld(); s.drawsBackground = false; s.hasVerticalScroller = true; s.autohidesScrollers = true; s.scrollerStyle = .overlay; s.documentView = t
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
        func textDidChange(_: Notification) { guard let t = feld else { return }; t.neuSetzen(t.selectedRange()); geaendert(t.string); vorschlagen() }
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
        textStorage?.replaceCharacters(in: a.bereich, with: a.text); neuSetzen(NSRange(location: a.bereich.location, length: a.text.utf16.count)); didChangeText()
        setSelectedRange(NSRange(location: min(a.cursor, string.utf16.count), length: 0)); scrollRangeToVisible(selectedRange())
        return true
    }

    /// Die Gestaltung kommt erst nach der Änderung; der übrige Absatz (z. B. der Strich im umbrochenen Punkt) muss deshalb neu gesetzt werden
    func neuSetzen(_ bereich: NSRange) {
        let t = string as NSString, ort = min(bereich.location, t.length)
        layoutManager?.invalidateLayout(forCharacterRange: t.paragraphRange(for: NSRange(location: ort, length: min(bereich.length, t.length - ort))), actualCharacterRange: nil)
        needsDisplay = true
    }

    /// Marken im sichtbaren Bereich: Position der Zeile, Marke, Rechteck der ersten Textzeile
    private func marken(in r: NSRect) -> [(pos: Int, marke: String, rect: NSRect)] {
        guard let l = layoutManager, let c = textContainer, !string.isEmpty else { return [] }
        let o = textContainerOrigin, t = string as NSString
        let sicht = l.characterRange(forGlyphRange: l.glyphRange(forBoundingRect: r.offsetBy(dx: -o.x, dy: -o.y), in: c), actualGlyphRange: nil)
        var liste: [(pos: Int, marke: String, rect: NSRect)] = [], p = t.lineRange(for: NSRange(location: sicht.location, length: 0)).location
        while p < t.length, p <= NSMaxRange(sicht) {
            let z = Notiz.zeile(t, p), m = Notiz.marke(t.substring(with: z)), n = m.utf16.count
            if n > 0, m != "# " {
                // Nach dem ersten Zeichen hinter der Marke richten; die Marke selbst ist winzig und unsichtbar gesetzt
                let g = l.glyphIndexForCharacter(at: min(p + n, NSMaxRange(z) - 1)), zeile = l.lineFragmentRect(forGlyphAt: g, effectiveRange: nil)
                liste.append((p, m, NSRect(x: o.x, y: o.y + zeile.minY, width: Notizstil.einzug(m), height: Notizstil.ZEILE)))
            }
            let naechste = NSMaxRange(t.lineRange(for: NSRange(location: p, length: 0)))
            if naechste <= p { break }
            p = naechste
        }
        return liste
    }
    override func draw(_ r: NSRect) {
        super.draw(r)
        for k in marken(in: r) {
            guard k.marke == Notiz.OFFEN || k.marke == Notiz.FERTIG else {
                var a = Notizstil.grund; a[.foregroundColor] = Notizstil.farbe("acc")
                (k.marke.dropLast() as Substring).description.draw(in: k.rect.offsetBy(dx: k.marke == "• " ? 4 : 0, dy: 0), withAttributes: a)
                continue
            }
            let g = Notizstil.KASTEN, q = NSRect(x: k.rect.minX, y: k.rect.minY + (Notizstil.ZEILE - g) / 2 + 1, width: g, height: g)
            let form = NSBezierPath(roundedRect: q.insetBy(dx: 0.75, dy: 0.75), xRadius: 4.5, yRadius: 4.5)
            if k.marke == Notiz.FERTIG {
                Notizstil.farbe("acc").setFill(); form.fill()
                let h = NSBezierPath() // Haken; y wächst nach unten
                h.move(to: NSPoint(x: q.minX + g * 0.27, y: q.minY + g * 0.53)); h.line(to: NSPoint(x: q.minX + g * 0.44, y: q.minY + g * 0.69)); h.line(to: NSPoint(x: q.minX + g * 0.74, y: q.minY + g * 0.33))
                h.lineWidth = 1.8; h.lineCapStyle = .round; h.lineJoinStyle = .round; NSColor.white.setStroke(); h.stroke()
            } else { Notizstil.farbe("bg").setFill(); form.fill(); Notizstil.farbe("mut").setStroke(); form.lineWidth = 1.4; form.stroke() }
        }
    }
    override func mouseDown(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil)
        if let k = marken(in: visibleRect).first(where: { ($0.marke == Notiz.OFFEN || $0.marke == Notiz.FERTIG) && $0.rect.contains(p) }) {
            let auswahl = selectedRange()
            if anwenden(Notiz.abhaken(string, k.pos)) { setSelectedRange(auswahl) }
        } else { super.mouseDown(with: e) }
    }
}
/// Schmaler Rollbalken über dem Text, auch wenn eine Maus angeschlossen ist
private final class Rollfeld: NSScrollView {
    override var scrollerStyle: NSScroller.Style { get { .overlay } set { super.scrollerStyle = .overlay } }
}

/// Schrift und Farben je Zeile nach ihrer Marke
enum Notizstil {
    static let ZEILE: CGFloat = 21, KASTEN: CGFloat = 15
    static func farbe(_ n: String) -> NSColor { NSColor(named: n, bundle: buendel) ?? .labelColor }
    private static func schrift(_ g: CGFloat, _ s: Font.Staerke = .normal) -> NSFont { _ = Schrift.geladen; return NSFont(name: "Geist-\(s.rawValue)", size: g) ?? .systemFont(ofSize: g) }
    private static func absatz(_ einzug: CGFloat = 0, hoehe: CGFloat = ZEILE) -> NSParagraphStyle {
        let p = NSMutableParagraphStyle(); p.minimumLineHeight = hoehe; p.maximumLineHeight = hoehe; p.headIndent = einzug; p.firstLineHeadIndent = einzug; return p
    }
    static var grund: [NSAttributedString.Key: Any] { [.font: schrift(13.5), .foregroundColor: farbe("ink"), .paragraphStyle: absatz()] }
    private static var titel: [NSAttributedString.Key: Any] { [.font: schrift(17, .halbfett), .foregroundColor: farbe("ink"), .paragraphStyle: absatz(hoehe: 28)] }
    /// Platz links für die Marke
    static func einzug(_ m: String) -> CGFloat {
        if m == "• " { return 18 }
        return m == Notiz.OFFEN || m == Notiz.FERTIG ? 24 : max(22, ceil((m as NSString).size(withAttributes: [.font: schrift(13.5)]).width) + 4)
    }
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
            // Die Marke zeichnet NotizText.draw in den Einzug; im Text ist sie winzig und unsichtbar
            s.addAttribute(.paragraphStyle, value: absatz(einzug(m)), range: mit)
            s.addAttributes([.font: schrift(0.1), .foregroundColor: NSColor.clear], range: kopf)
            if m == Notiz.FERTIG { s.addAttributes([.foregroundColor: farbe("mut"), .strikethroughStyle: NSUnderlineStyle.single.rawValue, .strikethroughColor: farbe("mut")], range: rest) }
        }
    }
}
