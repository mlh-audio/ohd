<div align="center">

<a href="https://mlh-audio.github.io/open-horn-designer/"><img src="docs/images/en/website.webp" alt="The website of Open Horn Designer: start page, demos of the search and a chat with an AI"></a>

### [See all demos on the website](https://mlh-audio.github.io/open-horn-designer/)

<img src="docs/images/logo.svg" width="96" alt="">

# Open Horn Designer

**Finds matching drivers, optimizes the dimensions and simulates the box before you build it.**

Bass horns, tapped horns, Paraflex and subwoofers. A free Hornresp alternative for Mac, Windows and Linux.

**English** | [Deutsch](README.de.md)

[![Tests](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml/badge.svg?branch=main)](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-5A93E0)](LICENSE)
![Windows, Mac and Linux](https://img.shields.io/badge/for-Windows%20%7C%20Mac%20%7C%20Linux-5A93E0)

[![Download for Mac](https://img.shields.io/badge/Download%20for%20Mac-.dmg-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer.dmg)
[![Download for Windows](https://img.shields.io/badge/Download%20for%20Windows-.exe-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-setup.exe)
[![Download for Linux](https://img.shields.io/badge/Download%20for%20Linux-.AppImage-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-x86_64.AppImage)

[Download](#download) · [Search](#find-the-right-box) · [Ask an AI](#ask-an-ai) · [Features](#what-else-it-does) · [Feedback](#feedback) · [Manual](docs/en/manual.md) · [Command line and AI](docs/en/automation.md) · [Contributing](CONTRIBUTING.md)

</div>

![Design page with a bass horn and its SPL curve](docs/images/en/design.png)

- **Finds the box for you:** enter what it has to do, get several buildable proposals
- **20 enclosure types:** sealed, bass reflex, passive radiator, bandpass, transmission line, bass horn, tapped horn, compound horn, Paraflex and more
- **1975 drivers** from 33 manufacturers such as 18 Sound, B&C, Celestion, Dayton Audio, FaitalPRO, RCF, SB Acoustics and Scan-Speak, ready to use
- **Validated against Hornresp:** [the same boxes calculated in both programs and compared](#how-accurate-is-it)
- **A million variants in seconds** on the command line
- **Works with AI:** a built-in MCP server lets Claude and other assistants search, optimize and compare boxes for you, [see it in action](#ask-an-ai)
- Free, open source, runs offline, in English and German

> **Preview, version 0.1:** the app is still a work in progress, and [your feedback](#feedback) is very welcome.
>
> Do you like the project? A ⭐ at the top right of this page helps others find it.

## Download

- **Mac (macOS 12 or later, Intel and Apple chips):** download [open-horn-designer.dmg](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer.dmg), open it and drag the app into “Applications”
- **Windows (64 bit):** download [open-horn-designer-setup.exe](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-setup.exe), open it and follow the installer
- **Linux (64-bit PC):** download [open-horn-designer-x86_64.AppImage](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-x86_64.AppImage), right-click it, choose “Properties” and turn on “Executable as Program” (or run `chmod +x`), then open it. No installation needed

### You will see a warning at the first start

Mac and Windows warn about programs whose developer they do not know. Registering as a developer costs money, and this project is free. The message does not mean that anything harmful was found. Still, only download the app from this page. After the first start it opens normally; after an update the warning can come back.

<details>
<summary><b>Mac: how to open the app</b></summary>

<img src="docs/images/warning-mac.png" width="220" alt="Mac message: “Open Horn Designer” can’t be opened because Apple cannot check it">

1. Click “OK” or “Done”, not “Move to Trash”. The message looks a little different depending on your macOS version.
2. Open System Settings, choose “Privacy & Security” and scroll down.
3. Click “Open Anyway” and confirm.

</details>

<details>
<summary><b>Windows: how to open the app</b></summary>

<img src="docs/images/warning-windows-1.png" width="300" alt="Windows message: Windows protected your PC, with the link More info"> <img src="docs/images/warning-windows-2.png" width="300" alt="The same message after the click, with the button Run anyway">

1. Click “More info”.
2. Click “Run anyway”.

</details>

The command line tool and all versions are on the [Releases](https://github.com/mlh-audio/open-horn-designer/releases) page. The app tells you when a new version is available. You can also [build the app yourself](app/README.md).

The app is not registered with Microsoft or Apple yet, so both systems show a warning at the first start. The [manual](docs/en/manual.md#installing) shows what to click.

Then: choose an enclosure type, pick a driver, move the sliders. The curve follows right away.

## Find the right box

![Screen recording: requirements for a tapped horn are entered, the search finds four proposals, one is applied](docs/images/en/search.gif)

Most simulators calculate the box you enter. This one also finds it. Say what the box has to do: frequency range, volume, level, ripple, air velocity, impedance. The search returns several proposals that **meet every limit and can be built**, from the loudest to the smallest.

In the recording, a tapped horn for a B&C 15DS100ND shrinks from 326 to 125 litres. Ripple between 40 and 100 Hz drops from 6.9 to 1.2 dB, and the maximum level is only 0.8 dB lower.

| Where you start | What you use | What you get |
|---|---|---|
| **You have a driver** | Optimize | dimensions for it, up to five different proposals |
| **You need a driver** | Find matching drivers | a separate box for each of the 1975 drivers, following your requirements, and the ten best pairs |
| **Your box is already fixed** | Keep dimensions | the best drivers for exactly these dimensions, only those that fit your cutout and mounting depth if you like |

What sets the search apart:

- **It knows the enclosure types.** Each has its own rules: the driver fits into its chamber, ports are not too long, horns open up clearly. Dimensions are rounded to sizes you can build.
- **It tells you what holds the box back:** excursion, heat or amplifier, and at which frequency.
- **It shows what a relaxed limit would gain,** for example 1.5 dB for 225 instead of 150 litres.
- **If it cannot be done, it says so** and names the change that makes it work.
- **Drivers compete fairly.** Amplifier power counts per driver, so a 4-ohm driver does not win just because of its impedance.

![Ten drivers for a finished tapped horn, compared with the current one](docs/images/en/keep-dimensions.png)

*Keep dimensions: ten drivers in a finished tapped horn, with the current one underneath.*

The building rules are rules of thumb, and the search does not check how a horn folds. More in the [manual](docs/en/manual.md#optimize).

## Ask an AI

The command line tool `ohd` is also an [MCP](https://modelcontextprotocol.io) server with 25 tools. Claude, other AI assistants and models on your own computer use the same search as the app. You describe what you need in your own words, the assistant picks the tools, and the numbers come from the engine.

![Chat: three questions about a PA subwoofer, the tools used and the answers with tables](docs/images/en/ask-ai.gif)

This is a real run. Only the answers and waiting times are shortened. In it, the assistant

1. designs the loudest box with each of 1154 PA drivers, once as a tapped horn and once as bass reflex,
2. recognizes that 125 dB from 35 Hz does not fit into 120 litres, and names two ways out,
3. finds dimensions for the driver you own, looks for replacements with the same cutout and saves the box as a Hornresp file.

<details>
<summary><b>Every call in this conversation</b></summary>

```text
find_drivers     {"type": "th", "use": "pa", "goal": "loud", "from": 40, "to": 100, "volume_max": 150, "amplifier_w": 1000}
find_drivers     {"type": "br", "use": "pa", "goal": "loud", "from": 40, "to": 100, "volume_max": 150, "amplifier_w": 1000}

new_design       {"type": "th", "driver": "B&C 15DS100ND", "name": "tapped horn", "set": {"env.umax": 67.1}}
optimize         {"design": "tapped horn", "from": 35, "to": 100, "volume_max": 120, "spl_min": 125}

optimize         {"design": "tapped horn", "from": 40, "to": 100, "volume_max": 150}
new_design       {"type": "th", "driver": "B&C 15DS100ND", "name": "tapped horn 125 L", "set": {"env.umax": 67.1, "th.a0": 100, "th.segs": [
                   {"s": 260, "l": 17.2, "form": "con"}, {"s": 690, "l": 206, "form": "con"}, {"s": 860, "l": 36, "form": "con"}]}}
find_drivers     {"design": "tapped horn 125 L", "keep_dimensions": true, "inch": 15, "from": 40, "to": 100, "amplifier_w": 1000,
                  "driver_rules": ["cutout_mm>=350", "cutout_mm<=356", "depth_mm<=190"]}
edit_design      {"design": "tapped horn 125 L", "driver": "18 Sound 15NLW9401 4 Ohm", "name": "with 15NLW9401", "set": {"env.umax": 52.9}}
compare          {"designs": ["tapped horn 125 L", "with 15NLW9401"], "from": 20, "to": 150, "image": true}
export_hornresp  {"design": "tapped horn 125 L"}
```

`compare` also returns the curves as an image, which the assistant can show you:

![SPL, maximum SPL, impedance and excursion of the same tapped horn with two drivers](docs/images/ask-ai-curves.png)

Maximum SPL in the answers is the level the box reaches everywhere from 40 to 100 Hz, at 1 m, simulated. `env.umax` is the amplifier voltage for 1000 W at the DC resistance of the driver.

</details>

The server runs on your computer and opens no network port.

### How to set it up

1. **Download:** unpack [ohd-mac.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-mac.zip), [ohd-windows.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-windows.zip) or [ohd-linux.tar.gz](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-linux.tar.gz) and drag the folder `ohd` into your user folder. On a Mac you have to [allow the program](docs/en/automation.md#installing) once.
2. **Connect:** in Claude Code, one command in the terminal is enough. For Claude Desktop, enter the path once [in the settings](docs/en/automation.md#setting-it-up-in-claude).

   Mac and Linux:

   ```sh
   claude mcp add --scope user ohd -- ~/ohd/ohd mcp
   ```

   Windows, in PowerShell:

   ```powershell
   claude mcp add --scope user ohd -- "$HOME\ohd\ohd.exe" mcp
   ```
3. **Ask:** restart Claude and go ahead.

**Prefer a local AI?** With programs such as [Jan](https://docs.jan.ai/desktop/integrations/mcp-servers) (open source) or [LM Studio](https://lmstudio.ai/docs/app/mcp), the model runs on your own computer. [How to set it up](docs/en/automation.md#with-an-ai-on-your-own-computer). Small models have a harder time with that many tools.

More to ask:

> Which 12-inch driver goes lowest in an 80 litre bass reflex box and still reaches 115 dB?

> Read this Hornresp file and make the box 20 percent smaller. What do I lose?

> I have the plan of a finished box. Which drivers could I use instead of the original?

All tools and other AI programs: [Command line and AI](docs/en/automation.md).

## What else it does

### Change dimensions and see what happens

![Screen recording: volume and port of a bass reflex box change, curve and key figures follow](docs/images/en/sliders.gif)

Drag a slider or type the exact number. Curve and key figures always stay in view. “Hold” keeps the current curve on screen, shown here in orange.

The app shows SPL, maximum SPL, impedance, excursion, air velocity, group delay and more. Add filters, a passive crossover, damping material, or several drivers and boxes. Notes tell you when something gets critical, for example when the air in the port gets too fast.

### Stay below the limits

![SPL and below it the air velocity in the port, with dashed lines at 17 and 10 m/s](docs/images/en/limits.png)

A second chart shows the air in the port right below the SPL, for example. Dashed lines mark common guide values, here 17 m/s for PA and 10 m/s for hi-fi. Excursion and group delay have such lines too.

### Compare boxes

![Three designs in one chart](docs/images/en/compare.png)

Overlay your designs, or load measured SPL and impedance on top of the calculation, for example from REW.

### Compare drivers

![Four drivers in the same bass reflex box with curves and a table](docs/images/en/compare-drivers.png)

Put up to six more drivers into the same box, with curves and figures side by side. Green marks the best value in each column.

### Favorites

![Driver list showing only the three favorites](docs/images/en/favorites.png)

Mark drivers with a star, for example the ones you already own. If you like, the app searches only among them. `ohd` and AI assistants use the same list.

### 1975 drivers with datasheet values

![Driver database with the curve of the selected driver in your own design](docs/images/en/drivers.png)

Select a driver and the curve shows it in your box before you use it.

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

Each driver has its datasheet values and mounting dimensions, as far as the manufacturer states them, with their source, and what the manufacturer offers it for: hi-fi (687), PA (1288), car audio (161) or instruments (87). Some drivers belong to more than one. Turn off what you do not need, and the automatic search skips it. **The database keeps growing.** You can add your own drivers in the app or [contribute them for everyone](docs/en/drivers.md).

### Exchange files

Reads and writes Hornresp files. Exports SPL (FRD) and impedance (ZMA) for VituixCAD and REW, curves as CSV, and an AKABAK script.

### Paraflex

The four Paraflex layouts PH1 to PH4 are built in as in Hornresp, with every segment and length, all three Hornresp flares and damping material in every segment. There is also a simplified Paraflex for a first idea.

The name and the designs come from Matthew Morgan J. and the [High Order Quarterwave Society](https://github.com/High-Order-Quarterwave-Society). Their building plans are not part of this project.

## Coming from Hornresp?

Hornresp is Windows software, there is no Mac version. Open Horn Designer is an independent alternative that runs directly on macOS and Linux, without Windows. It opens your Hornresp export files and writes them too.

## How accurate is it?

The engine was validated against [Hornresp](http://www.hornresp.net/), the well-known horn simulator by David McBean. **We calculated the same boxes in both programs. This is how far the SPL differs at most:**

| Compared with Hornresp | Largest difference |
|---|---|
| Horns, sealed, bass reflex, passive radiator, Paraflex | 0.05 dB |
| Most bandpasses, damping material in the horn | 0.1 dB |
| 6th order series and 8th order parallel bandpass | 0.35 dB, at one narrow resonance above 490 Hz |

Filters, crossover, lossy voice coil and similar extras were compared too. Most of those stay within 0.02 dB. The rest stay within 0.45 dB, mainly where Hornresp is known to calculate differently.

The four Paraflex layouts PH1 to PH4 agree within 0.001 dB, and within 0.01 dB with damping material in the rear segments.

What you should know:

- **All results are simulated, not measured.** Like Hornresp, the engine calculates in 1D, and none of the boxes has been measured yet. Measure the finished box before you run it at full power.
- For three rare bandpass types the comparison is limited: two were checked by impedance only, one not at all, because the Hornresp output itself was not plausible there.
- Traktrix and OS waveguide shapes, multiple ports and the simplified Paraflex have not been compared with Hornresp.
- Damping in chambers, directivity, air distortion, power compression and room influence are estimates.
- 1D works well for bass as long as the ducts are narrow compared with the wavelength. Folds and detailed radiation need a 3D calculation.

## Command line

```sh
# Find 18-inch drivers with high power handling and long excursion
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"

# Create a 180 litre bass reflex box tuned to 35 Hz and calculate it
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image

# The best box for a driver: 35 to 100 Hz in at most 200 litres
ohd optimize sub18 --from 35 --to 100 --volume-max 200

# The best 12-inch driver for an 80 litre box that reaches 115 dB
ohd find-drivers --type br --inch 12 --goal low --from 45 --to 120 --volume-max 80 --spl-min 115

# Try every 18-inch driver in 7 volumes and 18 tunings, loudest first
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

Add `--json` for output that scripts can read. Help and messages are also available in German. More in the [guide](docs/en/automation.md).

### A million variants in seconds

If you would rather search by your own rules, `variants` tries everything. Here a million bass reflex boxes for one 18-inch driver, keeping those with little ripple and quiet ports:

![Terminal with the search and its result after 17 seconds](docs/images/terminal.gif)

Time for 1,000,000 random variants with 170 frequencies each, measured on a cloud computer with 4 cores (Intel Xeon, 2.3 GHz):

| Enclosure | Time |
|---|---|
| Sealed | about 15 s |
| Bass reflex | about 25 s |
| Bass horn | about 25 s |

The time depends on your computer and on the number of dimensions you vary.

## Feedback

Open Horn Designer is still a work in progress. Tell us what is wrong, what is missing and what you like: it decides what comes next.

In the app, click “Feedback” at the bottom left, write your message and choose GitHub or email. The app version and your system are already filled in, and nothing is sent until you press send yourself.

![Screen recording: open “Feedback” in the app, choose “Idea” and write a message](docs/images/en/feedback.gif)

It also works without the app: [on GitHub](https://github.com/mlh-audio/open-horn-designer/issues/new/choose) or by email to openspeakertools@gmail.com.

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
