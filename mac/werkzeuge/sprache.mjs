// Erzeugt Ressourcen/en.json aus der Übersetzung der iPhone-App plus den Texten, die es nur am Mac gibt,
// und meldet T('…')-Texte ohne Übersetzung. Aufruf: node mac/werkzeuge/sprache.mjs
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
const wurzel = new URL('../', import.meta.url)
const js = readFileSync(new URL('../js/sprache.js', wurzel), 'utf8')
const EN = new Function('return ' + js.match(/const EN = (\{[\s\S]*?\n\})/)[1])()
const MAC = {
  'Die Datendatei ist nicht lesbar.': 'The data file cannot be read.', 'Die Datendatei ist gesperrt.': 'The data file is locked.',
  'Daten nicht lesbar – alte Datei aufgehoben als {n}': 'Data could not be read – the old file was kept as {n}', 'Speichern fehlgeschlagen: {f}': 'Could not save: {f}',
  'Neues Projekt …': 'New project …', 'Neues Unterprojekt …': 'New subproject …', 'Zeit nachtragen': 'Add time manually', 'Sicherung speichern …': 'Save backup …', 'Sicherung laden …': 'Load backup …',
  'Beenden': 'Finish', 'Abbrechen': 'Cancel', 'Löschen': 'Delete', 'Ersetzen': 'Replace', 'Entfernen': 'Remove', 'Datum entfernen': 'Clear date', 'Projekt anlegen': 'Create a project', 'Unterprojekte': 'Subprojects',
  '· Eintrag anklicken zum Bearbeiten': '· click an entry to edit', 'Noch nichts erfasst. Zum Starten auf das Zifferblatt klicken.': 'Nothing tracked yet. Click the dial to start.',
  'Zum Umbenennen in den Namen klicken. Die Uhr öffnet das Stundenkontingent.': 'Click a name to rename it. The clock opens its hour budget.',
  'Notizen': 'Notes', 'Zur Auswahl': 'Back to selection', 'Notiz schreiben … „/“ zeigt die Befehle': 'Write a note … “/” shows the commands',
  'Zuerst ein Projekt wählen; jedes Projekt und Unterprojekt hat eigene Notizen.': 'Choose a project first; every project and subproject has its own notes.',
  'Aufgaben zum Abhaken': 'Checklist', 'Liste mit Punkten': 'Bulleted list', 'Nummerierte Liste': 'Numbered list', 'Große Zeile': 'Large line', 'Gewöhnlicher Text': 'Plain text', 'Heutiges Datum': 'Today’s date',
  'Stunden pro Tag, leer = frei. Hinweis bei erreichtem Soll und bei 10 h.': 'Hours per day, empty = day off. Notice at target and at 10 h.',
  'Überstunden im Zeitraum {a} h': 'Overtime in period {a} h', 'Daten bleiben nur auf diesem Mac.': 'Your data stays on this Mac only.',
  'Mit iPhone abgleichen': 'Sync with iPhone', 'Abgleich mit dem iPhone': 'Sync with iPhone', 'Mit dem iPhone abgeglichen ({t})': 'Synced with your iPhone ({t})', 'Abgleich wartet auf das iPhone': 'Sync is waiting for the iPhone',
  'Am iPhone in der App ganz unten „Mit dem Mac abgleichen“ antippen und diesen Code scannen.': 'On the iPhone, tap “Sync with your Mac” at the very bottom of the app and scan this code.',
  'Keine Verbindung – wird von selbst wiederholt': 'No connection – retrying automatically', 'QR-Code zum Koppeln': 'QR code for pairing', 'Nur dem eigenen iPhone zeigen: Wer den Code hat, kann die Daten lesen.': 'Show it only to your own iPhone: anyone with the code can read the data.',
  'Code erneut zeigen': 'Show code again', 'Code kopieren': 'Copy code', 'Code kopiert': 'Code copied', 'iPhone koppeln': 'Pair iPhone', 'Zusammenführen': 'Merge', 'Der Abgleich wurde beendet': 'Syncing was stopped',
  'Zeiten, Projekte und Notizen sind danach auf beiden Geräten gleich. Beim ersten Mal werden die Daten zusammengeführt, nichts wird ersetzt.': 'Times, projects and notes will then be the same on both devices. The first time, the data is merged; nothing is replaced.',
  'Übertragen wird verschlüsselt über ein eigenes Postfach im Internet. Den Schlüssel haben nur deine Geräte.': 'Data is transferred encrypted through your own mailbox on the internet. Only your devices have the key.',
  'Abgleich beenden? Das verschlüsselte Postfach wird gelöscht. Alle Daten bleiben auf beiden Geräten erhalten.': 'Stop syncing? The encrypted mailbox is deleted. All data stays on both devices.',
  'Sicherung mit {n} Einträgen laden? Solange der Abgleich mit dem iPhone läuft, wird sie mit den jetzigen Daten zusammengeführt.': 'Load a backup with {n} entries? While syncing with the iPhone is on, it is merged with the current data.',
  'Pause seit {t}': 'Break since {t}', 'Bitte die App öffnen': 'Please open the app', 'in der App anlegen': 'create in the app', 'Voriges Projekt': 'Previous project', 'Voriges Unterprojekt': 'Previous subproject',
  'Zeit starten, pausieren und einem Projekt zuordnen.': 'Start and pause time and assign it to a project.',
  'Fokus': 'Focus', 'Lange P.': 'Long', 'Kurze Pause': 'Short break', 'Lange Pause': 'Long break', 'Anhalten': 'Pause', 'angehalten': 'paused', 'Von vorn': 'Restart', 'Überspringen': 'Skip',
  'Runde {i} von {n}': 'Round {i} of {n}', 'Runden bis zur langen Pause': 'Rounds until the long break', 'Runden': 'Rounds', 'Durchgang neu beginnen': 'Start over',
  'heute {n} × Fokus': '{n} × focus today', 'Einstellungen': 'Settings', 'Zeitgeld öffnen': 'Open Zeitgeld', 'App beenden': 'Quit app',
  'Nächste Phase von selbst starten': 'Start next phase automatically', 'Ton am Ende': 'Sound at the end', 'Beim Anmelden starten': 'Launch at login', 'Weniger: {n}': 'Less: {n}', 'Mehr: {n}': 'More: {n}',
  'bis {t}': 'until {t}', 'Fokuszeit geschafft': 'Focus time complete', 'Pause vorbei': 'Break is over', 'Jetzt {m} Min. Pause.': 'Now take a {m} min break.', 'Weiter mit {m} Min. Fokus.': 'Continue with {m} min of focus.',
}
const alle = { ...EN, ...MAC }
for (const o of ['Kern', 'Design', 'App', 'Pomodoro', 'Widget']) for (const f of readdirSync(new URL(o, wurzel))) if (f.endsWith('.swift')) {
  for (const m of readFileSync(new URL(`${o}/${f}`, wurzel), 'utf8').matchAll(/\bT\("((?:[^"\\]|\\.)*)"/g)) if (!(m[1] in alle)) { console.error('Übersetzung fehlt:', m[1]); process.exitCode = 1 }
}
writeFileSync(new URL('Ressourcen/en.json', wurzel), JSON.stringify(alle, null, 1) + '\n')
console.log(Object.keys(alle).length, 'Texte')
