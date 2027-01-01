# Changelog

## Unreleased

- Favorite drivers: mark drivers with a star, including your own. Show only favorites, swap to one right from the design, or search only among them. Also in `ohd` and the MCP server: command `favorite-drivers` and option `--favorites`
- Compare drivers: try up to six more drivers in your enclosure. Their curves show in the chart while you change dimensions, and a table puts the figures side by side
- Chart and key figures always stay in view while you change values. Each key figure shows its previous value, or the value of the held design
- Second chart below the first, for example SPL and excursion, with a shared pointer
- The “Drivers” page shows the curve and key figures of your design with the selected driver before you use it. Arrow keys browse the list. “Change size” and “Size for the driver” show a preview too
- Faster typing: a click selects the whole number, Enter keeps it selected, and undo works inside number fields. “Jump to” finds a section in “All values” and “Filters”. History has its own tab
- Rectangular ports with width and height for bass reflex and 4th-order bandpass, in the app, `ohd` and the MCP server (`br.pb`, `br.ph`). Calculated like a round port of the same area, as in Hornresp
- Load a measured impedance (ZMA or text, with or without phase) next to a measured SPL curve
- Guide lines in the charts for air velocity (17 m/s for PA, 10 m/s for hi-fi) and group delay (1/f, hearing threshold from 500 Hz)
- Rename a design right in the list: click the name of the selected design
- Find matching drivers: choose an enclosure type, a goal and your limits. The app fits the dimensions to every driver that is turned on and shows the best ones. Also in `ohd` and the MCP server: command `find-drivers`
- Find a driver for a finished plan: “Keep dimensions” only swaps the driver, with limits for cutout and mounting depth. The amplifier limit is now power per driver, so 4-ohm and 8-ohm drivers compare fairly
- New search behind “Optimize”: enter the operating range and your limits for volume, level, ripple, port air and impedance. The app finds up to five different proposals that meet every limit and can be built, says what limits them and what a relaxed limit would gain. If it is not possible, it names the change that makes it work. Also in `ohd` and the MCP server: command `optimize`
- Six drivers from HOQS: F185C, N185C, N216C, N123, N124 and N62C. The database now has 1975 ready-to-use drivers from 33 manufacturers
- “Feedback” button: report a bug or suggest an idea. Opens a filled-in GitHub form or an email with app version and operating system, nothing is sent by itself
- Enclosure icons checked against the calculation model. Paraflex: the driver was drawn the wrong way round, its magnet side now faces the short path and its front the long one. In the simplified Paraflex the calculation follows, which only shifts the phase by 180°. Small drawing fixes for the parallel 8th-order bandpass and the compound horn

## 0.1.0

First preview.

- App for Windows (installer) and Mac (disk image) in English and German, with 20 enclosure types
- Optimize, compare, filters, passive crossover, load measurements
- Paraflex PH1 to PH4 checked against 28 additional Hornresp cases: SPL, impedance, excursion and phase agree within 0.001 dB (0.01 dB with damping material, where Hornresp exports two decimals). Rear segments can be conical, exponential or parabolic and can hold damping material. For PH2, Hornresp shows a different acoustic impedance curve
- Database with 1969 ready-to-use drivers from 32 manufacturers: Accuton, B&C, Beyma, BMS, Celestion, Dayton Audio, Eminence, FaitalPRO, Fane, Fostex, Gradient, Lavoce, Mark Audio, Mivoc, Monacor, Morel, Oberton, Omnes Audio, Peerless, Precision Devices, PRV Audio, Purifi, RCF, SB Acoustics, SB Audience, Scan-Speak, SEAS, Sica, Tang Band, Visaton, Wavecor and 18 Sound
- Every driver is marked with what its manufacturer offers it for: hi-fi, PA, car audio or instruments, some with more than one. The “Drivers” page can show just one of them, and turns uses, whole manufacturers or single drivers on and off for the automatic search
- `ohd` and the MCP server use the same selection: command `driver-selection`, and `--use hifi`, `pa`, `car`, `instruments` or `all` for `search-drivers` and `variants`
- Read and write Hornresp files, export FRD, ZMA, CSV and AKABAK script
- Command line tool `ohd` with up to 1,000,000 variants per call, and an MCP server for AI assistants. Commands and output are English, help and messages English or German (`--lang de`)
