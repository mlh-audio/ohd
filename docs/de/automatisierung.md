# Befehlszeile und KI

[English](../en/automation.md) | **Deutsch**

Das Programm `ohd` rechnet ohne die App: im Terminal, in Skripten oder als Werkzeug für KI-Assistenten wie Claude. Es benutzt denselben Rechenkern wie die App. Alle Ergebnisse sind **gerechnet (1D), nicht gemessen**.

## Installieren

`ohd-windows.zip` oder `ohd-mac.zip` unter [Releases](https://github.com/mlh-audio/open-horn-designer/releases) laden und auspacken. Die Treiberdatenbank `treiberdatenbank.json` muss neben dem Programm liegen bleiben.

Das Mac-Paket von `ohd` ist für Intel gebaut. Auf einem Mac mit Apple-Chip braucht es Rosetta 2 von Apple. Meldet das Terminal „Bad CPU type in executable“, fehlt es noch: `softwareupdate --install-rosetta` richtet es ein. Ohne Rosetta läuft `ohd`, wenn du es selbst baust. Die App läuft auf beiden Arten direkt.

Windows und macOS warnen beim ersten Start wie bei der App. Was dann zu tun ist, steht in der [Anleitung](anleitung.md#installieren).

Selbst bauen geht auch, siehe [core/README.md](../../core/README.md).

In den Beispielen heißt das Programm `ohd`. Liegt es nicht im Suchpfad, schreib in seinem Ordner `./ohd` (Mac) oder `.\ohd.exe` (Windows). Unter Windows gehört jeder Befehl in eine Zeile.

## Beispiele

**Treiber finden:** 18 Zoll, mindestens 1200 W AES, mindestens 12 mm Xmax.

```sh
ohd treiber-suchen --zoll 18 --regeln "aes_w>=1200" "xmax_mm>=12"
```

**Box anlegen und rechnen:** Bassreflex, 180 Liter, auf 35 Hz abgestimmt. `--bild` zeichnet die Kurven zusätzlich als PNG.

```sh
ohd entwurf-neu br "B&C 18DS115" sub18 --setze br.vb=180 --setze br.fb=35
ohd rechnen sub18 --bild
```

**Eine Million Varianten probieren:** zufällige Werte für Volumen, Portdurchmesser und Abstimmung. Übrig bleiben nur Boxen mit höchstens 3 dB Welligkeit und 20 m/s im Port, die tiefste zuerst.

```sh
ohd varianten sub18 --raster br.vb=100,250 --raster br.d=10,30 --raster br.fb=25,50 --zufall 1000000 --regeln "welligkeit_db<=3" "v_max_ms<=20" --anzahl 5 --no-speichern
```

`--no-speichern` lässt die CSV-Datei mit allen Varianten weg. Mehr als eine Million geht nicht auf einmal. Was sich nicht bauen lässt, zum Beispiel weil der Port zu lang würde, zählt unter `nicht_baubar`.

**Passende Treiber finden:** welcher 12-Zöller spielt in höchstens 80 Litern Bassreflex am tiefsten und schafft noch 112 dB? `treiber-finden` passt die Maße an jeden Treiber einzeln an und rechnet hunderte Varianten je Treiber. Der beste Entwurf liegt danach unter dem Namen `fund`.

```sh
ohd treiber-finden --typ br --ziel tief --volumen-max 80 --spl-min 112 --zoll 12 --name fund
```

`--ziel` ist `tief`, `laut` oder `glatt`. Ohne `--spl-min` gewinnen bei `tief` oft kleine, leise Treiber. Mit `--entwurf sub18` statt `--typ` beginnt die Suche bei den Maßen und der Endstufe dieses Entwurfs. Filter und Weiche rechnen nicht mit.

**Treiber mit festen Maßen vergleichen:** jeder 18-Zöller in 7 Volumen und 18 Abstimmungen, lauteste zuerst.

```sh
ohd varianten sub18 --zoll 18 --raster br.vb=100:250:25 --raster br.fb=28:45:1 --regeln "welligkeit_db<=4" --sortieren=-max_spl_db
```

**Nur HiFi, PA, Car-HiFi oder Instrumente:** `--bereich` (`hifi`, `pa`, `car`, `instrumente`) gilt für diese eine Suche, `treiberauswahl` dauerhaft und auch für die App. Abschalten lassen sich diese Bereiche, Hersteller und einzelne Treiber. Ein Treiber mit mehreren Bereichen bleibt dabei, solange einer davon an ist.

```sh
ohd varianten sub18 --bereich hifi --zoll 12 --raster br.vb=40:120:10
ohd treiberauswahl --bereich hifi --aus "Dayton Audio" --an "B&C 12NDL88ND"
ohd treiberauswahl --aus car instrumente
ohd treiberauswahl --zuruecksetzen
```

Ohne Angaben zeigt `treiberauswahl` den Stand. Mit `--bereich alle` sucht ein Befehl auch in abgeschalteten Treibern. Treiber, die du bei `varianten` oder `treiber-finden` mit `--treiber` nennst, rechnet er immer.

**Exportieren:** Pegel für VituixCAD oder REW und eine Hornresp-Datei.

```sh
ohd exportieren sub18 frd
ohd hornresp-schreiben sub18
```

Mit `--json` gibt jeder Befehl das Ergebnis für Skripte lesbar aus. `ohd BEFEHL --help` zeigt alle Angaben. Deine Daten liegen im Ordner `OpenHornDesigner` in deinem Benutzerordner, änderbar mit der Variable `OHD_DATEN`.

## In Claude einrichten

`ohd mcp` startet einen Server für das [Model Context Protocol](https://modelcontextprotocol.io) (MCP). Er läuft nur auf deinem Rechner und öffnet keinen Netzwerkanschluss. Der KI-Assistent selbst kann deine Fragen und die Ergebnisse an seinen Anbieter schicken.

**Claude Code:**

```sh
claude mcp add ohd -- /pfad/zu/ohd mcp
```

**Claude Desktop:**

1. In den Einstellungen „Developer“ (Entwickler) öffnen und auf „Edit Config“ (Konfiguration bearbeiten) klicken.
2. Den Server mit dem vollen Pfad zum Programm eintragen:

```json
{
  "mcpServers": {
    "ohd": {
      "command": "/pfad/zu/ohd",
      "args": ["mcp"]
    }
  }
}
```

Unter Windows sieht der Pfad so aus: `"C:\\Tools\\ohd\\ohd.exe"`, mit doppelten Schrägstrichen. Stehen in der Datei schon Einträge, ergänze nur den Teil `ohd`.

3. Claude Desktop ganz beenden und neu öffnen.

Andere Programme, die lokale MCP-Server können, brauchen dieselben zwei Angaben: den Pfad zu `ohd` und die Angabe `mcp`.

**Fragen zum Ausprobieren:**

- Welcher 12-Zöller spielt in 80 Litern Bassreflex am tiefsten und schafft noch 115 dB?
- Entwirf ein Basshorn für den Beyma 15LEX1600ND, das bis 40 Hz spielt, und zeig mir die Kurve.
- Lies diese Hornresp-Datei und mach die Box 20 Prozent kleiner. Was verliere ich?

## Befehle

| Befehl | Was er tut |
|---|---|
| `typen` | Bauformen mit allen Feldern, Einheiten und Grenzen |
| `treiber-suchen`, `treiber-zeigen` | Treiberdatenbank durchsuchen, einen Treiber zeigen |
| `treiberauswahl` | Bereiche (HiFi, PA, Car-HiFi, Instrumente), Hersteller oder einzelne Treiber für die Suche an- und abschalten |
| `entwurf-neu`, `entwurf-aendern`, `entwuerfe` | Entwürfe anlegen, ändern, auflisten |
| `rechnen` | einen Entwurf rechnen |
| `vergleichen` | 2 bis 6 Entwürfe nebeneinander |
| `treiber-finden` | passende Treiber für Bauform und Ziel, mit angepassten Maßen |
| `varianten` | viele Varianten auf einmal, bis 1.000.000 |
| `auslegen` | Startmaße aus Lehrbuchformeln |
| `groesse-aendern` | die ganze Box größer oder kleiner machen |
| `auswerten` | weitere Kurven: Wirkungsgrad, Leistung, Bündelung, Kompression, Impuls und andere |
| `exportieren` | CSV, FRD, ZMA oder ein Entwurf für die App |
| `hornresp-lesen`, `hornresp-schreiben` | Hornresp-Dateien lesen und schreiben |
| `akabak-schreiben` | AKABAK-Skript schreiben |
| `projekt-laden`, `projekt-eintragen` | gemeinsame Projektdatei mit weiteren Open Speaker Tools, die noch nicht veröffentlicht sind |
| `pruefen` | Rechenkern gegen Hornresp prüfen, nur im Ordner mit dem Quellcode |
| `entwurfsformat`, `befehle` | Dateiformat und Befehlsliste für Programme |
| `mcp` | MCP-Server starten |

Alle außer `mcp` gibt es auch als MCP-Werkzeug, dort mit `_` statt `-`.
