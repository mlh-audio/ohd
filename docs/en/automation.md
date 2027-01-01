# Command line and AI

**English** | [Deutsch](../de/automatisierung.md)

The program `ohd` calculates without the app: in the terminal, in scripts, or as a tool for AI assistants such as Claude. It uses the same engine as the app. All results are **calculated (1D), not measured**.

Commands, options and messages are in German for now. This page explains them in English.

## Installing

Download `ohd-windows.zip` or `ohd-mac.zip` from the [Releases](https://github.com/mlh-audio/open-horn-designer/releases) page and unpack it. Keep `treiberdatenbank.json`, the driver database, next to the program.

The Mac package of `ohd` is built for Intel. On a Mac with an Apple chip it needs Rosetta 2 from Apple. If the terminal says “Bad CPU type in executable”, it is still missing: `softwareupdate --install-rosetta` sets it up. If you build `ohd` yourself, it runs without Rosetta. The app runs directly on both kinds of Mac.

Windows and macOS warn at the first start, just like with the app. The [manual](manual.md#installing) shows what to do.

You can also build it yourself, see [core/README.md](../../core/README.md).

In the examples the program is called `ohd`. If it is not in your search path, write `./ohd` (Mac) or `.\ohd.exe` (Windows) inside its folder. On Windows, enter each command on one line.

## Examples

**Find drivers:** 18 inch, at least 1200 W AES, at least 12 mm Xmax.

```sh
ohd treiber-suchen --zoll 18 --regeln "aes_w>=1200" "xmax_mm>=12"
```

**Create and calculate a box:** bass reflex, 180 litres, tuned to 35 Hz. `--bild` also draws the curves as PNG.

```sh
ohd entwurf-neu br "B&C 18DS115" sub18 --setze br.vb=180 --setze br.fb=35
ohd rechnen sub18 --bild
```

**Try a million variants:** random values for volume, port diameter and tuning. Only boxes with at most 3 dB ripple and 20 m/s port velocity remain, the deepest first.

```sh
ohd varianten sub18 --raster br.vb=100,250 --raster br.d=10,30 --raster br.fb=25,50 --zufall 1000000 --regeln "welligkeit_db<=3" "v_max_ms<=20" --anzahl 5 --no-speichern
```

`--no-speichern` skips the CSV file with all variants. One million is the most per call. Combinations that cannot be built, such as a port that would have to be too long, are counted under `nicht_baubar`.

**Find matching drivers:** which 12-inch driver goes lowest in at most 80 litres of bass reflex and still reaches 112 dB? `treiber-finden` fits the dimensions to each driver and calculates hundreds of variants per driver. The best design is saved as `fund`.

```sh
ohd treiber-finden --typ br --ziel tief --volumen-max 80 --spl-min 112 --zoll 12 --name fund
```

`--ziel` is `tief` (low), `laut` (loud) or `glatt` (smooth). Without `--spl-min`, small, quiet drivers often win with `tief`. With `--entwurf sub18` instead of `--typ`, the search starts from the dimensions and amplifier of that design. Filters and crossover are not included.

**Compare drivers in fixed dimensions:** every 18-inch driver in 7 volumes and 18 tunings, loudest first.

```sh
ohd varianten sub18 --zoll 18 --raster br.vb=100:250:25 --raster br.fb=28:45:1 --regeln "welligkeit_db<=4" --sortieren=-max_spl_db
```

**Only hi-fi, PA, car audio or instruments:** `--bereich` (`hifi`, `pa`, `car`, `instrumente`) applies to this one search, `treiberauswahl` permanently and in the app too. You can turn off these uses, manufacturers and single drivers. A driver with more than one use stays in as long as one of them is on.

```sh
ohd varianten sub18 --bereich hifi --zoll 12 --raster br.vb=40:120:10
ohd treiberauswahl --bereich hifi --aus "Dayton Audio" --an "B&C 12NDL88ND"
ohd treiberauswahl --aus car instrumente
ohd treiberauswahl --zuruecksetzen
```

`treiberauswahl` without options shows the current state (`an` = on, `aus` = off). With `--bereich alle` a command also searches drivers that are turned off. Drivers you name with `--treiber` in `varianten` or `treiber-finden` are always calculated.

**Export:** SPL for VituixCAD or REW, and a Hornresp file.

```sh
ohd exportieren sub18 frd
ohd hornresp-schreiben sub18
```

Add `--json` to any command for output that scripts can read. `ohd COMMAND --help` lists all options. Your data is stored in the folder `OpenHornDesigner` in your home folder. The variable `OHD_DATEN` changes that.

## Setting it up in Claude

`ohd mcp` starts a server for the [Model Context Protocol](https://modelcontextprotocol.io) (MCP). It runs only on your computer and opens no network port. The AI assistant itself may send your questions and the results to its provider.

**Claude Code:**

```sh
claude mcp add ohd -- /path/to/ohd mcp
```

**Claude Desktop:**

1. Open the settings, choose “Developer” and click “Edit Config”.
2. Enter the server with the full path to the program:

```json
{
  "mcpServers": {
    "ohd": {
      "command": "/path/to/ohd",
      "args": ["mcp"]
    }
  }
}
```

On Windows the path looks like `"C:\\Tools\\ohd\\ohd.exe"`, with double backslashes. If the file already has entries, add only the `ohd` part.

3. Quit Claude Desktop completely and open it again.

Other programs that support local MCP servers need the same two details: the path to `ohd` and the argument `mcp`.

**Questions to try:**

- Which 12-inch driver goes lowest in an 80 litre bass reflex box and still reaches 115 dB?
- Design a bass horn for the Beyma 15LEX1600ND that plays down to 40 Hz and show me the curve.
- Read this Hornresp file and make the box 20 percent smaller. What do I lose?

## Commands

| Command | What it does |
|---|---|
| `typen` | enclosure types with all fields, units and limits |
| `treiber-suchen`, `treiber-zeigen` | search the driver database, show one driver |
| `treiberauswahl` | turn uses (hi-fi, PA, car audio, instruments), manufacturers or single drivers on and off for searches |
| `entwurf-neu`, `entwurf-aendern`, `entwuerfe` | create, change and list designs |
| `rechnen` | calculate one design |
| `vergleichen` | 2 to 6 designs side by side |
| `treiber-finden` | matching drivers for an enclosure type and goal, with fitted dimensions |
| `varianten` | many variants at once, up to 1,000,000 |
| `auslegen` | starting dimensions from textbook formulas |
| `groesse-aendern` | make the whole box larger or smaller |
| `auswerten` | more curves: efficiency, power, directivity, compression, impulse and others |
| `exportieren` | CSV, FRD, ZMA or a design for the app |
| `hornresp-lesen`, `hornresp-schreiben` | read and write Hornresp files |
| `akabak-schreiben` | write an AKABAK script |
| `projekt-laden`, `projekt-eintragen` | project file shared with further Open Speaker Tools, which are not published yet |
| `pruefen` | check the engine against Hornresp, only inside the source code folder |
| `entwurfsformat`, `befehle` | file format and command list for programs |
| `mcp` | start the MCP server |

All except `mcp` are also available as MCP tools, with `_` instead of `-`.

## Small dictionary

| German | English |
|---|---|
| `raster` | grid: `a,b,c` or `from:to:step` |
| `zufall` | number of random variants between the smallest and largest grid value |
| `regeln` | rules a result must meet |
| `sortieren` | sort by, with `-` in front for largest first |
| `anzahl` | how many results to show |
| `f3_hz` | low end (−3 dB) |
| `welligkeit_db` | ripple between 60 and 150 Hz |
| `max_spl_db` | maximum SPL |
| `v_max_ms` | highest air velocity in the port, m/s |
| `luftvolumen_l` | air volume in litres |
| `gerechnet`, `nicht_baubar`, `passen` | calculated, not buildable, meeting the rules |
