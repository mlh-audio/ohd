# Manual

**English** | [Deutsch](../de/anleitung.md)

Open Horn Designer calculates how a bass box or horn will perform before you build it. You choose an enclosure type and a driver, set the dimensions and see the SPL right away.

All results are **calculated, not measured**. The calculation is one-dimensional: it works well for bass as long as the ducts are narrow compared with the wavelength. Measure the finished box before you run it at full power.

## Installing

Finished packages are under [Releases](https://github.com/mlh-audio/open-horn-designer/releases). The app is not yet registered with Apple or Microsoft, so both systems show a warning at the first start. Only download it from this page.

### Windows (64 bit)

1. Download and open `open-horn-designer-setup.exe`.
2. If Windows says “Windows protected your PC”, click “More info”, then “Run anyway”.
3. Follow the installer. It needs no administrator rights. Afterwards the app is in the Start menu.

You can remove it in the Windows settings under “Apps”. Your designs are kept.

Without installing: download `open-horn-designer-windows.zip`, right-click it, choose “Extract All”, then open `open_horn_designer.exe`.

If “Smart App Control” is switched on in Windows 11, Windows may block the app completely.

### Mac (macOS 12 or later)

1. Download and open `open-horn-designer.dmg`.
2. Drag “Open Horn Designer” onto the “Applications” folder next to it.
3. Open the app. macOS blocks it. Close the window, but do not choose “Move to Trash”.
4. Open System Settings, choose “Privacy & Security”, scroll down and click “Open Anyway”.
5. Confirm once more. After that the app starts normally.

## Language

The app starts in your system language if it is available, otherwise in English. You can change it under “Settings” in “Language”. Names of your designs and the existing history stay as they are.

Want to add a language? See [Adding a language](languages.md).

## Your first design

![Design page](../images/en/design.png)

1. Click “New” on the left and choose an enclosure type. You can change it later in the bar at the top, more types are under “More”.
2. Under “Driver”, click “Change” and pick a driver.
3. Move the sliders under “Dimensions” or type in the number. The chart follows.
4. Watch the notes at the top. They tell you, for example, when the air in the port gets too fast.

All designs are saved automatically.

## What is where

| Place | What you do there |
|---|---|
| Sliders | the most important dimensions of the enclosure type |
| All values | every single dimension, driver values, damping material, room, amplifier |
| Filters | active filters and passive crossover |
| Charts | SPL, impedance, excursion, maximum SPL. More are under “More” |
| Hold | keep the current curve and carry on changing |
| Load measurement | overlay a measurement (for example FRD from REW) on the calculation |
| History | go back to an earlier state |
| Right-click on a design | rename, duplicate, delete |

### Key figures

| Name | Meaning |
|---|---|
| Low end (−3 dB) | lowest frequency the box still plays loud enough |
| Average SPL | loudness at 2.83 V at a distance of 1 m |
| Ripple | how much the SPL varies between 60 and 150 Hz, less is smoother |
| Minimum impedance | important for the amplifier |
| Maximum at 50 Hz | loudest SPL before excursion, heat or amplifier sets the limit |
| Air in the port | above about 17 to 20 m/s you can hear the air |

## Tools

![Optimize](../images/en/optimize.png)

- **Optimize** tries many dimensions and shows the best suggestion next to your current design.
- **Size for the driver** sets starting dimensions from textbook formulas.
- **Change size** makes the whole box larger or smaller.
- **Area profile and dimensions** lists the area at each point of the horn for building.
- **Volume in front of the cone** calculates the cavity in front of the cone.
- **Schematic** shows how driver, chambers and ducts are connected in the calculation.

## Comparing

![Compare](../images/en/compare.png)

Tick designs on the “Compare” page to overlay their curves.

## Drivers

![Drivers](../images/en/drivers.png)

The database contains datasheet values with their source. With “Custom driver” you add another one, either with basic parameters or with Thiele-Small parameters. Compare the values with the manufacturer's current datasheet before you build.

Every driver shows what its manufacturer offers it for: hi-fi, PA, car audio or instruments (guitar, bass). Some belong to more than one, for example a PA woofer that is also meant for bass cabinets. The buttons above the list show just one use.

**Automatic search:** the check marks decide which drivers a search with [`ohd` and AI assistants](automation.md) tries. Turn off whole uses, a manufacturer, or single drivers. A driver with more than one use stays in as long as one of them is on. A driver you set individually takes priority. You can still pick any driver by hand. “Optimize” in the app only changes the dimensions, not the driver.

## Files

- **Open:** designs from this app (`.json`) and Hornresp export files (`.txt`).
- **Export:** SPL (FRD) and impedance (ZMA) for VituixCAD and REW, all curves as CSV, Hornresp file, AKABAK script and the design itself.

To make a backup, export the design as `.json`. The automatically saved data is here:

- Windows: `%APPDATA%\Open Speaker Tools\Open Horn Designer`
- Mac: `~/Library/Containers/org.openspeakertools.openHornDesigner`

The app needs no internet and sends nothing by itself.

## Limits

- Folds, corners and detailed radiation need a 3D calculation.
- Directivity, air distortion, power compression and room influence are rough guides.
- Damping material in chambers is an estimate.
- The AKABAK script has not yet been opened in AKABAK itself.
- “Settings” in the app lists what has and has not been checked against Hornresp.

## Feedback

Found a bug or have an idea? Click “Feedback” at the bottom left, write your message and choose a way:

- **On GitHub:** your browser opens with a filled-in form. GitHub is public and needs a free account.
- **By email:** your email program opens with a message to openspeakertools@gmail.com.

App version and operating system are already filled in. Nothing is sent until you send it yourself. If a result looks wrong, please attach the exported design (`.json`, as a ZIP).
