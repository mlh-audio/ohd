# Sprachen

*English: [Adding a language](#adding-a-language)*

## Eine Sprache hinzufügen

Jede Sprache ist eine Datei in [`app/assets/sprachen`](../app/assets/sprachen). Programmieren ist nicht nötig.

1. `en.json` kopieren und nach dem Sprachkürzel benennen, zum Beispiel `fr.json`, `es.json` oder `pt-BR.json`.
2. Oben den Namen der Sprache (`@name`) in ihr selbst eintragen, dazu das Dezimalzeichen (`@dezimal`, `,` oder `.`).
3. In jeder Zeile nur den rechten Teil übersetzen. Links steht der deutsche Text, er ist der Schlüssel und bleibt.
4. Als Pull Request schicken.

Die App findet die Datei beim nächsten Bau selbst und zeigt die Sprache in den Einstellungen. Fehlende Zeilen erscheinen auf Englisch, eine halbfertige Datei ist also in Ordnung.

Regeln für die rechte Seite:

- `{0}`, `{1}` und so weiter sind Platzhalter für Zahlen und Namen. Alle müssen vorkommen, die Reihenfolge ist frei.
- Leerzeichen am Anfang und Ende bleiben.
- Steht links ein `|`, erklärt das Wort dahinter nur die Bedeutung (`Treiber|Mehrzahl`).
- Kurz bleiben, vor allem bei Tasten und Reitern.

Prüfen: `cd app`, dann `flutter test test/sprachen_test.dart`.

## Texte im Programm ändern

- Neue Texte in der App stehen in `tr('Text mit {0}', [wert])`, Meldungen des Rechenkerns in `meldung(...)`.
- Zu jedem neuen Text gehört eine Zeile in `en.json`. Der Test nennt alles, was fehlt oder übrig ist, und findet Texte, die ohne `tr` eingebaut sind.
- Wer einen deutschen Text ändert, ändert auch den Schlüssel in allen Sprachdateien.
- Die Befehlszeile `ohd` und der MCP-Server sprechen vorerst nur Deutsch.

## Adding a language

Each language is one file in [`app/assets/sprachen`](../app/assets/sprachen). No programming needed.

1. Copy `en.json` and name it after the language code, for example `fr.json`, `es.json` or `pt-BR.json`.
2. At the top, enter the name of the language in that language (`@name`) and the decimal sign (`@dezimal`, `,` or `.`).
3. In each line, translate only the right-hand part. The left-hand part is the German text. It is the key and must stay as it is.
4. Send it as a pull request.

The app finds the file by itself at the next build and lists the language in the settings. Missing lines appear in English, so an unfinished file is fine.

Rules for the right-hand part:

- `{0}`, `{1}` and so on are placeholders for numbers and names. All of them must appear, in any order.
- Keep spaces at the beginning and end.
- If the left-hand part contains `|`, the word after it only explains the meaning (`Treiber|Mehrzahl` means drivers, plural).
- Keep it short, especially for buttons and tabs.

Check: `cd app`, then `flutter test test/sprachen_test.dart`.
