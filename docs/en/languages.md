# Adding a language

**English** | [Deutsch](../de/sprachen.md)

Each language is one file in [`app/assets/sprachen`](../../app/assets/sprachen). No programming needed.

1. Copy `en.json` and name it after the language code, for example `fr.json`, `es.json` or `pt-BR.json`.
2. At the top, enter the name of the language in that language (`@name`) and the decimal sign (`@dezimal`, `,` or `.`).
3. In each line, translate only the right-hand part. The left-hand part is the German text. It is the key and must stay as it is.
4. Send it as a pull request.

The app finds the file by itself at the next build and lists the language in the settings. For `ohd`, run `dart run werkzeug/sprachen_erzeugen.dart` in `core` once, then it knows the language too. If you have no Dart, leave that step to us. Missing lines appear in English, so an unfinished file is fine.

Rules for the right-hand part:

- `{0}`, `{1}` and so on are placeholders for numbers and names. All of them must appear, in any order.
- Keep spaces at the beginning and end.
- If the left-hand part contains `|`, the word after it only explains the meaning (`Treiber|Mehrzahl` means drivers, plural).
- Keep it short, especially for buttons and tabs.

Check: `cd app`, then `flutter test test/sprachen_test.dart`.

## Changing texts in the program

- New texts in the app go into `tr('Text mit {0}', [value])`, messages from the calculation engine into `meldung(...)`. The key is always the German text.
- Every new text needs a line in `en.json`. The test lists everything that is missing or left over, and finds texts that were added without `tr`.
- If you change a German text, change the key in all language files too.
- The command line tool `ohd` and the MCP server use the same language files. After changing a text of the engine or a language file, run `dart run werkzeug/sprachen_erzeugen.dart` in `core`, `dart test` tells you if you forget. Commands, options and field names stay English in every language.
