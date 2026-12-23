// Mac-App: Hauptfenster, Pomodoro in der Menüleiste; das Widget ist eine eigene Erweiterung.
import SwiftUI

@main
struct ZeitApp: App {
    @NSApplicationDelegateAdaptor private var delegat: Delegat
    @State private var z = Zustand.einer
    @State private var pomo = PomodoroZustand.einer

    var body: some Scene {
        Window(T("Zeiterfassung"), id: "haupt") {
            Hauptfenster().environment(z).id(z.sprache) // bei Sprachwechsel neu aufbauen
                .frame(minWidth: 1040, idealWidth: 1240, minHeight: 690, idealHeight: 780)
        }
        .windowStyle(.hiddenTitleBar).defaultSize(width: 1240, height: 780).defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(T("Neues Projekt …")) { z.blatt = .projekt(neu: true) }.keyboardShortcut("n")
                Button(T("Zeit nachtragen")) { z.nachtragen() }.keyboardShortcut("n", modifiers: [.command, .shift])
                Divider()
                Button(T("Sicherung speichern …")) { z.sicherungSpeichern() }.keyboardShortcut("s")
                Button(T("Sicherung laden …")) { z.sicherungLaden() }.keyboardShortcut("o")
            }
            CommandMenu(T("Zeit")) {
                Button(z.d.lage == .laeuft ? T("Stopp") : z.d.lage == .pause ? T("Weiter") : T("Start")) { z.tu { $0.umschalten() } }.keyboardShortcut(.return)
                Button(z.d.lage == .pause ? T("Beenden") : T("Pause")) { z.tu { $0.pauseKnopf() } }.keyboardShortcut("p", modifiers: [.command, .shift]).disabled(z.d.lage == .bereit)
            }
        }

        MenuBarExtra {
            PomodoroAnsicht().environment(pomo).id(z.sprache)
        } label: {
            PomodoroLeiste().environment(pomo)
        }
        .menuBarExtraStyle(.window)
    }
}

final class Delegat: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        Erscheinung.anwenden()
        // Esc schließt Blatt oder Bearbeitung. onExitCommand greift nur mit Cursor in einem Feld; Popover und Menüleiste behalten ihr eigenes Esc
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            let z = Zustand.einer
            guard e.keyCode == 53, let w = e.window, w.canBecomeMain, !(w is NSPanel), z.blatt != nil || z.bearbeite != .auswahl else { return e }
            w.makeFirstResponder(nil)
            if z.blatt != nil { z.blatt = nil } else { z.bearbeite = .auswahl }
            return nil
        }
    }
    // Fenster zu heißt nicht beendet: Pomodoro und Zeit laufen in der Menüleiste weiter
    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { false }
}

/// Hell/Dunkel: folgt dem System, bis der Knopf es festlegt
enum Erscheinung {
    private static let SCHLUESSEL = "zeit.theme"
    static func anwenden() {
        let w = UserDefaults.standard.string(forKey: SCHLUESSEL)
        NSApp.appearance = w.flatMap { NSAppearance(named: $0 == "dark" ? .darkAqua : .aqua) }
    }
    static func umschalten(dunkel: Bool) { UserDefaults.standard.set(dunkel ? "light" : "dark", forKey: SCHLUESSEL); anwenden() }
}
