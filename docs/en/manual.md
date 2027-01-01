# Manual

**English** | [Deutsch](../de/anleitung.md)

Open Horn Designer calculates how a bass box or horn will perform before you build it. You choose an enclosure type and a driver, set the dimensions and see the SPL right away.

All results are **calculated, not measured**. The calculation is one-dimensional: it works well for bass as long as the ducts are narrow compared with the wavelength. Measure the finished box before you run it at full power.

## Installing

Finished packages are under [Releases](https://github.com/mlh-audio/open-horn-designer/releases). The app is not yet registered with Apple or Microsoft, so both systems show a warning at the first start. Only download it from this page.

### Windows (64 bit)

1. Download and open `open-horn-designer-setup.exe`.
2. If Windows says “Windows protected your PC”, click “More info”, then “Run anyway”.
   <img src="../images/warning-windows-1.png" width="300" alt="Windows message: Windows protected your PC, with the link More info"> <img src="../images/warning-windows-2.png" width="300" alt="The same message after the click, with the button Run anyway">
3. Follow the installer. It needs no administrator rights. Afterwards the app is in the Start menu.

You can remove it in the Windows settings under “Apps”. Your designs are kept.

Without installing: download `open-horn-designer-windows.zip`, right-click it, choose “Extract All”, then open `open_horn_designer.exe`.

If “Smart App Control” is switched on in Windows 11, Windows may block the app completely.

### Mac (macOS 12 or later)

1. Download and open `open-horn-designer.dmg`.
2. Drag “Open Horn Designer” onto the “Applications” folder next to it.
3. Open the app. macOS blocks it, the message looks a little different depending on the version. Close the window, but do not choose “Move to Trash”.
   <img src="../images/warning-mac.png" width="220" alt="Mac message: “Open Horn Designer” can’t be opened because Apple cannot check it">
4. Open System Settings, choose “Privacy & Security”, scroll down and click “Open Anyway”.
5. Confirm once more. After that the app starts normally. The warning can come back after an update, on Windows too.

### Linux (64 bit, x86)

1. Download `open-horn-designer-x86_64.AppImage`. It is a single file, there is nothing to install.
2. Allow it to run: right-click it, open “Properties” and turn on “Executable as Program” (the name varies by desktop). Or in the terminal: `chmod +x open-horn-designer-x86_64.AppImage`.
3. Double-click it.

It needs a system from 2022 or later, for example Ubuntu 22.04, Debian 12 or a current Fedora or Arch, and GTK 3, which common desktops already include. If nothing happens, start it in the terminal to see the message. If it mentions FUSE, add `--appimage-extract-and-run`. If `libGLESv2.so.2` is missing, install the package `libgles2` (Debian, Ubuntu) or `libglvnd-gles` (Fedora).

## Language

The app starts in your system language if it is available, otherwise in English. You can change it under “Settings” in “Language”. Names of your designs and the existing history stay as they are.

Want to add a language? See [Adding a language](languages.md).

## Your first design

![Design page](../images/en/design.png)

1. Click “New” on the left and choose an enclosure type. You can change it later in the bar at the top, more types are under “More”.
2. Under “Driver”, click “Change” and pick a driver. Before you use it, the curve on the right shows what it would change. The arrow keys browse the list.
3. Move the sliders under “Dimensions” or type in the number: click, type, Enter. The chart and the key figures stay in view, and each key figure shows its previous value.
4. Watch the notes at the top. They tell you, for example, when the air in the port gets too fast.

All designs are saved automatically.

## What is where

| Place | What you do there |
|---|---|
| Sliders | the most important dimensions of the enclosure type |
| All values | every single dimension, driver values, damping material, room, amplifier |
| Filters | active filters and passive crossover |
| Charts | SPL, impedance, excursion, maximum SPL. More are under “More” |
| Second chart | see two charts at once, for example SPL and excursion |
| Hold | keep the current curve and carry on changing. The key figures then compare with it |
| Jump to | go straight to a section in “All values” and “Filters” |
| Load measurement | overlay measured SPL (for example FRD from REW) or measured impedance (for example ZMA from REW or DATS) on the calculation. Afterwards “Measurement” holds offset and remove |
| Port shape | for bass reflex and 4th-order bandpass: round with a diameter, or rectangular with width and height |
| History | go back to an earlier state |
| Click the name of the selected design (left) | rename it, Enter applies, Esc cancels |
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

### Comparing measurement and calculation

Impedance is easy to measure and tells you a lot. In a bass reflex box, the tuning lies close to the minimum between the two peaks. If that minimum is lower in the measurement than in the calculation, the real port is slightly too long. If the file also holds the phase, it appears under “Impedance phase”. SPL and impedance can be loaded at the same time and are saved with the design.

### Dashed lines in the chart

| Chart | Line | Meaning |
|---|---|---|
| Excursion | Xmax | permitted excursion of the driver |
| Air velocity | 17 m/s and 10 m/s | common guide values for PA and hi-fi. Above them the port can become noisy, rounded edges tolerate more |
| Group delay | 1/f up to 500 Hz | rule of thumb for bass: one cycle of delay, for example 20 ms at 50 Hz. We know of no measured hearing thresholds for such low tones |
| Group delay | Hearing threshold from 500 Hz | measured by Blauert and Laws (1978) |

For group delay, the rise towards the bass is what counts. A long path through the horn lifts the whole curve, and you do not hear that.

### Rectangular port

Width and height are inner dimensions of each port. Switching the shape keeps the area. It is calculated like a round port of the same area, as in Hornresp. Two things are missing: if the slot runs along a cabinet wall, the real tuning is slightly lower. And in very flat slots, friction slows the air. So leave some room in the port length and measure. “Optimize” keeps the number and width and searches height and length.

## Tools

![Optimize](../images/en/optimize.png)

- **Optimize** looks for dimensions that meet your requirements, see [below](#optimize).
- **Find matching drivers** works the other way round and looks for the driver, see [Drivers](#find-matching-drivers).
- **Size for the driver** sets starting dimensions from textbook formulas.
- **Change size** makes the whole box larger or smaller.
- **Area profile and dimensions** lists the area at each point of the horn for building.
- **Volume in front of the cone** calculates the cavity in front of the cone.
- **Schematic** shows how driver, chambers and ducts are connected in the calculation.

### Optimize

Enclosure type and driver stay the same, the app only changes the dimensions.

1. Enter the operating range: at the bottom the lowest note the box should play at full level, at the top the crossover frequency. Level, ripple and air only count inside it.
2. Enter your limits. An empty field means it does not matter.
3. Click “Search”. After a few seconds you see up to five proposals next to your current design: the loudest, the lowest, the smoothest, the smallest and a balanced one. If two are practically the same, only one appears.
4. Click one, look at the curve and dimensions, and apply it. “Undo” brings the old dimensions back.

Below the table you see what limits the level and how much a relaxed requirement would gain. Yellow values miss a requirement. If not all requirements are possible together, the app shows which change would make it work.

| Term | Meaning |
|---|---|
| SPL | the box plays at least this loud everywhere in its operating range, at 1 m |
| Plays from | lowest frequency down to which every requirement is met |
| Air velocity | fastest air in ports, openings and inner channels at full level |

The proposals also follow rules for building: the driver fits into its chamber, ports are not too long or too large for it, horns open up clearly and their mouth is at least as large as the cone. A very small box is therefore often not possible as a horn. These are rules of thumb. The app does not check whether the enclosure folds well.

## Comparing

![Compare](../images/en/compare.png)

Tick designs on the “Compare” page to overlay their curves.

## Drivers

![Drivers](../images/en/drivers.png)

The database contains datasheet values with their source. With “Custom driver” you add another one, either with basic parameters or with Thiele-Small parameters. Compare the values with the manufacturer's current datasheet before you build.

Every driver shows what its manufacturer offers it for: hi-fi, PA, car audio or instruments (guitar, bass). Some belong to more than one, for example a PA woofer that is also meant for bass cabinets. The buttons above the list show just one use.

**Favorites:** click the star to remember a driver, for example everything you already own. This works for custom drivers too. The “Favorites” button shows only these. In a design you find them right under “Change”. With “Favorites only”, “Find matching drivers” tries only them, including drivers that are turned off. `ohd` and AI assistants use the same list.

**Automatic search:** the check marks decide which drivers “Find matching drivers” and searches with [`ohd` and AI assistants](automation.md) try. Turn off whole uses, a manufacturer, or single drivers. A driver with more than one use stays in as long as one of them is on. A driver you set individually takes priority. You can still pick any driver by hand. “Optimize” only changes the dimensions, not the driver.

### Compare drivers

Try up to six more drivers in the same enclosure. All dimensions stay the same, and so does the number of drivers in the box.

1. In the design, click “Compare” next to the driver and pick a favorite. “Choose from all drivers” takes you to the full list, where “Add to comparison” adds a driver.
2. The curves now show in the chart, even while you change dimensions.
3. “Compare figures” lists all drivers in a table. “Use” puts one of them into the design.

The app does not check here whether a driver fits the cutout. Maximum SPL uses Xmax from the datasheet, which manufacturers measure differently.

### Find matching drivers

![Find matching drivers](../images/en/find-drivers.png)

The button is on the “Drivers” page and under “Tools”.

1. Choose the enclosure type, driver size and number of drivers per box.
2. Choose a goal: as loud, balanced, as low, as smooth or as small as possible.
3. Enter the operating range and limits as in [Optimize](#optimize). With “As low as possible” and “As small as possible” it helps to enter a minimum SPL, otherwise small, quiet drivers often win.
4. Click “Search”. The app fits the dimensions to each driver that is turned on. All drivers together take about half a minute to a minute, depending on your computer.
5. Click one of the best, look at the curve and dimensions, and create it as a new design.

The search starts from the dimensions of your open design and keeps its radiation angle and air values. Filters and crossover are not included. To make manufacturers comparable, Xmax follows one common rule where that value is known. The finished design uses the datasheet value, so its level can differ slightly.

“Amplifier per driver at most” is in watts and the same for every impedance. That way a 4-ohm driver does not win just because it draws more power from the same voltage. If you leave the field empty, the amplifier sets no limit.

#### A driver for a finished plan

You have a plan or a Hornresp file and need a driver for it:

1. Create the plan as a design: enter the dimensions or open the Hornresp file. Choose the driver from the plan, or a similar one.
2. In “Find matching drivers”, check “Keep dimensions, for finished plans”. The app now only swaps the driver.
3. Enter “Cutout at most” and “Mounting depth at most” so that the driver fits. If a datasheet lacks a dimension, the driver stays in the list and shows a dash there. Check it yourself in that case.
4. Search. The “Now” row shows your current driver for comparison.

Bolt circle, screw holes, magnet and other mounting dimensions are on the “Drivers” page: select a driver and click “Mounting dimensions”. Anything the manufacturer does not state is left out or marked “not stated”. Check yourself whether they fit the plan. If a manufacturer gives no cutout, or one smaller than the basket, the basket behind the flange counts. If only the overall depth is given, that counts.

## Files

- **Open:** designs from this app (`.json`) and Hornresp export files (`.txt`).
- **Export:** SPL (FRD) and impedance (ZMA) for VituixCAD and REW, all curves as CSV, Hornresp file, AKABAK script and the design itself.

To make a backup, export the design as `.json`. The automatically saved data is here:

- Windows: `%APPDATA%\Open Speaker Tools\Open Horn Designer`
- Mac: `~/Library/Containers/org.openspeakertools.openHornDesigner`
- Linux: `~/.local/share/org.openspeakertools.open_horn_designer`

The app needs no internet. Your designs stay on your computer.

## New versions

At startup, the app asks GitHub for the latest version. If there is a new one, “Version … is available” appears at the top right. Click it to see what is new and the “Download” button. Close the app before installing, your designs are kept. The app downloads and installs nothing by itself.

As with any web page, GitHub sees your IP address. The app sends nothing else. To turn it off: “Settings”, “Check for a new version at startup”.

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
