# Open Horn Designer, the app

User interface for Mac, Windows and Linux (Flutter). All calculations happen in the Dart engine in `../core`, the app contains no acoustics of its own. File names and comments in the source code are German.

## Running and building

    flutter pub get
    flutter run -d macos            # or windows, linux
    flutter build macos --release   # only on a Mac (needs Xcode)
    flutter build windows --release # only on Windows (needs Visual Studio with C++)

The Windows installer is built from `windows/setup.iss` (Inno Setup 6), the Mac disk image in `.github/workflows/bauen.yml`, the Linux AppImage with `linux/paket/appimage.sh`.

Developed with Flutter 3.50.4 (Dart 3.14.4). The folder `core` must be next to `app`.

## Testing

    flutter analyze
    flutter test

- `test/modell_test.dart` compares key figures, sliders and notes of all 20 enclosure types with stored values.
- `test/treiberdatenbank_test.dart` checks every entry of the driver database.
- `test/oberflaeche_test.dart` operates the interface at four window widths (840 to 1700 points), with pages and dialogs in German and English.
- `test/sprachen_test.dart` checks the language files and finds texts that were added without translation.

## Structure

| File in `lib/src` | Purpose |
|---|---|
| `modell.dart` | design, sliders, notes, connection to the engine |
| `sprache.dart` | translation, language files in `assets/sprachen`, see [Adding a language](../docs/en/languages.md) |
| `ansichten.dart` | charts and cached results |
| `zustand.dart`, `speicher*.dart` | designs, undo, automatic saving |
| `aussehen.dart`, `bausteine.dart` | colors, font, buttons, fields, dialog frame |
| `eingaben.dart`, `seiten.dart`, `dialoge.dart`, `werkzeuge.dart` | user interface |
| `diagramm.dart`, `bild.dart` | curves, color maps, schematic, 3D picture (currently not in the menu) |

## Limits

- All results are calculated (1D), not measured.
- Minimum width 840 points, there is no phone layout.
- The Mac app is not signed with an Apple developer account, the Windows app is not signed at all.
