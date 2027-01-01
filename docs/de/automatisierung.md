# Befehlszeile und KI

[English](../en/automation.md) | **Deutsch**

Das Programm `ohd` rechnet ohne die App: im Terminal, in Skripten oder als Werkzeug für KI-Assistenten wie Claude oder ein Modell auf deinem eigenen Rechner. Es benutzt denselben Rechenkern wie die App. Alle Ergebnisse sind **gerechnet (1D), nicht gemessen**.

Befehle, Angaben und die Feldnamen der Ausgabe sind überall englisch, damit Skripte in jeder Sprache laufen. Hilfe, Hinweise und Fehlermeldungen kommen mit `--lang de` auf Deutsch. Dauerhaft geht das mit der Umgebungsvariable `OHD_LANG`:

```sh
echo "export OHD_LANG=de" >> ~/.zshrc   # Mac, danach ein neues Terminal öffnen
setx OHD_LANG de                            # Windows, danach ein neues Fenster öffnen
```

## Installieren

**Mac:**

1. [ohd-mac.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-mac.zip) laden und mit Doppelklick auspacken. Den Ordner `ohd` in deinen Benutzerordner ziehen, im Finder der mit dem Haus.
2. Das Terminal öffnen und `~/ohd/ohd types` eingeben. Beim ersten Mal blockiert macOS das Programm. Schließ die Meldung, aber nicht mit „In den Papierkorb legen“.
3. Systemeinstellungen öffnen, „Datenschutz & Sicherheit“ wählen, nach unten scrollen und „Dennoch öffnen“ klicken.
4. Den Befehl noch einmal eingeben und bestätigen. Erscheint die Liste der Bauformen, ist alles bereit.

**Windows:**

1. [ohd-windows.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-windows.zip) laden und mit Rechtsklick „Alle extrahieren“. Den Ordner `ohd`, in dem `ohd.exe` liegt, in deinen Benutzerordner ziehen, also nach `C:\Users\DEINNAME`.
2. PowerShell öffnen und `& "$HOME\ohd\ohd.exe" types` eingeben. Erscheint die Liste der Bauformen, ist alles bereit.

**Linux (64-Bit-PC):**

1. [ohd-linux.tar.gz](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-linux.tar.gz) laden und im Ordner mit dem Download `tar xzf ohd-linux.tar.gz -C ~` eingeben. Das legt den Ordner `ohd` in deinem Benutzerordner an.
2. `~/ohd/ohd types` eingeben. Erscheint die Liste der Bauformen, ist alles bereit.

Die Treiberdatenbank `treiberdatenbank.json` muss neben dem Programm liegen bleiben. Ein anderer Ordner geht auch, dann passt du die Pfade unten an.

Das Mac-Paket von `ohd` ist für Intel gebaut. Auf einem Mac mit Apple-Chip braucht es Rosetta 2 von Apple. Meldet das Terminal „Bad CPU type in executable“, fehlt es noch: `softwareupdate --install-rosetta` richtet es ein. Ohne Rosetta läuft `ohd`, wenn du es selbst baust. Die App läuft auf beiden Arten direkt.

Selbst bauen geht auch, siehe [core/README.md](../../core/README.md).

In den Beispielen heißt das Programm `ohd`. Liegt es nicht im Suchpfad, schreib in seinem Ordner `./ohd` (Mac und Linux) oder `.\ohd.exe` (Windows). Unter Windows gehört jeder Befehl in eine Zeile.

## Beispiele

**Treiber finden:** 18 Zoll, mindestens 1200 W AES, mindestens 12 mm Xmax.

```sh
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"
```

**Box anlegen und rechnen:** Bassreflex, 180 Liter, auf 35 Hz abgestimmt. `--image` zeichnet die Kurven zusätzlich als PNG.

```sh
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image
```

**Die beste Box zu einem Treiber:** Bauform und Treiber bleiben, die Maße werden gesucht. Im Beispiel von 35 bis 100 Hz in höchstens 200 Litern.

```sh
ohd optimize sub18 --from 35 --to 100 --volume-max 200 --name sub18b
```

Das Ergebnis enthält mehrere Vorschläge und unter `levers`, was eine lockerere Vorgabe bringt. Geht es nicht, steht unter `ways_out`, welche Änderung hilft.

**Den besten Treiber zu einer Box:** passt die Maße an jeden 12-Zöller einzeln an.

```sh
ohd find-drivers --type br --inch 12 --goal low --from 45 --to 120 --volume-max 80 --spl-min 115
```

**Den besten Treiber zu einem fertigen Plan:** Die Maße bleiben, nur der Treiber wechselt. `--amplifier-w` ist die Leistung je Treiber.

```sh
ohd find-drivers --design sub18 --keep-dimensions --inch 18 --driver-rules "depth_mm<=220" --amplifier-w 1000 --from 35 --to 100
```

**Eine Million Varianten probieren:** zufällige Werte für Volumen, Portdurchmesser und Abstimmung. Übrig bleiben nur Boxen mit höchstens 3 dB Welligkeit und 20 m/s im Port, die tiefste zuerst.

