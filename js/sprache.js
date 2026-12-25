// Oberfläche Deutsch/Englisch. Der deutsche Text ist der Schlüssel, EN enthält die Übersetzung; fehlt sie, bleibt Deutsch.
// Die Startsprache setzt das kleine Skript im <head> von index.html (Wahl der Person, sonst Gerätesprache).

const EN = {
  // Kopf, Zifferblatt, Pause
  'Zeitgeld': 'Zeitgeld', 'Zeiterfassung': 'Time tracking', 'Heute erfasst': 'Tracked today', 'Heute': 'Today', 'KW {n}': 'Week {n}',
  'Heute {ist} h': 'Today {ist} h', 'Heute {ist} h · +{plus}': 'Today {ist} h · +{plus}', 'Heute {ist} / {soll} h': 'Today {ist} / {soll} h',
  'Zeiterfassung starten': 'Start tracking', 'Zeiterfassung stoppen, läuft seit {t}': 'Stop tracking, running since {t}',
  'Nach der Pause weiterarbeiten': 'Resume work after the break', 'Pause beenden, nicht weiterarbeiten': 'End the break without resuming',
  'bereit': 'ready', 'Start': 'Start', 'Stopp': 'Stop', 'Weiter': 'Resume', 'Pause': 'Break',
  'Projekt noch offen': 'No project yet', 'seit {t}': 'since {t}', 'seit {t} · Soll um {s}': 'since {t} · target at {s}',
  'Pause seit {t} · {d} h': 'Break since {t} · {d} h', 'über 10 h – Höchstgrenze': 'over 10 h – daily limit', '+{d} h über Soll': '+{d} h over target',
  'Unter einer Minute – verworfen': 'Less than a minute – discarded', 'Beendet': 'Finished',
  'Pause – zum Fortsetzen auf „Weiter“': 'On a break – tap “Resume” to continue', 'Weiter nach {d} h Pause': 'Resumed after a {d} h break',
  'Gewechselt zu {n}': 'Switched to {n}', 'Speichern fehlgeschlagen – Speicher voll?': 'Could not save – is the storage full?',

  // Auswahl und Projektdaten
  'Zuordnung': 'Assignment', 'Projekt': 'Project', 'Unterprojekt': 'Subproject', 'Nächstes Projekt': 'Next project', 'Nächstes Unterprojekt': 'Next subproject',
  'zuerst Projekt': 'project first', 'antippen zum Anlegen': 'tap to create', '– keins –': '– none –', '– wählen –': '– choose –', '– ohne –': '– none –',
  '· noch {d} h': '· {d} h left', '· {d} h drüber': '· {d} h over', '· {d} h heute': '· {d} h today',
  'keine Auswahl': 'nothing selected', ', antippen für nächstes': ', tap for next', 'nicht zugeordnet': 'unassigned',
  'Projektdaten bearbeiten': 'Edit project details', 'Projekt anlegen oder bearbeiten': 'Create or edit a project',
  'Stundenkontingent': 'Hour budget', 'Leistungszeitraum': 'Project period', 'ab {d}': 'from {d}', 'bis {d}': 'until {d}',
  'Leistungszeitraum endete {d}': 'Period ended {d}', 'Leistungszeitraum ab {d}': 'Period starts {d}',
  '{a} von {b} h': '{a} of {b} h', 'noch {d} h · {p} %': '{d} h left · {p}%', '{d} h über Kontingent': '{d} h over budget',
  '{d} h erfasst': '{d} h tracked', '{d} h erfasst im Zeitraum': '{d} h tracked in period', 'kein Kontingent': 'no budget',
  'Gesamt': 'Total', 'Woche': 'Week', 'Monat': 'Month', 'pro Tag': 'per day', 'pro Woche': 'per week', 'pro Monat': 'per month',
  'Stundenkontingent (Stunden, optional)': 'Hour budget (hours, optional)', 'Die Notizen dazu werden mit gelöscht.': 'Its notes will be deleted too.',

  // Eintrag bearbeiten, nachtragen, Heute
  'Fertig': 'Done', 'am': 'on', 'von': 'from', 'bis': 'to', 'Min.': 'min', 'Eintrag löschen': 'Delete entry',
  'Laufender Eintrag': 'Running entry', 'Eintrag vom {d}': 'Entry of {d}', 'Dauer {d} h': 'Duration {d} h', ' (Pause {d})': ' (break {d})',
  ' · überschneidet {x}': ' · overlaps {x}', 'Beginn muss vor dem Ende liegen': 'The start must be before the end',
  'Pause ist länger als die Zeitspanne': 'The break is longer than the time span', 'Pause muss kürzer als die Zeitspanne sein': 'The break must be shorter than the time span',
  'Ende liegt in der Zukunft': 'The end is in the future', 'Diesen Eintrag löschen?': 'Delete this entry?', 'Eintrag gelöscht': 'Entry deleted',
  'Gespeichert für {d} – zu sehen in der Auswertung': 'Saved for {d} – shown in the report',
  'Kurz nach Mitternacht – bitte später nachtragen': 'Just after midnight – please add it later',
  'Datum, Zeiten und Zuordnung einstellen, dann „Fertig“': 'Set date, times and project, then tap “Done”',
  '· Eintrag antippen zum Bearbeiten': '· tap an entry to edit', '+ Zeit nachtragen': '+ Add time manually',
  'Noch nichts erfasst. Zum Starten auf das Zifferblatt tippen.': 'Nothing tracked yet. Tap the dial to start.', 'jetzt': 'now', ' · Pause {d}': ' · break {d}',

  // Projektblatt
  'Projekte': 'Projects', 'Neues Projekt': 'New project', 'Bearbeiten': 'Edit', 'Name': 'Name', 'z. B. Website-Relaunch': 'e.g. website relaunch',
  'Kunde': 'Client', 'optional': 'optional', 'Leistung ab': 'Period from', 'optional, z. B. 40': 'optional, e.g. 40',
  'Projekt entfernen': 'Remove project', 'Anlegen': 'Create', 'Speichern': 'Save', 'Name des Unterprojekts': 'Subproject name', 'Unterprojektname …': 'Subproject name …',
  'Kunde, Leistungszeitraum und Kontingent sind optional.': 'Client, project period and hour budget are optional.',
  '„{n}“ bearbeiten': 'Edit “{n}”', 'Neues Unterprojekt für „{n}“': 'New subproject for “{n}”', '„{n}“:': '“{n}”:', 'umbenennen': 'rename', 'entfernen': 'remove',
  'Unterprojekt umbenennen': 'Rename subproject', '„{n}“ gibt es hier schon': '“{n}” already exists here', 'Umbenannt in „{n}“': 'Renamed to “{n}”',
  '„{n}“ hat erfasste Zeiten – nur ändern möglich': '“{n}” has tracked time – it can only be edited',
  '„{n}“ entfernen?': 'Remove “{n}”?', '„{n}“ samt Unterprojekten entfernen?': 'Remove “{n}” and its subprojects?', '„{n}“ entfernt': '“{n}” removed',
  'Bitte einen Projektnamen eingeben': 'Please enter a project name', 'Kontingent bitte als Zahl in Stunden, z. B. 40 oder 37,5': 'Please enter the budget in hours, e.g. 40 or 37.5',
  'Leistungszeitraum: Beginn liegt nach dem Ende': 'Project period: the start is after the end', 'Projekt „{n}“ gibt es schon': 'Project “{n}” already exists',
  '„{n}“ gespeichert': '“{n}” saved', 'Projekt „{n}“ angelegt': 'Project “{n}” created', 'Unterprojekt „{n}“ angelegt': 'Subproject “{n}” created',

  // Orte
  'Orte': 'Places', 'Am Ort antippen, um ihn zu merken': 'Tap while you are there to save it', 'Weiteren Ort: dort antippen': 'Another place: tap while there',
  'Aktuellen Ort speichern': 'Save current place', 'Automatisch': 'Automatic', 'Start bei Ankunft, Stopp beim Verlassen': 'Start on arrival, stop on leaving',
  'Automatisch starten und stoppen': 'Start and stop automatically', 'Dieses Gerät meldet keinen Standort.': 'This device does not report a location.',
  'Standort nicht freigegeben (Einstellungen → Datenschutz → Ortungsdienste → Safari).': 'Location access is blocked. Please allow it for this app or browser in your phone’s settings.',
  'Standort gerade nicht ermittelbar.': 'Location not available right now.', 'Standort wird ermittelt …': 'Getting location …',
  'Ort': 'Place', 'Ort {n}': 'Place {n}', 'Büro': 'Office', 'Name für diesen Ort (Genauigkeit ±{m} m)': 'Name for this place (accuracy ±{m} m)', '„{n}“ gemerkt': '“{n}” saved',
  'Kurzbefehl einrichten': 'Set up a shortcut', 'Ort löschen': 'Delete place', 'Umkreis {m} m': 'Radius {m} m', ' · du bist hier': ' · you are here', '„{n}“ löschen?': 'Delete “{n}”?',
  'Angekommen – Zeit läuft': 'Arrived – time is running', 'Angekommen in {n} – Zeit läuft': 'Arrived at {n} – time is running',
  'Automatik ist aus – nicht gestartet': 'Automatic is off – not started', 'Automatik ist aus – nicht gestoppt': 'Automatic is off – not stopped',
  'Verlassen – gestoppt': 'Left – stopped', '{n} verlassen – gestoppt': 'Left {n} – stopped', ', bitte zuordnen': ', please assign a project',
  'Link kopiert': 'Link copied', 'Kopieren nicht möglich – Link lange antippen': 'Could not copy – press and hold the link',

  // Hilfe zu Kurzbefehlen (mit Auszeichnung)
  'Automatisch per Kurzbefehl': 'Automatic with Shortcuts (iPhone)',
  'Damit die Zeit auch bei geschlossener App startet und stoppt, übernimmt das iPhone das Erkennen des Orts:': 'To start and stop even while the app is closed, let the iPhone detect the place:',
  'App <b>Kurzbefehle</b> → <b>Automation</b> → <b>+</b> → <b>Ankommen</b>.': 'Open <b>Shortcuts</b> → <b>Automation</b> → <b>+</b> → <b>Arrive</b>.',
  'Ort <b id="hort1">Büro</b> wählen, <b>Sofort ausführen</b> einstellen.': 'Choose <b id="hort1">Office</b> and set <b>Run Immediately</b>.',
  'Aktion <b>URL öffnen</b> mit diesem Link:': 'Add the action <b>Open URLs</b> with this link:',
  'Genauso eine zweite Automation <b>Verlassen</b> mit diesem Link:': 'Do the same for a second automation, <b>Leave</b>, with this link:',
  'Die Links öffnen die App in Safari. Deshalb die App zum Erfassen ebenfalls in Safari nutzen, nicht als Symbol auf dem Home-Bildschirm: beide haben getrennte Daten.': 'The links open the app in Safari. So use the app in Safari as well, not from the Home Screen icon: the two keep separate data.',
  'Kopieren': 'Copy', 'Schließen': 'Close',

  // Sollarbeitszeit, Überstundenkonto, freie Tage
  'Sollarbeitszeit': 'Target hours', 'Stunden pro Tag, leer = frei. Hinweis, wenn das Soll erreicht ist und bei 10 h; Überstunden werden gezählt.': 'Hours per day, empty = day off. You get a notice when the target is reached and at 10 h; overtime is counted.',
  'Mo': 'Mon', 'Di': 'Tue', 'Mi': 'Wed', 'Do': 'Thu', 'Fr': 'Fri', 'Sa': 'Sat', 'So': 'Sun', 'Sollstunden {t}': 'Target hours {t}',
  '10 Stunden erreicht – gesetzliche Höchstgrenze': '10 hours reached – the legal daily limit in Germany', 'Soll von {d} h erreicht – alles darüber sind Überstunden': 'Target of {d} h reached – anything beyond is overtime',
  'Bitte Stunden zwischen 0 und 24 eintragen': 'Please enter hours between 0 and 24', 'Überstundenkonto': 'Overtime balance', 'Konto ab': 'Count from', 'Anfangssaldo (h)': 'Opening balance (h)',
  'z. B. 3:30 oder -1:15': 'e.g. 3:30 or -1:15', 'Freie Tage': 'Days off', 'Urlaub, Krankheit, Feiertag: an diesen Tagen gilt kein Soll.': 'Vacation, sick leave, public holidays: no target on these days.',
  'bis (optional)': 'to (optional)', 'Urlaub': 'Vacation', 'krank': 'Sick', 'Feiertag': 'Holiday', 'Eintragen': 'Add', 'Freie Tage entfernen': 'Remove days off',
  'Bitte ein Datum wählen': 'Please choose a date', '„bis“ liegt vor „von“': '“to” is before “from”', '1 Tag eingetragen: {a}': '1 day added: {a}', '{n} Tage eingetragen: {a}': '{n} days added: {a}',
  'Beginn darf nicht in der Zukunft liegen': 'The start cannot be in the future', 'Anfangssaldo z. B. als 3:30, -1:15 oder 2,5': 'Opening balance, e.g. 3:30, -1:15 or 2.5',

  // Auswertung und Sicherung
  'Auswertung': 'Report', 'Diese Woche': 'This week', 'Letzte Woche': 'Last week', 'Dieser Monat': 'This month', 'Letzter Monat': 'Last month',
  'Leistungszeitraum · {n}': 'Project period · {n}', 'Leistungszeitraum (erst Projekt wählen)': 'Project period (choose a project)', '1 Eintrag': '1 entry', '{n} Einträge': '{n} entries', ' · {d} h offen': ' · {d} h unassigned',
  'Überstunden im Zeitraum <b>{a} h</b> · Konto gesamt <b>{b} h</b>': 'Overtime in period <b>{a} h</b> · total balance <b>{b} h</b>',
  'Keine Einträge in diesem Zeitraum': 'No entries in this period', '{n} gespeichert': '{n} saved', 'Export fehlgeschlagen: {f}': 'Export failed: {f}',
  'Daten bleiben nur auf diesem Gerät.': 'Your data stays on this device only.', 'Sicherung speichern': 'Save backup', 'Sicherung laden': 'Load backup',
  'Sicherung speichern (zuletzt heute)': 'Save backup (last: today)', 'Sicherung speichern (zuletzt gestern)': 'Save backup (last: yesterday)', 'Sicherung speichern (zuletzt vor {n} Tagen)': 'Save backup (last: {n} days ago)',
  'keine Sicherung dieser App': 'not a backup of this app', 'Sicherung mit {n} Einträgen laden? Die jetzigen Daten auf diesem Gerät werden ersetzt.': 'Load a backup with {n} entries? The current data on this device will be replaced.',
  'Sicherung geladen': 'Backup loaded', 'Laden fehlgeschlagen: {f}': 'Loading failed: {f}', 'Zeitgeld-Sicherung': 'Zeitgeld-Backup',

  // Abgleich mit dem Mac
  'Mit dem Mac abgleichen': 'Sync with your Mac', 'Abgleich mit dem Mac': 'Sync with your Mac', 'Mit dem Mac abgeglichen ({t})': 'Synced with your Mac ({t})', 'Abgleich gerade ohne Verbindung (zuletzt {t})': 'Sync currently offline (last {t})', 'zuletzt {t}': 'last {t}', 'zuletzt {t}, gerade keine Verbindung': 'last {t}, currently offline',
  'In der Mac-App unten <b>Mit iPhone abgleichen</b> wählen und den Code von hier aus scannen.': 'In the Mac app, choose <b>Sync with iPhone</b> at the bottom, then scan the code from here.', 'Code scannen': 'Scan code', 'Oder Code einfügen': 'Or paste the code', 'Koppeln': 'Pair',
  'Die Daten beider Geräte werden zusammengeführt, nichts wird ersetzt. Übertragen wird verschlüsselt; lesen können sie nur deine Geräte.': 'The data of both devices is merged, nothing is replaced. It is transferred encrypted; only your devices can read it.',
  'Läuft von selbst, solange die App offen ist. Übertragen wird verschlüsselt; lesen können die Daten nur deine Geräte.': 'Runs by itself while the app is open. Data is transferred encrypted; only your devices can read it.',
  'Abgleich beenden': 'Stop syncing', 'Abgleich beendet': 'Sync stopped', 'Abgleich auf diesem iPhone beenden? Alle Daten bleiben auf beiden Geräten erhalten.': 'Stop syncing on this iPhone? All data stays on both devices.',
  'Gekoppelt': 'Paired', 'Gekoppelt – ab jetzt gleichen sich beide Geräte ab': 'Paired – both devices now stay in sync', 'Verbinde …': 'Connecting …', 'Das ist kein Code aus der Mac-App': 'This is not a code from the Mac app',
  'Dieser Code gilt nicht mehr – am Mac neu koppeln': 'This code is no longer valid – pair again on the Mac', 'Keine Verbindung – bitte noch einmal versuchen': 'No connection – please try again', 'Kamera nicht verfügbar – bitte den Code einfügen': 'Camera not available – please paste the code',
  'Der Abgleich wurde am Mac beendet': 'Syncing was stopped on the Mac',
  'Sicherung mit {n} Einträgen laden? Solange der Abgleich mit dem Mac läuft, wird sie mit den jetzigen Daten zusammengeführt.': 'Load a backup with {n} entries? While syncing with the Mac is on, it is merged with the current data.',
  'Hell- oder Dunkelmodus umschalten': 'Switch between light and dark mode', 'Zu hell wechseln': 'Switch to light', 'Zu dunkel wechseln': 'Switch to dark',

  // Export
  'Arbeitszeiten {t}': 'Timesheet {t}', 'Arbeitszeiten': 'Timesheet', '_bis_': '_to_', 'Datum': 'Date', 'Beginn': 'Start', 'Ende': 'End', 'Zeit': 'Time', 'Dauer': 'Duration',
  'Pause (h:mm)': 'Break (h:mm)', 'Dauer (h:mm)': 'Duration (h:mm)', 'Dauer (Std.)': 'Duration (hours)', 'Übersicht': 'Overview', 'Stunden': 'Hours', 'Summe': 'Total', 'Einträge': 'Entries',
  ' · gesamt **{d} h** ({z} Std.)': ' · total **{d} h** ({z} hours)', ' · davon {d} h nicht zugeordnet': ' · of which {d} h unassigned', ' · erstellt am {d}': ' · created {d}', 'Projekt / Unterprojekt': 'Project / subproject',
  'Kontingente': 'Hour budgets', 'Kontingente (Stand {d})': 'Hour budgets (as of {d})', 'Stand {d}, erfasst im gesamten Leistungszeitraum': 'As of {d}, tracked over the whole project period', 'Kontingent': 'Budget', 'erfasst': 'Tracked', 'Rest': 'Left',
  'Überstunden': 'Overtime', 'Überstunden (Konto ab {d})': 'Overtime (counted from {d})', 'Konto ab {a}, Stand {b}': 'Counted from {a}, as of {b}', 'Soll': 'Target', 'Ist': 'Actual', 'Saldo im Zeitraum': 'Balance in period', 'Kontostand gesamt': 'Total balance',
  'Freie Tage: {x}': 'Days off: {x}', 'Seite {i} von {n}': 'Page {i} of {n}',
}

