# Command line and AI

**English** | [Deutsch](../de/automatisierung.md)

The program `ohd` calculates without the app: in the terminal, in scripts, or as a tool for AI assistants such as Claude or a model on your own computer. It uses the same engine as the app. All results are **calculated (1D), not measured**.

Commands, options and the field names in the output are English everywhere, so scripts work in every language. Help, notes and error messages are English too, or German with `--lang de`. To switch permanently, set the environment variable `OHD_LANG` to `de`.

## Installing

**Mac:**

1. Download [ohd-mac.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-mac.zip) and double-click it to unpack. Drag the folder `ohd` into your home folder, the one with the house in Finder.
2. Open the terminal and enter `~/ohd/ohd types`. The first time, macOS blocks the program. Close the message, but do not choose “Move to Trash”.
3. Open System Settings, choose “Privacy & Security”, scroll down and click “Open Anyway”.
4. Enter the command again and confirm. Once the list of enclosure types appears, everything is ready.

**Windows:**

1. Download [ohd-windows.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-windows.zip), right-click it and choose “Extract All”. Drag the folder `ohd` that contains `ohd.exe` into your user folder, `C:\Users\YOURNAME`.
2. Open PowerShell and enter `& "$HOME\ohd\ohd.exe" types`. Once the list of enclosure types appears, everything is ready.

**Linux (64-bit PC):**

1. Download [ohd-linux.tar.gz](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-linux.tar.gz) and enter `tar xzf ohd-linux.tar.gz -C ~` in the folder with the download. This creates the folder `ohd` in your home folder.
2. Enter `~/ohd/ohd types`. Once the list of enclosure types appears, everything is ready.

Keep `treiberdatenbank.json`, the driver database, next to the program. Another folder works too, just change the paths below.

The Mac package of `ohd` is built for Intel. On a Mac with an Apple chip it needs Rosetta 2 from Apple. If the terminal says “Bad CPU type in executable”, it is still missing: `softwareupdate --install-rosetta` sets it up. If you build `ohd` yourself, it runs without Rosetta. The app runs directly on both kinds of Mac.

You can also build it yourself, see [core/README.md](../../core/README.md).

In the examples the program is called `ohd`. If it is not in your search path, write `./ohd` (Mac and Linux) or `.\ohd.exe` (Windows) inside its folder. On Windows, enter each command on one line.

## Examples

**Find drivers:** 18 inch, at least 1200 W AES, at least 12 mm Xmax.

```sh
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"
```

**Create and calculate a box:** bass reflex, 180 litres, tuned to 35 Hz. `--image` also draws the curves as PNG.

```sh
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image
```

**The best box for a driver:** enclosure type and driver stay, the dimensions are searched. Here from 35 to 100 Hz in at most 200 litres.

```sh
ohd optimize sub18 --from 35 --to 100 --volume-max 200 --name sub18b
```

The result contains several proposals, and under `levers` what a relaxed requirement would gain. If it is not possible, `ways_out` names the change that helps.

**The best driver for a box:** fits the dimensions to every 12-inch driver.

```sh
ohd find-drivers --type br --inch 12 --goal low --from 45 --to 120 --volume-max 80 --spl-min 115
```

**The best driver for a finished plan:** the dimensions stay, only the driver changes. `--amplifier-w` is the power per driver.

```sh
ohd find-drivers --design sub18 --keep-dimensions --inch 18 --driver-rules "depth_mm<=220" --amplifier-w 1000 --from 35 --to 100
```

**Try a million variants:** random values for volume, port diameter and tuning. Only boxes with at most 3 dB ripple and 20 m/s port velocity remain, the deepest first.

```sh
ohd variants sub18 --grid br.vb=100,250 --grid br.d=10,30 --grid br.fb=25,50 --random 1000000 --rules "ripple_db<=3" "v_max_ms<=20" --limit 5 --no-save
```

`--no-save` skips the CSV file with all variants. One million is the most per call. Combinations that cannot be built, such as a port that would have to be too long, are counted under `not_buildable`.

**Compare drivers:** every 18-inch driver in 7 volumes and 18 tunings, loudest first.

