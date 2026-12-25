# Zeitgeld – simple Arbeitszeiterfassung

Schlichte private Zeiterfassung fürs iPhone: ein großer Start/Stopp-Knopf, darunter Projekt → Unterprojekt.
Je Projekt optional Kunde, Leistungszeitraum und Stundenkontingent mit Restanzeige.
Gemerkte Orte (z. B. das Büro) starten die Zeit bei Ankunft und stoppen sie beim Verlassen. Keine Abrechnung.

**App:** https://wschmitza.github.io/arbeitszeiterfassung-simpel/

**Mac:** native App mit Widget und Pomodoro-Timer, siehe [mac/README.md](mac/README.md).

## Bedienung

| Was | Wie |
|---|---|
| Start/Stopp | Zifferblatt antippen. Der Zeiger macht eine Runde pro Stunde. |
| Pause | Runder Knopf rechts unter dem Zifferblatt. Der Eintrag bleibt einer; die Pausenzeit wird abgezogen und in Liste und Export ausgewiesen. „Weiter“ setzt fort, der Stopp-Knopf in der Pause beendet (Ende = Pausenbeginn). Beim Bearbeiten/Nachtragen lässt sich die Pause in Minuten eintragen. Bei Rückkehr an einen gemerkten Ort geht es automatisch weiter. |
| Zuordnen | Pfeil oder Balken antippen blättert weiter, Wischen vor/zurück. |
| Anlegen, bearbeiten, entfernen | Knopf „Projekt anlegen oder bearbeiten“: neues Projekt (Name, Kunde, Leistungszeitraum, Kontingent), Unterprojekt, gewähltes Projekt bearbeiten. Entfernen geht nur, solange keine Zeiten daran hängen. |
| Kontingent | Feld unter den Balken: erfasst / Kontingent, Rest, Balken (ab 80 % orange Schrift, darüber gestreift). Antippen öffnet das Bearbeiten. Gezählt wird das ganze Projekt samt Unterprojekten im Leistungszeitraum. Zusätzlich oder stattdessen: Stunden pro Tag, Woche (Mo–So) und Monat, die mit jeder Frist neu beginnen; auch je Unterprojekt (Reiter „Unterprojekt“). Der Balken oben zeigt das knappste. Der Export weist nur das Gesamtkontingent des Projekts aus. |
| Eintrag ändern | Unter „Heute“ antippen: Zuordnung, Beginn/Ende, löschen. Offene Einträge früherer Tage stehen dort, bis sie zugeordnet sind. |
| Sollarbeitszeit | Karte „Sollarbeitszeit“: Stunden je Wochentag (leer = frei, alles leer = keine Sollzeit). Kopf zeigt „Heute Ist / Soll“, das Zifferblatt „Soll um 13:30“ bzw. „+0:20 h über Soll“; einmalige Hinweise bei Erreichen des Solls und bei 10 h. Hinweise erscheinen nur bei geöffneter App. |
| Überstundenkonto | Erscheint mit der Sollzeit (Karte „Sollarbeitszeit“): Kontostand, „Konto ab“ und Anfangssaldo (z. B. 3:30 oder -1:15). Freie Tage (Urlaub/krank/Feiertag, auch als Zeitraum) zählen nicht als Soll. Der laufende Tag zählt nur mit Mehrarbeit; sein Soll wird erst nach Tagesende fällig. Auswertung und Export zeigen Saldo im Zeitraum und Kontostand. Hinweis: Eine geänderte Sollzeit gilt rückwirkend für das ganze Konto. |
| Sprache | Deutsch oder Englisch, zuerst nach Gerätesprache; Knopf „EN“/„DE“ ganz unten. Gilt auch für die Exporte. Eigene Namen (Projekte, Kunden, Orte) bleiben, wie sie sind. |
| Zurück-Taste (Android) | Schließt zuerst das offene Fenster bzw. das Bearbeiten, erst danach die App. |
| Vergessen zu starten | „+ Zeit nachtragen“, dann Datum und Zeiten einstellen. Überschneidungen werden angezeigt. |
| Auswertung | Woche, Monat oder Leistungszeitraum des gewählten Projekts (nur dessen Einträge) als PDF, Markdown oder CSV, mit Stand der Kontingente; auf dem iPhone über das Teilen-Menü (Dateien, Mail …). |
| Sicherung | Am Seitenende als JSON-Datei speichern bzw. laden. Wird nach 14 Tagen ohne Sicherung orange. |
| Abgleich mit dem Mac | Am Seitenende „Mit dem Mac abgleichen“, Code vom Mac scannen. Danach von selbst, solange die App offen ist; ohne Netz wird später nachgeholt. |
| Hell/Dunkel | Folgt dem iPhone; der runde Knopf am Seitenende legt es fest. |

