# Abgleich zwischen Mac und iPhone

`worker.js` ist der Dienst dazwischen (Cloudflare Worker `zeitgeld-abgleich` mit Durable Object, Speicherung in der EU):
ein Postfach je Kopplung mit genau einem verschlüsselten Block und seiner Version. Gerechnet wird nur auf den Geräten.

| Teil | iPhone | Mac |
|---|---|---|
| Übertragung, Verschlüsselung | `js/abgleich.js` | `mac/Kern/Abgleich.swift` |
| Zusammenführen | `js/zusammen.js` | `mac/Kern/Zusammen.swift` |
| Oberfläche | `js/app.js`, Abschnitt „Abgleich mit dem Mac“ | `Zustand.swift`, `Blaetter.swift` |

## Schutz

- Der Mac erzeugt ein Geheimnis (32 Byte Zufall) und zeigt es als QR-Code. Daraus leiten beide Geräte per HKDF Postfachnummer,
  Zugang und Schlüssel ab. Verschlüsselt wird mit AES-256-GCM.
- Der Dienst sieht: Postfachnummer, einen Zugang (gespeichert nur als Prüfsumme), Größe und Zeitpunkt der Übertragungen sowie
  technisch die IP-Adresse. Er sieht weder Inhalt noch Schlüssel; Protokolle sind abgeschaltet.
- Das Geheimnis liegt am Mac in `abgleich.json` (nur für den Benutzer lesbar), am iPhone im Speicher der Web-App.
- Grenzen: 1,9 MB je Block (gepackt etwa 60.000 Einträge), 10 Postfächer insgesamt, 60 Abfragen je Minute und Adresse.
  Nach 180 Tagen ohne Nutzung wird ein Postfach gelöscht und bei der nächsten Nutzung neu angelegt.

## Regeln beim Zusammenführen

- Verglichen wird mit dem letzten gemeinsamen Stand, Feld für Feld. Was nur ein Gerät geändert hat, gilt.
- Haben beide dasselbe Feld geändert, gilt das Gerät, das gerade abgleicht; bei Notizen immer der Mac.
- Eine Änderung schlägt eine Löschung. Ist ein Gerät plötzlich leer, wird es wieder gefüllt, nicht das andere geleert.
- Läuft auf beiden Geräten eine Zeit, endet die ältere dort, wo die neuere beginnt.
- Erstes Koppeln: Beide Bestände kommen zusammen; Kunden, Projekte und Unterprojekte mit gleichem Namen werden eins.
- Der gewählte Auswertungszeitraum und das Datum der letzten Sicherung bleiben je Gerät.

## Prüfen und veröffentlichen

- `node mac/werkzeuge/abgleich.mjs` erzeugt nach Änderungen an den Regeln neue Prüfwerte für die Swift-Tests.
- Der Workflow `mac.yml` lässt die Mac-App über den echten Dienst mit dem Code der iPhone-App abgleichen (eigenes Postfach, wird gelöscht).
- Dienst veröffentlichen: im Ordner `abgleich/` `npx wrangler deploy`. Andere Adresse: `ADRESSE` in `js/abgleich.js` und `mac/Kern/Abgleich.swift`.
