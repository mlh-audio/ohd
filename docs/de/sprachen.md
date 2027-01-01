# Sprache ergänzen

[English](../en/languages.md) | **Deutsch**

Jede Sprache ist eine Datei in [`app/assets/sprachen`](../../app/assets/sprachen). Programmieren ist nicht nötig.

1. `en.json` kopieren und nach dem Sprachkürzel benennen, zum Beispiel `fr.json`, `es.json` oder `pt-BR.json`.
2. Oben den Namen der Sprache (`@name`) in ihr selbst eintragen, dazu das Dezimalzeichen (`@dezimal`, `,` oder `.`).
3. In jeder Zeile nur den rechten Teil übersetzen. Links steht der deutsche Text, er ist der Schlüssel und bleibt.
4. Als Pull Request schicken.

Die App findet die Datei beim nächsten Bau selbst und zeigt die Sprache in den Einstellungen. Für `ohd` einmal in `core` `dart run werkzeug/sprachen_erzeugen.dart` ausführen, dann kennt es die Sprache auch. Wer kein Dart hat, überlässt uns diesen Schritt. Fehlende Zeilen erscheinen auf Englisch, eine halbfertige Datei ist also in Ordnung.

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
- Die Befehlszeile `ohd` und der MCP-Server benutzen dieselben Sprachdateien. Nach jeder Änderung an einem Text des Rechenkerns oder einer Sprachdatei in `core` `dart run werkzeug/sprachen_erzeugen.dart` ausführen, sonst meldet sich `dart test`. Befehle, Angaben und Feldnamen bleiben in jeder Sprache englisch.
