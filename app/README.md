# Open Horn Designer, die App

Oberfläche für Mac und Windows (Flutter). Gerechnet wird ausschließlich im Dart-Kern unter `../kern`, die App enthält keine eigene Akustikrechnung.

## Starten und bauen

    flutter pub get
    flutter run -d macos            # oder windows, linux
    flutter build macos --release   # nur auf einem Mac (Xcode nötig)
    flutter build windows --release # nur unter Windows (Visual Studio mit C++ nötig)

Entwickelt mit Flutter 3.50.4 (Dart 3.14.4). Der Ordner `kern` muss neben `app` liegen.

## Prüfen

    flutter analyze
    flutter test

`test/modell_test.dart` vergleicht Kennzahlen, Regler und Hinweise aller 20 Bauformen mit gespeicherten Sollwerten.
`test/treiberdatenbank_test.dart` prüft jeden Eintrag der Treiberdatenbank.
`test/oberflaeche_test.dart` bedient die Oberfläche in vier Fensterbreiten (840 bis 1700 Punkte), Seiten und Dialoge auf Deutsch und Englisch.
`test/sprachen_test.dart` prüft die Sprachdateien und findet Texte, die ohne Übersetzung eingebaut sind.

## Aufbau

| Datei in `lib/src` | Aufgabe |
| --- | --- |
| `modell.dart` | Entwurf, Regler, Hinweise, Verbindung zum Kern |
| `sprache.dart` | Übersetzung, Sprachdateien in `assets/sprachen`, siehe [SPRACHEN.md](../docs/SPRACHEN.md) |
| `ansichten.dart` | Diagramme und Zwischenspeicher der Ergebnisse |
| `zustand.dart`, `speicher*.dart` | Entwürfe, Rückgängig, automatisches Speichern |
| `aussehen.dart`, `bausteine.dart` | Farben, Schrift, Tasten, Felder, Dialograhmen |
| `eingaben.dart`, `seiten.dart`, `dialoge.dart`, `werkzeuge.dart` | Oberfläche |
| `diagramm.dart`, `bild.dart` | Kurven, Farbkarten, Schaltbild, 3D-Bild (zurzeit nicht im Menü) |

## Grenzen

- Alle Ergebnisse sind gerechnet (1D), nicht gemessen.
- Mindestbreite 840 Punkte, ein Handy-Layout fehlt.
- Unter Linux und auf einem Mac gebaut und gestartet. Windows ist vorbereitet, aber noch nie gebaut.
- Die Mac-App ist nicht mit einem Apple-Entwicklerkonto signiert, die Windows-App gar nicht.
