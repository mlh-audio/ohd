# Contributing

**English** | [Deutsch](#deutsch)

Thank you for helping! English and German are both fine.

- **Found a bug or have an idea?** Click “Feedback” in the app or open an [issue](https://github.com/mlh-audio/open-horn-designer/issues/new/choose). If a result looks wrong, attach the exported design (`.json`).
- **Add a driver:** no programming needed, see [Adding drivers](docs/en/drivers.md). Only values from public datasheets, always with the source.
- **Add a language:** no programming needed, see [Adding a language](docs/en/languages.md).
- **Measured a finished box?** Please share it in an issue. Comparisons with real measurements are what this project lacks most.
- **Change the code:** [app/README.md](app/README.md) and [core/README.md](core/README.md) explain how to build and test. File names and comments in the source code are German. Please open an issue before larger changes.

Before a pull request, run `dart analyze` and `dart test` in `core`, and `flutter analyze` and `flutter test` in `app`. GitHub runs the same checks.

Contributions are published under the [GPL-3.0](LICENSE).

## Deutsch

Danke fürs Mithelfen! Deutsch und Englisch sind beide in Ordnung.

- **Fehler gefunden oder eine Idee?** Klick in der App auf „Feedback“ oder schreib ein [Issue](https://github.com/mlh-audio/open-horn-designer/issues/new/choose). Sieht ein Ergebnis falsch aus, häng den exportierten Entwurf (`.json`) an.
- **Treiber ergänzen:** ohne Programmieren, siehe [Treiber ergänzen](docs/de/treiber.md). Nur Werte aus öffentlichen Datenblättern, immer mit Quelle.
- **Sprache ergänzen:** ohne Programmieren, siehe [Sprache ergänzen](docs/de/sprachen.md).
- **Eine fertige Box gemessen?** Teil sie gern in einem Issue. Vergleiche mit echten Messungen fehlen dem Projekt am meisten.
- **Code ändern:** Bauen und Testen erklären [app/README.md](app/README.md) und [core/README.md](core/README.md). Dateinamen und Kommentare im Quellcode sind deutsch. Vor größeren Änderungen bitte erst ein Issue schreiben.

Vor einem Pull Request in `core` `dart analyze` und `dart test` ausführen, in `app` `flutter analyze` und `flutter test`. GitHub prüft dasselbe.

Beiträge erscheinen unter der [GPL-3.0](LICENSE).
