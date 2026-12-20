# Arbeitszeiterfassung – simpel

Schlichte private Zeiterfassung fürs iPhone: ein großer Start/Stopp-Knopf, darunter Kunde → Projekt → Unterprojekt.
Gemerkte Orte (z. B. das Büro) starten den Timer bei Ankunft und stoppen ihn beim Verlassen. Keine Abrechnung.

## Stand

- `mockup/index.html` – klickbares Mockup im Stil „Liquid Neumorphism“
  (Designvorlage: Repo `wschmitza/focus-widgets`). Einfach im Browser öffnen, kein Build.
  Daten bleiben nur im Browser (localStorage).

## Festgelegtes Verhalten (Mockup)

| Thema | Verhalten |
|---|---|
| Auswahl | Pfeil (oder Tippen auf den Balken) blättert zum nächsten Kunden/Projekt/Unterprojekt, Wischen vor/zurück. Anlegen über eigenen Knopf mit Menü. |
| Auto-Start | Bei Ankunft an einem gemerkten Ort startet die Zeit **ohne Zuordnung**; zuordnen gleich oder später. |
| Auto-Stopp | Beim Verlassen (zwei Messungen außerhalb von 1,5 × Umkreis, gegen GPS-Sprünge). |
| Wechsel während der Aufnahme | Innerhalb von 2 Min. nach Start/letzter Auswahl gilt die neue Auswahl für den laufenden Eintrag, danach beginnt ein neuer Eintrag. |
| Kurze Einträge | Unter 1 Minute wird verworfen (versehentlich angetippt). |
| Nachträglich zuordnen | Eintrag in „Heute“ antippen; offene Einträge früherer Tage stehen dort ebenfalls. |
| Auswertung | Woche/Monat als PDF (über Drucken → „Als PDF sichern“), Markdown oder CSV (Excel-tauglich, Semikolon, UTF-8). |
| Geräte | iPhone 12/13 mini (375 pt) bis Pro Max; geprüft bis 320 px Breite. |
| Hell/Dunkel | Folgt dem iPhone; runder Knopf am Seitenende legt es fest. |

## Offen

- GPS im Hintergrund: Eine Web-App bemerkt Ankunft/Verlassen nur, solange sie geöffnet ist.
  Vorschlag: iOS-Kurzbefehle-Automation „Ankommen/Verlassen“ ruft die App mit `?start` / `?stopp` auf.
