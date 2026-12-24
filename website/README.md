# Werbeseite für Zeitgeld

Vorführseite: Preise, Store-Einträge und die Fassungen für Android und Windows sind Beispiele. Kein Build, keine fremden Server.
Adresse nach dem Übernehmen in `main`: https://wschmitza.github.io/arbeitszeiterfassung-simpel/website/

| Datei | Inhalt |
|---|---|
| `index.html`, `stil.css` | Seite und Aussehen; Farben wie in der App, hell/dunkel folgt dem Gerät |
| `js/szene.js` | Zifferblatt als 3D-Objekt (three.js) |
| `js/seite.js` | Scrollen, Uhr, Rechner, Mac-Ansichten, Kaufauswahl |
| `bilder/` | Aufnahmen der App mit Musterdaten |
| `vendor/three.js` | Auszug aus three.js 0.188 (MIT), mit esbuild gebündelt |

Ansehen: `python3 -m http.server -d website` und http://localhost:8000 öffnen (3D braucht einen Server, nicht `file://`).

Vor einem echten Verkauf: `noindex` in `index.html` entfernen, Impressum, Datenschutzerklärung und Verbraucherhinweise ergänzen,
den Knopf „kaufen“ mit den Store-Einträgen verbinden (`js/seite.js`, Abschnitt Kaufen), Vorführhinweis im Fuß streichen.
