# Rechenkern, Befehle und MCP-Server

Alles in Dart. Die App benutzt denselben Kern. Alle Ergebnisse sind **simuliert** (1D), Treiberwerte sind Datenblattwerte. Nichts ist gemessen.

## Benutzen

Einmal bauen (Dart-SDK ab 3.8, steckt auch in Flutter):

    dart pub get
    dart compile exe bin/ohd.dart -o ohd      # unter Windows: -o ohd.exe

Beispiele:

    ./ohd treiber-suchen --zoll 12 --regeln "aes_w>=500"
    ./ohd entwurf-neu br "B&C 12NDL88ND" "12er 80 L" --setze br.vb=80 --setze br.fb=45
    ./ohd rechnen "12er 80 L" --bild
    ./ohd varianten "12er 80 L" --raster br.vb=60,120 --raster br.d=8,20 --zufall 10000 --regeln "welligkeit_db<=5"
    ./ohd hornresp-schreiben "12er 80 L"

`./ohd --help` zeigt alle Befehle, `./ohd BEFEHL --help` die Angaben. `--json` gibt das Ergebnis maschinenlesbar aus.

**MCP-Server** für KI-Programme: das Programm `ohd` mit der Angabe `mcp` anmelden. Er läuft nur lokal und öffnet keinen Netzwerkanschluss.

**Treiberdatenbank:** Im Projektordner findet `ohd` die Datenbank der App von selbst. Sonst `treiberdatenbank.json` neben das Programm legen oder den Ort in `OHD_TREIBER` nennen.

**Eigene Daten** landen in `OpenHornDesigner` im Benutzerordner, änderbar mit `OHD_DATEN`.

## Aufbau

- `lib/horn_kern.dart`: der Kern. Reines Dart ohne Dateizugriff.
- `lib/befehle.dart`: Befehle, Kommandozeile, MCP-Server, Dateien, Diagramme (`lib/src/io/`).
- `lib/src/tabellen.dart`: alle Typen, Felder und Grenzen. `lib/src/io/befehlstabelle.dart`: alle Befehle.

Das Dateiformat heißt `hornlab-entwurf/1`, nach der früheren Python-Fassung des Kerns. `projekt-laden` und `projekt-eintragen` arbeiten mit einer gemeinsamen Projektdatei für weitere Open Speaker Tools, die noch nicht veröffentlicht sind.

## Prüfen

`dart test` prüft den Kern, die Befehle und zwei Sätze Hornresp-Kurven (42 und 67 Fälle). `dart run pruefung/golden.dart test/golden` zeigt die Abweichung je Fall. `python pruefung/filter_scipy.py` vergleicht die Filter mit scipy.

Beim Entwickeln wurden außerdem 22.000 zufällige Entwürfe aller Bauformen mit der unabhängigen Python-Fassung verglichen. Der Pegel wich höchstens 0,0000002 dB ab. Diese Fassung liegt nicht in diesem Repo, ihre Ergebnisse für je ein Beispiel stehen in `test/beispiele`.

## Grenzen

- Projektdateien mit Waveguide: Das Luftvolumen des Waveguides fehlt hier. `projekt-laden` meldet das als Fehler, statt ein falsches Nettovolumen zu nehmen.
- Das AKABAK-Skript ist nicht mit AKABAK selbst geprüft.
- Hornresp rundet beim Einlesen: Filterfrequenzen auf ganze Hertz, Werte der Weiche auf eine Nachkommastelle. Bandpässe rechnet es immer mit QL 7, deshalb liest und schreibt dieses Programm dort QL 7.
- Path Length heißt in Hornresp der Abstand der Öffnungen (`env.abst`). Der Mehrweg zum Hörer (`env.weg`) passt in keine Hornresp-Datei.
- Die Dämmschicht an der Rückwand ist ein eigenes Stoffmodell. Hornresp rechnet sie gröber, oberhalb von 100 Hz weichen die Kurven ab.
- Die Spule mit Verlusten ist an Hornresp-Kurven abgelesen. Genauer ist das Modell mit `leb`, `ke`, `rss`.
- Bündelung, Klirr der Luft, Leistungskompression und Raumanhebung sind Richtwerte.
