<div align="center">

### [Webseite: mlh-audio.github.io/open-horn-designer](https://mlh-audio.github.io/open-horn-designer/de/)

<img src="docs/images/logo.svg" width="96" alt="">

# Open Horn Designer

**Basshörner und Lautsprechergehäuse entwerfen, bevor du sie baust.**

Basshörner, Tapped Horns, Paraflex und Subwoofer. Eine kostenlose Hornresp-Alternative für Mac und Windows.

[English](README.md) | **Deutsch**

[![Tests](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml/badge.svg?branch=main)](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml)
[![Lizenz: GPL-3.0](https://img.shields.io/badge/Lizenz-GPL--3.0-5A93E0)](LICENSE)
![Windows und Mac](https://img.shields.io/badge/f%C3%BCr-Windows%20%7C%20Mac-5A93E0)

[Laden](#laden) · [Anleitung](docs/de/anleitung.md) · [Befehlszeile und KI](docs/de/automatisierung.md) · [Mitmachen](CONTRIBUTING.md#deutsch)

</div>

![Entwurfsseite mit einem Basshorn und seiner Pegelkurve](docs/images/de/design.png)

- **20 Bauformen:** geschlossen, Bassreflex, Passivmembran, Bandpass, Transmission Line, Basshorn, Tapped Horn, Compound Horn, Paraflex und mehr
- **1975 Treiber** von 33 Herstellern wie 18 Sound, B&C, Celestion, Dayton Audio, FaitalPRO, RCF, SB Acoustics und Scan-Speak, sofort benutzbar
- **Gegen Hornresp geprüft:** 109 gespeicherte Vergleiche laufen bei jedem Test mit
- **Eine Million Varianten in Sekunden** auf der Befehlszeile
- **Arbeitet mit KI:** Über den eingebauten MCP-Server rechnen Claude und andere Assistenten Boxen für dich
- Kostenlos, quelloffen, läuft ohne Internet, auf Deutsch und Englisch

> **Vorschau, Version 0.1.** Alle Ergebnisse sind gerechnet (1D), nicht gemessen. Miss die fertige Box nach, bevor du sie voll belastest.

## Laden

Unter [Releases](https://github.com/mlh-audio/open-horn-designer/releases):

- **Windows (64 Bit):** `open-horn-designer-setup.exe` öffnen und dem Installationsprogramm folgen
- **Mac (ab macOS 12):** `open-horn-designer.dmg` öffnen und die App in „Programme“ ziehen

Du kannst die App auch [selbst bauen](app/README.md).

Die App ist noch nicht bei Microsoft oder Apple angemeldet. Darum warnen beide Systeme beim ersten Start. Die [Anleitung](docs/de/anleitung.md#installieren) zeigt, was du anklickst.

Danach: Bauform wählen, Treiber aussuchen, Regler schieben. Die Kurve folgt sofort.

## Was die App kann

### Entwerfen

Stell die Maße ein und sieh Pegel, Maximalpegel, Impedanz, Auslenkung, Luftgeschwindigkeit, Gruppenlaufzeit und mehr. Dazu kommen Filter, passive Weiche, Dämmstoff sowie mehrere Treiber und Boxen. Hinweise melden, wenn etwas kritisch wird, zum Beispiel zu schnelle Luft im Port.

### Optimieren

![Optimieren mit fünf Vorschlägen im Vergleich zum jetzigen Entwurf](docs/images/de/optimize.png)

Trag ein, was die Box können muss: Einsatzbereich, Volumen, Pegel, Welligkeit, Luftgeschwindigkeit. Die App sucht mehrere Vorschläge, die alles einhalten, vom lautesten bis zum kleinsten. Geht es nicht, sagt sie, welche Vorgabe du lockern müsstest.

### Vergleichen

![Drei Entwürfe in einem Diagramm](docs/images/de/compare.png)

Leg deine Entwürfe übereinander oder lade eine Messung aus REW über die Rechnung.

### Treiber

![Treiberdatenbank mit Datenblattwerten](docs/images/de/drivers.png)

| Hersteller | Treiber | Hersteller | Treiber | Hersteller | Treiber |
|---|---|---|---|---|---|
| 18 Sound | 226 | Visaton | 75 | Morel | 28 |
| Dayton Audio | 141 | Precision Devices | 68 | BMS | 25 |
| PRV Audio | 132 | RCF | 64 | Purifi | 25 |
| FaitalPRO | 118 | Scan-Speak | 64 | Fane | 21 |
| B&C Speakers | 108 | Eminence | 52 | Monacor | 15 |
| Beyma | 99 | Peerless | 50 | Mivoc | 13 |
| Lavoce | 95 | SEAS | 46 | Omnes Audio | 8 |
| SB Acoustics | 86 | Oberton | 44 | Gradient | 7 |
| Celestion | 82 | SB Audience | 44 | HOQS | 6 |
| Wavecor | 82 | Tang Band | 36 | Accuton | 3 |
| Sica | 81 | Fostex | 29 | Mark Audio | 2 |

Bei jedem Treiber stehen die Datenblattwerte und ihre Quelle, dazu, wofür der Hersteller ihn anbietet: HiFi (687), PA (1288), Car-HiFi (161) oder Instrumente (87). Manche Treiber gehören zu mehreren Bereichen. Was du nicht brauchst, schaltest du ab, dann übergeht es die automatische Suche. **Die Datenbank wächst weiter.** Eigene Treiber kannst du in der App anlegen oder [für alle ergänzen](docs/de/treiber.md).

### Dateien austauschen

Liest und schreibt Hornresp-Dateien. Exportiert Pegel (FRD) und Impedanz (ZMA) für VituixCAD und REW, Kurven als CSV und ein AKABAK-Skript.

### Paraflex

Die vier Paraflex-Arten PH1 bis PH4 sind wie in Hornresp eingebaut, mit jedem Abschnitt, jeder Länge, allen drei Trichterformen von Hornresp und Dämmstoff in jedem Abschnitt. Für eine erste Idee gibt es auch eine vereinfachte Paraflex.

Name und Konstruktionen stammen von Matthew Morgan J. und der [High Order Quarterwave Society](https://github.com/High-Order-Quarterwave-Society). Ihre Baupläne sind nicht Teil dieses Projekts.

## Du suchst Hornresp für den Mac?

Hornresp ist ein Windows-Programm, eine Mac-Version gibt es nicht. Open Horn Designer ist eine unabhängige Alternative, die direkt auf macOS läuft, ohne Windows. Deine Exportdateien aus Hornresp kann die App öffnen und auch schreiben.

## Eine Million Varianten in Sekunden

Die App benutzt denselben Rechenkern wie die Befehlszeile `ohd`. Diese Suche probiert eine Million Bassreflexboxen für einen 18-Zöller und behält die mit wenig Welligkeit und leisen Ports:

![Terminal mit der Suche und dem Ergebnis nach 17 Sekunden](docs/images/terminal.png)

Zeit für 1.000.000 zufällige Varianten mit je 170 Frequenzen, gemessen auf einem Cloud-Rechner mit 4 Kernen (Intel Xeon, 2,3 GHz):

| Bauform | Zeit |
|---|---|
| Geschlossen | rund 15 s |
| Bassreflex | rund 25 s |
| Basshorn | rund 25 s |

Die Zeit hängt von deinem Rechner ab und davon, wie viele Maße du veränderst.

## Automatisieren

### Befehlszeile

```sh
# 18-Zöller mit hoher Belastbarkeit und viel Hub finden
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"

# Bassreflexbox mit 180 Litern und 35 Hz anlegen und rechnen
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image

# Jeden 18-Zöller in 7 Volumen und 18 Abstimmungen probieren, lauteste zuerst
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

Befehle und Angaben sind englisch, Hilfe und Meldungen gibt es mit `--lang de` auf Deutsch. Mit `--json` wird die Ausgabe für Skripte lesbar. Alles Weitere steht unter [Befehlszeile und KI](docs/de/automatisierung.md).

### Claude und andere KI-Assistenten

`ohd` ist auch ein [MCP](https://modelcontextprotocol.io)-Server mit 24 Werkzeugen. Er läuft auf deinem Rechner und öffnet keinen Netzwerkanschluss. In Claude Code richtet ihn eine Zeile ein:

```sh
claude mcp add ohd -- /pfad/zu/ohd mcp
```

Danach fragst du einfach:

> Welcher 12-Zöller spielt in 80 Litern Bassreflex am tiefsten und schafft noch 115 dB?

Einrichtung in Claude Desktop und alle Befehle: [Befehlszeile und KI](docs/de/automatisierung.md).

## Wie genau ist das?

Der Rechenkern wurde gegen [Hornresp](http://www.hornresp.net/) validiert, den bekannten Hornsimulator von David McBean. **Verglichen wurde Simulation mit Simulation, nicht mit Messungen.** Weitere Vergleiche folgen.

| Verglichen mit Hornresp | Größte Abweichung |
|---|---|
| Hörner, geschlossen, Bassreflex, Passivmembran, Paraflex | 0,05 dB |
| Die meisten Bandpässe, Dämmstoff im Horn | 0,1 dB |
| Bandpass 6. Ordnung in Reihe und 8. Ordnung parallel | 0,35 dB, an einer schmalen Resonanz über 490 Hz |

Das sind 42 Referenzfälle. Weitere 67 prüfen Filter, Weiche, Spule mit Verlusten und ähnliche Zusätze. Die meisten davon bleiben unter 0,02 dB. Der Rest bleibt unter 0,45 dB, vor allem dort, wo Hornresp bekannt anders rechnet.

Die vier Paraflex-Arten haben 28 eigene Fälle: PH1 bis PH4 stimmen auf 0,001 dB überein, mit Dämmstoff in den hinteren Abschnitten auf 0,01 dB.

Das solltest du wissen:

- Bei drei seltenen Bandpässen ist der Vergleich eingeschränkt: Zwei sind nur über die Impedanz geprüft, einer gar nicht, weil die Ausgabe von Hornresp dort selbst nicht plausibel war.
- Traktrix, OS-Waveguide, mehrere Ports und die vereinfachte Paraflex sind nicht mit Hornresp verglichen.
- Dämmstoff in Kammern, Bündelung, Klirr der Luft, Leistungskompression und Raumeinfluss sind Schätzungen.
- 1D passt gut im Bass, solange die Kanäle schmal gegen die Wellenlänge sind. Faltungen und genaue Abstrahlung brauchen eine 3D-Rechnung.

## Mitmachen

Fehler, Ideen, Treiber und Übersetzungen sind willkommen, auf Deutsch oder Englisch. Treiber und Sprachen gehen ohne Programmieren: siehe [CONTRIBUTING.md](CONTRIBUTING.md#deutsch).

| Ordner | Inhalt |
|---|---|
| [`app`](app/README.md) | die App (Flutter) |
| [`core`](core/README.md) | Rechenkern, Befehlszeile `ohd` und MCP-Server (Dart) |
| [`docs`](docs) | Anleitungen auf Deutsch und Englisch |
| [`website`](website/README.md) | die Webseite |

Was sich geändert hat: [CHANGELOG.md](CHANGELOG.md)

## Lizenz

[GPL-3.0](LICENSE). Schriften und Bibliotheken: [fremde Bestandteile](docs/THIRD-PARTY.md).

Teil der Open Speaker Tools. Dieses Projekt ist unabhängig von Hornresp und den genannten Herstellern.
