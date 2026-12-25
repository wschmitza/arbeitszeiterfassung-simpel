# Zeitgeld für den Mac

Native App (SwiftUI, ab macOS 14) in drei Teilen, im selben Design wie die iPhone-App:

| Teil | Was |
|---|---|
| **App** | Ein Fenster in drei Spalten, ausgelegt auf das MacBook Air 13": links Uhr, Projekt und Unterprojekt; Mitte Kontingente, „Heute“ und Notizen; rechts Auswertung (PDF/MD/CSV) und Sollarbeitszeit mit Überstundenkonto. |
| **Widget** | Uhr, Projekt, Unterprojekt und Pause, direkt auf dem Schreibtisch bedienbar. Größen mittel und groß. |
| **Pomodoro** | Kleines Zifferblatt in der Menüleiste mit Restzeit; Klick öffnet den Timer, er bleibt über allen Fenstern stehen bis zum nächsten Klick auf das Symbol und lässt sich verschieben. Fokus, kurze und lange Pause, Runden, Überspringen, Ton und Mitteilung, einstellbare Längen. |

## Installieren

1. `Zeitgeld-Mac.zip` entpacken und **Zeitgeld** in den Ordner **Programme** ziehen.
   Wer noch die frühere **Zeiterfassung** im Ordner hat: vorher beenden und löschen. Die Daten bleiben erhalten, der Datenordner ist derselbe.
2. App öffnen. macOS meldet beim ersten Mal, dass es den Entwickler nicht prüfen kann (die App ist nicht über ein
   Apple-Entwicklerkonto signiert). **Fertig** wählen, dann **Systemeinstellungen → Datenschutz & Sicherheit**, dort
   ganz unten **Dennoch öffnen**.
3. Widget: Rechtsklick auf den Schreibtisch → **Widgets bearbeiten** → „Zeitgeld“ auf den Schreibtisch ziehen.
4. Mit dem iPhone verbinden: unten **Mit iPhone abgleichen** → **iPhone koppeln**, dann am iPhone in der App ganz unten
   **Mit dem Mac abgleichen** → **Code scannen**. Die Daten beider Geräte werden zusammengeführt.

## Bedienung

| Was | Wie |
|---|---|
| Start/Stopp | Zifferblatt anklicken oder ⌘↩ |
| Pause | Runder Knopf neben dem Zifferblatt oder ⇧⌘P; in der Pause beendet er den Eintrag |
| Projekt wählen | Balken anklicken (Liste) oder Pfeil (nächstes) |
| Notizen | Untere Hälfte der Mitte, getrennt je Projekt und Unterprojekt (Reiter). `/` zeigt die Befehle: `/to-do`, `/liste`, `/nummern`, `/überschrift`, `/text`, `/datum`. Enter setzt eine Liste fort, Enter in einem leeren Punkt beendet sie. Kästchen anklicken hakt ab. Gespeichert wird von selbst. |
| Notizen suchen | Systemsuche (⌘Leertaste); Treffer unter „Dokumente“; Doppelklick zeigt die Notiz, ohne die laufende Zeit umzustellen. Der Index bleibt auf dem Mac. |
| Kontingent pro Tag, Woche, Monat | Im Projekt unter „Bearbeiten“, je Unterprojekt über das Uhr-Symbol unter „Unterprojekte“ |
| Neues Projekt / Zeit nachtragen | ⌘N / ⇧⌘N |
| Sicherung speichern / laden | ⌘S / ⌘O |
| Fenster schließen | Zeit und Pomodoro laufen weiter; ganz beenden mit ⌘Q |

Für Auswahl, kurze Einträge, Kontingent und Überstunden gelten dieselben Regeln wie auf dem iPhone. Orte gibt es am Mac nicht;
sie bleiben in den Daten erhalten.

## Daten

`~/Library/Application Support/Zeiterfassung/daten.json`, dasselbe JSON-Format wie die Sicherung der iPhone-App. App und Widget
ändern die Datei nur unter einer Sperre. Daneben liegen `sprache` und `thema` (Hell/Dunkel), damit das Widget der App folgt. Eine unlesbare Datei wird beiseitegelegt, nie überschrieben.

**Abgleich mit dem iPhone:** Kurz nach jeder Änderung und sonst alle 30 Sekunden, solange die App läuft (auch mit geschlossenem Fenster).
Änderungen im Widget gehen mit, sobald die App läuft. Regeln und Schutz: [abgleich/README.md](../abgleich/README.md). Der Schlüssel liegt in
`abgleich.json` neben den Daten.

## Entwickeln

- `Kern/` Daten, Abläufe, Auswertung (ohne Oberfläche) · `Design/` Stil und Zifferblatt · `App/` · `Pomodoro/` · `Widget/` · `Tests/`
- Projektdatei erzeugen: `brew install xcodegen`, dann `cd mac && xcodegen` und `Zeiterfassung.xcodeproj` öffnen.
- Der Workflow `.github/workflows/mac.yml` baut und prüft jeden Stand auf GitHub; App und Bildschirmfotos liegen am Lauf unter **Artifacts**.
- `node mac/werkzeuge/sprache.mjs` nach neuen Texten, `TZ=Europe/Berlin node mac/werkzeuge/vergleich.mjs` nach Änderungen an
  `js/daten.js` oder `js/export.js`: Die Tests vergleichen die Rechnung am Mac mit der des iPhones.
- Schrift: Geist (SIL Open Font License, `Ressourcen/Schriften/LICENSE-Geist.txt`).
