# Projektkontext für Claude

- Die App heißt „Zeitgeld“ (früher „Zeiterfassung“). Repo, Bundle-IDs, Xcode-Projekt, Mac-Datenordner und localStorage-Schlüssel behalten den alten Namen, sonst gingen Daten verloren.
- Zweck: ganz einfache private Arbeitszeiterfassung (Start/Stopp, Projekt → Unterprojekt, Kunde/Leistungszeitraum/Kontingent am Projekt, Auto-Start/-Stopp an Orten,
  Export PDF/MD/CSV). Ausdrücklich **ohne** Abrechnung und ohne Zusatzfunktionen – ein früherer Versuch
  (`wschmitza/arbeitszeiterfassung`) war genau daran zu umfangreich.
- Zielgerät: iPhone 12/13 mini (375 pt) und größer; Safari.
- Design: „Liquid Neumorphism“ aus `wschmitza/focus-widgets`. Kein Code aus dem Original „Lull“ übernehmen; nur Stil.
- Technik: kein Build, ES-Module in `js/`, Daten in localStorage (`zeiterfassung.v1`). Bei neuen Dateien `sw.js` (Liste DATEIEN)
  ergänzen und bei Änderungen die Cache-Version `CACHE` und dieselbe Nummer in `index.html` (`#version`) hochzählen.
- Oberfläche Deutsch/Englisch: Texte im Code auf Deutsch in `T('…')`, englische Fassung in `js/sprache.js` (EN) ergänzen; feste Texte aus
  `index.html` werden dort ebenfalls nachgeschlagen. Bezeichner im Code: Deutsch. Veröffentlichung über GitHub Pages aus `main`.
- Werbeseite in `website/` (Vorführung mit Beispielpreisen, siehe `website/README.md`); eigenständig, kein Teil der App.
- Mac-App in `mac/` (SwiftUI, siehe `mac/README.md`): App, Widget, Pomodoro in der Menüleiste. Datenformat ist das der iPhone-App;
  Änderungen am Datenmodell oder an Rechenregeln in `js/daten.js`/`js/export.js` immer auch in `mac/Kern/` nachziehen. Neue Texte in
  `mac/werkzeuge/sprache.mjs`. Bau und Prüfung nur über GitHub Actions (macOS).
- Abgleich Mac ↔ iPhone (`abgleich/README.md`): verschlüsseltes Postfach auf Cloudflare. Regeln in `js/zusammen.js` und
  `mac/Kern/Zusammen.swift` immer gleich halten, danach `node mac/werkzeuge/abgleich.mjs`. Neue Felder im Datenmodell zuerst in der
  Mac-App ergänzen: Eine Mac-App, die ein Feld nicht kennt, löscht es beim Abgleich.
