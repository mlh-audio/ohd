# Open Horn Designer

*Deutsch: [README.md](README.md)*

Calculates bass horns and loudspeaker enclosures before you build them. A free app for Windows and Mac in English and German, part of the Open Speaker Tools.

![Design page with SPL curve](docs/images/design.png)

## What the app can do

- 20 enclosure types: sealed, bass reflex, passive radiator, bandpass, transmission line, bass horn, tapped horn, compound horn, Paraflex
- SPL, maximum SPL, impedance, excursion, air velocity, group delay and more
- Filters, passive crossover, damping material, multiple drivers and boxes
- Optimize dimensions automatically and compare designs
- Driver database with datasheet values and their source
- Read and write Hornresp files, export as FRD, ZMA, CSV and AKABAK script

**Status: preview, version 0.1.** All results are calculated (1D), not measured. Every test run compares them with 42 stored Hornresp calculations.

## Using it

Download and installation: [manual](docs/MANUAL.md). Finished packages are under [Releases](https://github.com/mlh-audio/open-horn-designer/releases).

## Contributing

- Add a language: [docs/SPRACHEN.md](docs/SPRACHEN.md#adding-a-language), no programming needed
- Add drivers: [docs/TREIBER.md](docs/TREIBER.md) (German)
- Bugs and ideas: [Issues](https://github.com/mlh-audio/open-horn-designer/issues), in English or German

## Structure

| Folder | Contents |
|---|---|
| [`app`](app/README.md) | the user interface (Flutter) |
| [`kern`](kern/README.md) | calculation engine, command line tool `ohd` and MCP server (Dart), in German for now |
| `docs` | manual, adding languages and drivers, third-party components |

Build it yourself: see [app/README.md](app/README.md) (German).

## License

GPL-3.0, see [LICENSE](LICENSE). Fonts and libraries: [docs/FREMDE-BESTANDTEILE.md](docs/FREMDE-BESTANDTEILE.md).

This project is independent of Hornresp and the manufacturers mentioned.