```sh
ohd variants sub18 --grid br.vb=100,250 --grid br.d=10,30 --grid br.fb=25,50 --random 1000000 --rules "ripple_db<=3" "v_max_ms<=20" --limit 5 --no-save
```

`--no-save` lässt die CSV-Datei mit allen Varianten weg. Mehr als eine Million geht nicht auf einmal. Was sich nicht bauen lässt, zum Beispiel weil der Port zu lang würde, zählt unter `not_buildable`.

**Treiber vergleichen:** jeder 18-Zöller in 7 Volumen und 18 Abstimmungen, lauteste zuerst.

```sh
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

**Nur HiFi, PA, Car-HiFi oder Instrumente:** `--use` (`hifi`, `pa`, `car`, `instruments`) gilt für diese eine Suche, `driver-selection` dauerhaft und auch für die App. Abschalten lassen sich diese Bereiche, Hersteller und einzelne Treiber. Ein Treiber mit mehreren Bereichen bleibt dabei, solange einer davon an ist.

```sh
ohd variants sub18 --use hifi --inch 12 --grid br.vb=40:120:10
ohd driver-selection --use hifi --off "Dayton Audio" --on "B&C 12NDL88ND"
ohd driver-selection --off car instruments
ohd driver-selection --reset
```

Ohne Angaben zeigt `driver-selection` den Stand. Mit `--use all` sucht ein Befehl auch in abgeschalteten Treibern. Treiber, die du bei `variants` mit `--drivers` nennst, rechnet er immer.

**Nur deine Favoriten:** `favorite-drivers` zeigt und ändert dieselbe Liste wie die Sterne in der App. Mit `--favorites` suchen `search-drivers`, `find-drivers` und `variants` nur darin, auch in abgeschalteten und in deinen eigenen Treibern.

```sh
ohd favorite-drivers --add "B&C 12NDL88ND" "Lavoce WAF122.50"
ohd find-drivers --type br --favorites --volume-max 80 --goal low --spl-min 110
```

**Exportieren:** Pegel für VituixCAD oder REW und eine Hornresp-Datei.

```sh
ohd export sub18 frd
ohd export-hornresp sub18
```

Mit `--json` gibt jeder Befehl das Ergebnis für Skripte lesbar aus. `ohd COMMAND --help` zeigt alle Angaben. Deine Daten liegen im Ordner `OpenHornDesigner` in deinem Benutzerordner, änderbar mit der Variable `OHD_DATA`.

## In Claude einrichten

`ohd mcp` startet einen Server für das [Model Context Protocol](https://modelcontextprotocol.io) (MCP). Er läuft nur auf deinem Rechner und öffnet keinen Netzwerkanschluss. Der KI-Assistent selbst kann deine Fragen und die Ergebnisse an seinen Anbieter schicken.

Zuerst `ohd` [installieren](#installieren) und einmal starten.

**Claude Code:** Diesen Befehl im Terminal eingeben, nicht in einem laufenden Gespräch.

Mac und Linux:

```sh
claude mcp add --scope user ohd -- ~/ohd/ohd mcp
```

Windows, in PowerShell:

```powershell
claude mcp add --scope user ohd -- "$HOME\ohd\ohd.exe" mcp
```

`--scope user` sorgt dafür, dass `ohd` in jedem Ordner da ist und nicht nur in dem, in dem du den Befehl eingibst. Starte danach Claude Code neu. Mit `/mcp` siehst du, ob `ohd` verbunden ist.

**Claude Desktop:**

1. In den Einstellungen „Developer“ (Entwickler) öffnen und auf „Edit Config“ (Konfiguration bearbeiten) klicken.
2. Die Datei `claude_desktop_config.json` in einem Texteditor öffnen und das hier eintragen, mit deinem Benutzernamen statt `DEINNAME`:

```json
{
  "mcpServers": {
    "ohd": {
      "command": "/Users/DEINNAME/ohd/ohd",
      "args": ["mcp"]
    }
  }
}
```

Unter Linux heißt der Pfad `/home/DEINNAME/ohd/ohd`, unter Windows `"C:\\Users\\DEINNAME\\ohd\\ohd.exe"`, mit doppelten Schrägstrichen. Stehen in der Datei schon Einträge, ergänze nur den Teil `ohd`.

3. Claude Desktop ganz beenden und neu öffnen. Beim ersten Mal fragt Claude, ob es die Werkzeuge von `ohd` benutzen darf.

Klappt es nicht, prüf zuerst, ob `ohd` im Terminal startet. Wenn ja, stimmt meist der Pfad nicht.

## Mit einer KI auf deinem Rechner

`ohd` geht auch mit Programmen, die ein Sprachmodell direkt auf deinem Rechner laufen lassen. Dann bleiben auch deine Fragen dort. Diese beiden können laut ihrer Anleitung lokale MCP-Server starten. Mit `ohd` ausprobiert haben wir sie noch nicht, schreib uns gern, wie es läuft.

**[Jan](https://docs.jan.ai/desktop/integrations/mcp-servers)** (quelloffen, für Mac, Windows und Linux):

1. „Settings“, dann „MCP Servers“ öffnen und auf „+ Add MCP Server“ klicken.
2. Bei „Transport“ STDIO wählen, bei „Command“ den vollen Pfad zu `ohd` eintragen und bei „Args“ `mcp`.
3. Den Server einschalten. Dauert eine Suche länger als 30 Sekunden, stell „Tool call timeout“ höher.

**[LM Studio](https://lmstudio.ai/docs/app/mcp)** (kostenlos, ab Version 0.3.17, für Mac, Windows und Linux): Rechts den Reiter „Program“ öffnen, „Install“ und „Edit mcp.json“ wählen und denselben Eintrag wie oben bei Claude Desktop einsetzen.

Nimm ein Modell, das Werkzeuge benutzen kann („tool use“), und stell eine Kontextlänge von 16.000 Tokens oder mehr ein, denn schon die Beschreibungen der 25 Werkzeuge brauchen mehrere Tausend. Kleine Modelle wählen öfter das falsche Werkzeug oder geben Ergebnisse falsch wieder. Prüf wichtige Zahlen dann mit `ohd simulate` oder in der App.

Andere Programme, die lokale MCP-Server können, brauchen dieselben zwei Angaben: den Pfad zu `ohd` und die Angabe `mcp`.

**Fragen zum Ausprobieren:**

- Welcher 12-Zöller spielt in 80 Litern Bassreflex am tiefsten und schafft noch 115 dB?
- Entwirf ein Basshorn für den Beyma 15LEX1600ND, das bis 40 Hz spielt, und zeig mir die Kurve.
- Lies diese Hornresp-Datei und mach die Box 20 Prozent kleiner. Was verliere ich?

## Befehle

| Befehl | Was er tut |
|---|---|
| `types` | Bauformen mit allen Feldern, Einheiten und Grenzen |
| `search-drivers`, `show-driver` | Treiberdatenbank durchsuchen, einen Treiber zeigen |
| `favorite-drivers` | Lieblingstreiber zeigen, hinzufügen und entfernen |
| `driver-selection` | Bereiche (HiFi, PA, Car-HiFi, Instrumente), Hersteller oder einzelne Treiber für die Suche an- und abschalten |
| `new-design`, `edit-design`, `list-designs` | Entwürfe anlegen, ändern, auflisten |
| `simulate` | einen Entwurf rechnen |
| `compare` | 2 bis 6 Entwürfe nebeneinander |
| `optimize` | Maße zu einem festen Treiber suchen, mehrere Vorschläge |
| `find-drivers` | passende Treiber zu einer Bauform suchen |
| `variants` | viele Varianten auf einmal, bis 1.000.000 |
| `suggest-dimensions` | Startmaße aus Lehrbuchformeln |
| `scale-design` | die ganze Box größer oder kleiner machen |
| `analyze` | weitere Kurven: Wirkungsgrad, Leistung, Bündelung, Kompression, Impuls und andere |
| `export` | CSV, FRD, ZMA oder ein Entwurf für die App |
| `import-hornresp`, `export-hornresp` | Hornresp-Dateien lesen und schreiben |
| `export-akabak` | AKABAK-Skript schreiben |
| `load-project`, `save-to-project` | gemeinsame Projektdatei mit weiteren Open Speaker Tools, die noch nicht veröffentlicht sind |
| `verify` | Rechenkern gegen Hornresp prüfen, nur im Ordner mit dem Quellcode |
| `design-format`, `commands` | Dateiformat und Befehlsliste für Programme |
| `mcp` | MCP-Server starten |

Alle außer `mcp` gibt es auch als MCP-Werkzeug, dort mit `_` statt `-`.

## Wörter in Angaben und Ausgabe

| Wort | Bedeutung |
|---|---|
| `--grid` | Raster: `a,b,c` oder `von:bis:schritt` |
| `--random` | Anzahl zufälliger Varianten zwischen kleinstem und größtem Rasterwert |
| `--rules` | Regeln, die ein Ergebnis erfüllen muss |
| `--sort` | sortieren nach diesem Wert, mit `-` davor größter zuerst |
| `--set` | Werte setzen |
| `--inch`, `--manufacturer` | Größe in Zoll, Hersteller |
| `--limit` | wie viele Ergebnisse gezeigt werden |
| `f3_hz` | untere Grenze (−3 dB) |
| `ripple_db` | Welligkeit zwischen 60 und 150 Hz |
| `max_spl_db` | Maximalpegel |
| `v_max_ms` | höchste Luftgeschwindigkeit im Port, m/s |
| `air_volume_l` | Luftvolumen in Litern |
| `calculated`, `not_buildable`, `matching` | gerechnete, nicht baubare, passende Varianten |
| `limited_by` | was den Maximalpegel begrenzt: `excursion` (Hub), `heat` (Wärme), `amplifier` (Endstufe) |

Die Felder in einem Entwurf, zum Beispiel `br.vb` oder `env.umax`, gehören zum Dateiformat und bleiben gleich. `ohd types --type br --lang de` erklärt jedes. Ein eckiger Port bekommt Breite und Höhe: `--set br.pb=40 --set br.ph=6`. `br.d` allein macht ihn wieder rund.
