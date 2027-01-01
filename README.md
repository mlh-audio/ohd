<div align="center">

### [Website: mlh-audio.github.io/open-horn-designer](https://mlh-audio.github.io/open-horn-designer/)

<img src="docs/images/logo.svg" width="96" alt="">

# Open Horn Designer

**Design bass horns and speaker enclosures before you build them.**

Bass horns, tapped horns, Paraflex and subwoofers. A free Hornresp alternative for Mac and Windows.

**English** | [Deutsch](README.de.md)

[![Tests](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml/badge.svg?branch=main)](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-5A93E0)](LICENSE)
![Windows and Mac](https://img.shields.io/badge/for-Windows%20%7C%20Mac-5A93E0)

[Download](#download) · [Manual](docs/en/manual.md) · [Command line and AI](docs/en/automation.md) · [Contributing](CONTRIBUTING.md)

</div>

![Design page with a bass horn and its SPL curve](docs/images/en/design.png)

- **20 enclosure types:** sealed, bass reflex, passive radiator, bandpass, transmission line, bass horn, tapped horn, compound horn, Paraflex and more
- **1975 drivers** from 33 manufacturers such as 18 Sound, B&C, Celestion, Dayton Audio, FaitalPRO, RCF, SB Acoustics and Scan-Speak, ready to use
- **Checked against Hornresp:** 109 stored comparisons run with every test
- **A million variants in seconds** on the command line
- **Works with AI:** a built-in MCP server lets Claude and other assistants calculate boxes for you
- Free, open source, runs offline, in English and German

> **Preview, version 0.1.** All results are calculated (1D), not measured. Measure the finished box before you run it at full power.

## Download

From the [Releases](https://github.com/mlh-audio/open-horn-designer/releases) page:

- **Windows (64 bit):** `open-horn-designer-setup.exe`, open it and follow the installer
- **Mac (macOS 12 or later):** `open-horn-designer.dmg`, open it and drag the app into “Applications”

You can also [build the app yourself](app/README.md).

The app is not registered with Microsoft or Apple yet, so both systems show a warning at the first start. The [manual](docs/en/manual.md#installing) shows what to click.

Then: choose an enclosure type, pick a driver, move the sliders. The curve follows right away.

## What it does

### Design

Set the dimensions and see SPL, maximum SPL, impedance, excursion, air velocity, group delay and more. Add filters, a passive crossover, damping material, or several drivers and boxes. Notes tell you when something gets critical, for example when the air in the port gets too fast.

### Optimize

![Optimize dialog with five proposals next to the current design](docs/images/en/optimize.png)

Enter what the box has to do: operating range, volume, level, ripple, air velocity. The app finds several proposals that meet all of it, from the loudest to the smallest. If it is not possible, it tells you which requirement you would have to relax.

### Compare

![Three designs in one chart](docs/images/en/compare.png)

Overlay your designs, or load a measurement from REW on top of the calculation.

### Drivers

![Driver database with datasheet values](docs/images/en/drivers.png)

| Manufacturer | Drivers | Manufacturer | Drivers | Manufacturer | Drivers |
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

Each driver has its datasheet values and their source, and what the manufacturer offers it for: hi-fi (687), PA (1288), car audio (161) or instruments (87). Some drivers belong to more than one. Turn off what you do not need, and the automatic search skips it. **The database keeps growing.** You can add your own drivers in the app or [contribute them for everyone](docs/en/drivers.md).

### Exchange files

Reads and writes Hornresp files. Exports SPL (FRD) and impedance (ZMA) for VituixCAD and REW, curves as CSV, and an AKABAK script.

### Paraflex

The four Paraflex layouts PH1 to PH4 are built in as in Hornresp, with every segment and length, all three Hornresp flares and damping material in every segment. There is also a simplified Paraflex for a first idea.

The name and the designs come from Matthew Morgan J. and the [High Order Quarterwave Society](https://github.com/High-Order-Quarterwave-Society). Their building plans are not part of this project.

## Looking for Hornresp on a Mac?

Hornresp is Windows software, there is no Mac version. Open Horn Designer is an independent alternative that runs directly on macOS, without Windows. It opens your Hornresp export files and writes them too.

## A million variants in seconds

The app uses the same engine as the command line tool `ohd`. This search tries a million bass reflex boxes for one 18-inch driver and keeps those with little ripple and quiet ports:

![Terminal with the search and its result after 17 seconds](docs/images/terminal.png)

Time for 1,000,000 random variants with 170 frequencies each, measured on a cloud computer with 4 cores (Intel Xeon, 2.3 GHz):

| Enclosure | Time |
|---|---|
| Sealed | about 15 s |
| Bass reflex | about 25 s |
| Bass horn | about 25 s |

The time depends on your computer and on the number of dimensions you vary.

## Automate it

### Command line

```sh
# Find 18-inch drivers with high power handling and long excursion
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"

# Create a 180 litre bass reflex box tuned to 35 Hz and calculate it
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image

# Try every 18-inch driver in 7 volumes and 18 tunings, loudest first
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

Add `--json` for output that scripts can read. Help and messages are also available in German. More in the [guide](docs/en/automation.md).

### Claude and other AI assistants

`ohd` is also an [MCP](https://modelcontextprotocol.io) server with 24 tools. It runs on your computer and opens no network port. In Claude Code, one line sets it up:

```sh
claude mcp add ohd -- /path/to/ohd mcp
```

Then just ask:

> Which 12-inch driver goes lowest in an 80 litre bass reflex box and still reaches 115 dB?

Setup for Claude Desktop and all commands: [Command line and AI](docs/en/automation.md).

## How accurate is it?

The engine was validated against [Hornresp](http://www.hornresp.net/), the well-known horn simulator by David McBean. **This compares one simulation with another, not with measurements.** More comparisons will follow.

| Compared with Hornresp | Largest difference |
|---|---|
| Horns, sealed, bass reflex, passive radiator, Paraflex | 0.05 dB |
| Most bandpasses, damping material in the horn | 0.1 dB |
| 6th order series and 8th order parallel bandpass | 0.35 dB, at one narrow resonance above 490 Hz |

These are 42 reference cases. Another 67 cover filters, crossover, lossy voice coil and similar extras. Most of those stay within 0.02 dB. The rest stay within 0.45 dB, mainly where Hornresp is known to calculate differently.

The four Paraflex layouts have 28 cases of their own: PH1 to PH4 agree within 0.001 dB, and within 0.01 dB with damping material in the rear segments.

What you should know:

- For three rare bandpass types the comparison is limited: two were checked by impedance only, one not at all, because the Hornresp output itself was not plausible there.
- Traktrix and OS waveguide shapes, multiple ports and the simplified Paraflex have not been compared with Hornresp.
- Damping in chambers, directivity, air distortion, power compression and room influence are estimates.
- 1D works well for bass as long as the ducts are narrow compared with the wavelength. Folds and detailed radiation need a 3D calculation.

## Contributing

Bugs, ideas, drivers and translations are welcome, in English or German. Drivers and languages need no programming: see [CONTRIBUTING.md](CONTRIBUTING.md).

| Folder | Contents |
|---|---|
| [`app`](app/README.md) | the app (Flutter) |
| [`core`](core/README.md) | calculation engine, command line tool `ohd` and MCP server (Dart) |
| [`docs`](docs) | manuals in English and German |
| [`website`](website/README.md) | the website |

What changed: [CHANGELOG.md](CHANGELOG.md)

## License

[GPL-3.0](LICENSE). Fonts and libraries: [third-party components](docs/THIRD-PARTY.md).

Part of the Open Speaker Tools. This project is independent of Hornresp and the manufacturers mentioned.
