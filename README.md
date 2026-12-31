# Open Horn Designer

Rechnet Basshörner und Lautsprechergehäuse, bevor du sie baust. Freie App für Windows und Mac, Teil der Open Speaker Tools.

*English: [README.en.md](README.en.md). The app is available in English and German.*

![Entwurfsseite mit Pegelkurve](docs/bilder/entwurf.png)

## Was die App kann

- 20 Bauformen: geschlossen, Bassreflex, Passivmembran, Bandpässe, Transmission Line, Basshorn, Tapped Horn, Compound Horn, Paraflex
- Pegel, Maximalpegel, Impedanz, Auslenkung, Luftgeschwindigkeit, Gruppenlaufzeit und mehr
- Filter, passive Weiche, Dämmstoff, mehrere Treiber und Boxen
- Maße automatisch optimieren und Entwürfe vergleichen
- Oberfläche auf Deutsch und Englisch, [weitere Sprachen](docs/SPRACHEN.md) lassen sich ergänzen
- Treiberdatenbank mit Datenblattwerten und Quelle
- Hornresp-Dateien lesen und schreiben, Export als FRD, ZMA, CSV und AKABAK-Skript

**Stand: Vorschau, Version 0.1.** Alle Ergebnisse sind gerechnet (1D), nicht gemessen. 42 gespeicherte Rechnungen aus Hornresp werden bei jedem Test verglichen.

## Benutzen

Laden und Installieren: [Anleitung](docs/ANLEITUNG.md). Fertige Pakete liegen unter [Releases](https://github.com/mlh-audio/open-horn-designer/releases).

## Mitmachen

- Sprache ergänzen: [docs/SPRACHEN.md](docs/SPRACHEN.md), ohne Programmieren
- Treiber ergänzen: [docs/TREIBER.md](docs/TREIBER.md)
- Fehler und Wünsche: [Issues](https://github.com/mlh-audio/open-horn-designer/issues)

## Aufbau

| Ordner | Inhalt |
|---|---|
| [`app`](app/README.md) | die Oberfläche (Flutter) |
| [`kern`](kern/README.md) | Rechenkern, Befehlszeile `ohd` und MCP-Server (Dart) |
| `docs` | Anleitung (deutsch und englisch), Sprachen und Treiber ergänzen, fremde Bestandteile |

Selbst bauen: siehe [app/README.md](app/README.md).

## Lizenz

GPL-3.0, siehe [LICENSE](LICENSE). Schriften und Bibliotheken: [docs/FREMDE-BESTANDTEILE.md](docs/FREMDE-BESTANDTEILE.md).

Dieses Projekt ist unabhängig von Hornresp und den genannten Herstellern.
