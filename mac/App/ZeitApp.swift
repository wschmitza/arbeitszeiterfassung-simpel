// Mac-App: Hauptfenster, Pomodoro in der Menüleiste; das Widget ist eine eigene Erweiterung.
import SwiftUI
import CoreSpotlight
import WidgetKit

@main
struct ZeitApp: App {
    @NSApplicationDelegateAdaptor private var delegat: Delegat
    @State private var z = Zustand.einer

    var body: some Scene {
        Window(T("Zeitgeld"), id: "haupt") {
            Hauptfenster().environment(z).id(z.sprache) // bei Sprachwechsel neu aufbauen
                .onContinueUserActivity(CSSearchableItemActionType) { NotizSuche.geoeffnet($0) }
                .frame(minWidth: 1040, idealWidth: 1240, minHeight: 690, idealHeight: 780)
        }
        .windowStyle(.hiddenTitleBar).defaultSize(width: 1240, height: 780).defaultPosition(.center)
        .commands {
            Fensterbefehl()
            CommandGroup(replacing: .newItem) {
                Button(T("Neues Projekt …")) { z.blatt = .projekt(neu: true) }.keyboardShortcut("n")
                Button(T("Zeit nachtragen")) { z.nachtragen() }.keyboardShortcut("n", modifiers: [.command, .shift])
                Divider()
                Button(T("Sicherung speichern …")) { z.sicherungSpeichern() }.keyboardShortcut("s")
                Button(T("Sicherung laden …")) { z.sicherungLaden() }.keyboardShortcut("o")
                Divider()
                Button(T("Mit iPhone abgleichen") + " …") { z.blatt = .iphone }
            }
            CommandMenu(T("Zeit")) {
                Button(z.d.lage == .laeuft ? T("Stopp") : z.d.lage == .pause ? T("Weiter") : T("Start")) { z.tu { $0.umschalten() } }.keyboardShortcut(.return)
                Button(z.d.lage == .pause ? T("Beenden") : T("Pause")) { z.tu { $0.pauseKnopf() } }.keyboardShortcut("p", modifiers: [.command, .shift]).disabled(z.d.lage == .bereit)
            }
        }
    }
}

/// Hauptfenster öffnen, auch wenn es geschlossen wurde. Den Zugang dazu gibt SwiftUI nur in Szenen und Befehlen heraus.
@MainActor enum Fenster {
    fileprivate static var auf: OpenWindowAction?
    static func oeffnen() { auf?(id: "haupt"); NSApp.activate(ignoringOtherApps: true) }
}
private struct Fensterbefehl: Commands {
    @Environment(\.openWindow) private var auf
    var body: some Commands {
        let _ = (Fenster.auf = auf)
        EmptyCommands()
    }
}

@MainActor final class Delegat: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        Erscheinung.anwenden()
        PomodoroFenster.eines.einrichten()
        NotizSuche.abgleichen(Zustand.einer.d)
        // Esc schließt Blatt oder Bearbeitung. onExitCommand greift nur mit Cursor in einem Feld; Popover und Menüleiste behalten ihr eigenes Esc
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            let z = Zustand.einer
            guard e.keyCode == 53, let w = e.window, w.canBecomeMain, !(w is NSPanel), z.blatt != nil || z.bearbeite != .auswahl else { return e }
            w.makeFirstResponder(nil)
            if z.blatt != nil { z.blatt = nil } else { z.bearbeite = .auswahl }
            return nil
        }
    }
    func application(_: NSApplication, continue a: NSUserActivity, restorationHandler _: @escaping ([any NSUserActivityRestoring]) -> Void) -> Bool { NotizSuche.geoeffnet(a); return a.activityType == CSSearchableItemActionType }
    func applicationDidResignActive(_: Notification) { Zustand.einer.notizSichern() }
    func applicationDidBecomeActive(_: Notification) { Zustand.einer.abgleichen() }
    func applicationWillTerminate(_: Notification) { Zustand.einer.notizSichern() }
    // Fenster zu heißt nicht beendet: Pomodoro und Zeit laufen in der Menüleiste weiter
    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { false }
}

/// Hell/Dunkel: folgt dem System, bis der Knopf es festlegt
enum Erscheinung {
    private static let SCHLUESSEL = "zeit.theme"
    static func anwenden() {
        let w = UserDefaults.standard.string(forKey: SCHLUESSEL)
        NSApp.appearance = w.flatMap { NSAppearance(named: $0 == "dark" ? .darkAqua : .aqua) }
        if Thema.setzen(w) { WidgetCenter.shared.reloadAllTimelines() } // das Widget liest die Wahl aus dem Datenordner
    }
    static func umschalten(dunkel: Bool) { UserDefaults.standard.set(dunkel ? "light" : "dark", forKey: SCHLUESSEL); anwenden() }
}
