# Calculation engine, commands and MCP server

Everything is written in Dart. The app uses the same engine. All results are **simulated** (1D), driver values are datasheet values. Nothing is measured. File names and comments in the source code are German.

## Using it

Commands, examples and setup in Claude: [Command line and AI](../docs/en/automation.md) ([Deutsch](../docs/de/automatisierung.md)).

Help and messages are English or German (`--lang de`, `OHD_LANG`). Command and field names are always English.

Build it once (Dart SDK 3.8 or later, also part of Flutter):

    dart pub get
    dart compile exe bin/ohd.dart -o ohd      # on Windows: -o ohd.exe

**Driver database:** inside the project folder `ohd` finds the database of the app by itself. Otherwise put `treiberdatenbank.json` next to the program or name its location in `OHD_DRIVERS`.

**Your data** is stored in `OpenHornDesigner` in your home folder, `OHD_DATA` changes that.

## Structure

- `lib/horn_kern.dart`: the engine. Pure Dart without file access.
- `lib/befehle.dart`: commands, command line, MCP server, files, charts (`lib/src/io/`).
- `lib/src/tabellen.dart`: all types, fields and limits. `lib/src/io/befehlstabelle.dart`: all commands.
- `lib/src/io/sprachtexte.dart`: translated texts, generated from [`app/assets/sprachen`](../app/assets/sprachen) with `dart run werkzeug/sprachen_erzeugen.dart`. Run it after every change to a text of the engine or to a language file.

The file format is called `hornlab-entwurf/1`, after the earlier Python version of the engine. `load-project` and `save-to-project` work with a shared project file for further Open Speaker Tools that are not published yet.

## Testing

`dart test` checks the engine, the commands and two sets of Hornresp curves (42 and 67 cases), plus 28 Paraflex cases (`test/hornresp_paraflex.json`). `dart run pruefung/golden.dart test/golden` shows the difference for each case. `python pruefung/filter_scipy.py` compares the filters with scipy.

During development, 22,000 random designs of all types were also compared with the independent Python version. The SPL differed by at most 0.0000002 dB. That version is not part of this repository, its results for one example per type are in `test/beispiele`.

## Limits

- Project files with a waveguide: the air volume of the waveguide is missing here. `load-project` reports this as an error instead of using a wrong net volume.
- The AKABAK script has not been checked in AKABAK itself.
- Hornresp rounds when it reads files: filter frequencies to whole hertz, crossover values to one decimal. It always calculates bandpasses with QL 7, so this program reads and writes QL 7 there.
- In Hornresp, Path Length is the distance between the openings (`env.abst`). The extra path to the listener (`env.weg`) does not fit into a Hornresp file.
- The damping layer on the rear wall is a separate material model. Hornresp calculates it more coarsely, above 100 Hz the curves differ.
- The lossy voice coil was derived from Hornresp curves. The model with `leb`, `ke`, `rss` is more accurate.
- Directivity, air distortion, power compression and room gain are rough guides.