## Automatisch per Ort

- **App geöffnet:** Erkennt Ankunft/Verlassen an gemerkten Orten selbst (Stecknadel-Knopf am Ort antippen).
- **App geschlossen:** iOS-Kurzbefehle übernehmen. Beim gemerkten Ort auf das Blitz-Symbol tippen: dort stehen die
  Schritte und die beiden Links (`?aktion=start&ort=…`, `?aktion=stopp&ort=…`).
- Automatisch gestartete Zeit hat zunächst keine Zuordnung („Projekt noch offen“).

**Wichtig:** Kurzbefehle öffnen Links in **Safari**. Eine auf dem Home-Bildschirm abgelegte Web-App hat auf dem
iPhone eigene, getrennte Daten. Wer die Automatik nutzt, verwendet die App daher in Safari (z. B. als Lesezeichen
oder angepinnter Tab). Ohne Automatik ist das Home-Bildschirm-Symbol die schönere Wahl.

## Daten

- Auf dem Gerät (localStorage). Ohne Abgleich verlässt nichts das iPhone; mit Abgleich gehen die Daten verschlüsselt über einen eigenen
  kleinen Dienst, den Schlüssel haben nur die Geräte (siehe [abgleich/README.md](abgleich/README.md)). Regelmäßig „Sicherung speichern“ nutzen.
- Modell (verschlankt aus `wschmitza/arbeitszeiterfassung`): `projekte` (→ `kundeId` optional, `von`/`bis` Leistungszeitraum,
  `kontingent`, `kontingentTag`, `kontingentWoche`, `kontingentMonat` in Stunden, ebenso am Unterprojekt), `notizen` (Text je Projekt- oder Unterprojekt-ID, bearbeitet nur in der Mac-App), `kunden` (nur Namen, am Projekt angegeben), `unterprojekte` (→ `projektId`), `eintraege` (Beginn/Ende in ms, Zuordnung darf leer sein), `orte`, `laufend`.
- Einträge hängen an `projektId`/`unterprojektId`; der Kunde ergibt sich aus dem Projekt. Ältere Daten mit
  reiner Kundenzuordnung werden beim Laden auf ein gleichnamiges Projekt umgestellt (`migrieren` in `js/daten.js`).

## Regeln im Ablauf

- Neue Auswahl innerhalb von 2 Min. nach Start/letzter Wahl gilt für den laufenden Eintrag, danach beginnt ein neuer.
- Einträge unter 1 Minute werden verworfen (versehentlich angetippt).
- Verlassen gilt erst nach zwei Messungen außerhalb von 1,5 × Umkreis (gegen GPS-Sprünge).

## Veröffentlichen (einmalig)

GitHub → Repo → **Settings → Pages** → Source **Deploy from a branch**, Branch **main**, Ordner **/ (root)** → Save.
Danach ist die App nach ein bis zwei Minuten unter der Adresse oben erreichbar; jeder Push auf `main` aktualisiert sie.

## Aufbau

Kein Build-Schritt. `index.html`, `app.css`, `js/` (app, daten, export, format, sprache, abgleich, zusammen), `abgleich/` (Dienst für den Abgleich), `sw.js` (offline),
`manifest.webmanifest`, `icons/`, `vendor/` (jsPDF 4.2.1 + jspdf-autotable 5.0.9, MIT, nur für PDF, wird bei Bedarf geladen; jsQR 1.4.0, Apache-2.0, zum Scannen beim Koppeln).
`mockup/` ist das ursprüngliche Klick-Mockup.

Lokal testen: `python3 -m http.server` im Repo, dann http://localhost:8000 öffnen.