```sh
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

**Only hi-fi, PA, car audio or instruments:** `--use` (`hifi`, `pa`, `car`, `instruments`) applies to this one search, `driver-selection` permanently and in the app too. You can turn off these uses, manufacturers and single drivers. A driver with more than one use stays in as long as one of them is on.

```sh
ohd variants sub18 --use hifi --inch 12 --grid br.vb=40:120:10
ohd driver-selection --use hifi --off "Dayton Audio" --on "B&C 12NDL88ND"
ohd driver-selection --off car instruments
ohd driver-selection --reset
```

`driver-selection` without options shows the current state. With `--use all` a command also searches drivers that are turned off. Drivers you name with `--drivers` in `variants` are always calculated.

**Only your favorites:** `favorite-drivers` shows and changes the same list as the stars in the app. With `--favorites`, `search-drivers`, `find-drivers` and `variants` search only this list, including drivers that are turned off and your custom drivers.

```sh
ohd favorite-drivers --add "B&C 12NDL88ND" "Lavoce WAF122.50"
ohd find-drivers --type br --favorites --volume-max 80 --goal low --spl-min 110
```

**Export:** SPL for VituixCAD or REW, and a Hornresp file.

```sh
ohd export sub18 frd
ohd export-hornresp sub18
```

Add `--json` to any command for output that scripts can read. `ohd COMMAND --help` lists all options. Your data is stored in the folder `OpenHornDesigner` in your home folder. The variable `OHD_DATA` changes that.

## Setting it up in Claude

`ohd mcp` starts a server for the [Model Context Protocol](https://modelcontextprotocol.io) (MCP). It runs only on your computer and opens no network port. The AI assistant itself may send your questions and the results to its provider.

First [install](#installing) `ohd` and start it once.

**Claude Code:** Enter this command in the terminal, not inside a running chat.

Mac and Linux:

```sh
claude mcp add --scope user ohd -- ~/ohd/ohd mcp
```

Windows, in PowerShell:

```powershell
claude mcp add --scope user ohd -- "$HOME\ohd\ohd.exe" mcp
```

`--scope user` makes `ohd` available in every folder, not only in the one where you enter the command. Then restart Claude Code. `/mcp` shows whether `ohd` is connected.

**Claude Desktop:**

1. Open the settings, choose “Developer” and click “Edit Config”.
2. Open the file `claude_desktop_config.json` in a text editor and enter this, with your user name instead of `YOURNAME`:

```json
{
  "mcpServers": {
    "ohd": {
      "command": "/Users/YOURNAME/ohd/ohd",
      "args": ["mcp"]
    }
  }
}
```

On Linux the path is `/home/YOURNAME/ohd/ohd`, on Windows `"C:\\Users\\YOURNAME\\ohd\\ohd.exe"`, with double backslashes. If the file already has entries, add only the `ohd` part.

3. Quit Claude Desktop completely and open it again. The first time, Claude asks whether it may use the tools of `ohd`.

If it does not work, first check that `ohd` starts in the terminal. If it does, the path is usually wrong.

## With an AI on your own computer

`ohd` also works with programs that run a language model directly on your computer. Then your questions stay there too. According to their documentation, these two can start local MCP servers. We have not tried them with `ohd` yet, so tell us how it goes.

**[Jan](https://docs.jan.ai/desktop/integrations/mcp-servers)** (open source, for Mac, Windows and Linux):

1. Open “Settings”, then “MCP Servers”, and click “+ Add MCP Server”.
2. Choose STDIO for “Transport”, enter the full path to `ohd` for “Command” and `mcp` for “Args”.
3. Turn the server on. If a search takes longer than 30 seconds, raise “Tool call timeout”.

**[LM Studio](https://lmstudio.ai/docs/app/mcp)** (free, version 0.3.17 or later, for Mac, Windows and Linux): open the “Program” tab on the right, choose “Install” and “Edit mcp.json”, and add the same entry as for Claude Desktop above.

Use a model that can call tools (“tool use”) and set a context length of 16,000 tokens or more, because the descriptions of the 25 tools alone take several thousand. Small models more often pick the wrong tool or repeat results incorrectly. Check important numbers with `ohd simulate` or in the app.

Other programs that support local MCP servers need the same two details: the path to `ohd` and the argument `mcp`.

**Questions to try:**

- Which 12-inch driver goes lowest in an 80 litre bass reflex box and still reaches 115 dB?
- Design a bass horn for the Beyma 15LEX1600ND that plays down to 40 Hz and show me the curve.
- Read this Hornresp file and make the box 20 percent smaller. What do I lose?

## Commands

| Command | What it does |
|---|---|
| `types` | enclosure types with all fields, units and limits |
| `search-drivers`, `show-driver` | search the driver database, show one driver |
| `favorite-drivers` | show, add and remove favorite drivers |
| `driver-selection` | turn uses (hi-fi, PA, car audio, instruments), manufacturers or single drivers on and off for searches |
| `new-design`, `edit-design`, `list-designs` | create, change and list designs |
| `simulate` | calculate one design |
| `compare` | 2 to 6 designs side by side |
| `optimize` | find dimensions for a fixed driver, several proposals |
| `find-drivers` | find matching drivers for an enclosure type |
| `variants` | many variants at once, up to 1,000,000 |
| `suggest-dimensions` | starting dimensions from textbook formulas |
| `scale-design` | make the whole box larger or smaller |
| `analyze` | more curves: efficiency, power, directivity, compression, impulse and others |
| `export` | CSV, FRD, ZMA or a design for the app |
| `import-hornresp`, `export-hornresp` | read and write Hornresp files |
| `export-akabak` | write an AKABAK script |
| `load-project`, `save-to-project` | project file shared with further Open Speaker Tools, which are not published yet |
| `verify` | check the engine against Hornresp, only inside the source code folder |
| `design-format`, `commands` | file format and command list for programs |
| `mcp` | start the MCP server |

All except `mcp` are also available as MCP tools, with `_` instead of `-`.

## Words in options and output

| Word | Meaning |
|---|---|
| `--grid` | `a,b,c` or `from:to:step` |
| `--random` | number of random variants between the smallest and largest grid value |
| `--rules` | rules a result must meet |
| `--sort` | sort by this value, with `-` in front for largest first |
| `f3_hz` | low end (−3 dB) |
| `ripple_db` | ripple between 60 and 150 Hz |
| `max_spl_db` | maximum SPL |
| `v_max_ms` | highest air velocity in the port, m/s |
| `air_volume_l` | air volume in litres |
| `calculated`, `not_buildable`, `matching` | variants calculated, not buildable, meeting the rules |
| `limited_by` | what limits the maximum SPL: `excursion`, `heat` or `amplifier` |

The fields inside a design, such as `br.vb` or `env.umax`, belong to the file format and never change. A few of them are short German words, for example `env.weg`. `ohd types --type br` explains each one. A rectangular port takes width and height: `--set br.pb=40 --set br.ph=6`. `br.d` alone makes it round again.