export const sprache = () => (document.documentElement.lang === 'en' ? 'en' : 'de')
export const gebiet = () => (sprache() === 'en' ? 'en-GB' : 'de-DE')

/** Text in der gewählten Sprache; {name} wird durch werte.name ersetzt. */
export const T = (text, werte) => {
  const s = (sprache() === 'en' && EN[text]) || text
  return werte ? s.replace(/\{(\w+)\}/g, (ganz, k) => (k in werte ? werte[k] : ganz)) : s
}

/* ---------- Feste Texte aus index.html ---------- */
// Beim Laden einmal eingesammelt, bevor die App eigene Inhalte (z. B. Projektnamen) einsetzt.
const fest = []
{
  const schluessel = (s) => s.replace(/\u00AD/g, '').trim()
  const merken = (roh, setzen) => { const k = schluessel(roh); if (k in EN) fest.push(() => setzen(sprache() === 'en' ? roh.replace(roh.trim(), () => EN[k]) : roh)) }
  for (const el of document.querySelectorAll('[data-html]')) merken(el.innerHTML, (s) => { el.innerHTML = s })
  for (const el of document.querySelectorAll('body *')) for (const a of ['placeholder', 'aria-label', 'title'])
    if (el.hasAttribute(a)) merken(el.getAttribute(a), (s) => el.setAttribute(a, s))
  const lauf = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT)
  while (lauf.nextNode()) { const n = lauf.currentNode; if (!n.parentElement.closest('[data-html],script')) merken(n.data, (s) => { n.data = s }) }
}
export function festeTexte() {
  for (const f of fest) f()
  document.title = 'Zeitgeld'
  document.querySelector('link[rel=manifest]').href = sprache() === 'en' ? 'manifest.en.webmanifest' : 'manifest.webmanifest'
  document.documentElement.classList.add('uebersetzt') // bis dahin blendet app.css die englische Seite aus
}
export function spracheSetzen(s) {
  document.documentElement.lang = s
  try { localStorage.setItem('zeit.sprache', s) } catch {}
  festeTexte()
}
