# Changelog

## 0.1.0

First preview.

**Design**

- App for Windows (installer), Mac (disk image) and Linux (AppImage) in English and German, with 20 enclosure types
- Chart and key figures stay in view while you change values. Each key figure shows its previous value, or the value of the held design
- Second chart below the first, for example SPL and excursion, with a shared pointer
- Guide lines in the charts for excursion (Xmax), air velocity (17 m/s for PA, 10 m/s for hi-fi) and group delay (1/f, hearing threshold from 500 Hz)
- Round ports, and rectangular ports with width and height for bass reflex and 4th-order bandpass (`br.pb`, `br.ph`). Calculated like a round port of the same area, as in Hornresp
- Compare designs, filters, passive crossover
- Load a measured SPL curve and a measured impedance (ZMA or text, with or without phase)

**Search**

- “Optimize”: enter the operating range and your limits for volume, level, ripple, port air and impedance. The app finds up to five different proposals that meet every limit and can be built, says what limits them and what a relaxed limit would gain. If it is not possible, it names the change that makes it work
- “Find matching drivers”: choose an enclosure type, a goal and your limits. The app fits the dimensions to every driver that is turned on and shows the best ones
- “Keep dimensions” finds a driver for a finished plan: only the driver changes, with limits for cutout and mounting depth. The amplifier limit is power per driver, so 4-ohm and 8-ohm drivers compare fairly

**Drivers**

- Database with 1975 ready-to-use drivers from 33 manufacturers: Accuton, B&C, Beyma, BMS, Celestion, Dayton Audio, Eminence, FaitalPRO, Fane, Fostex, Gradient, HOQS, Lavoce, Mark Audio, Mivoc, Monacor, Morel, Oberton, Omnes Audio, Peerless, Precision Devices, PRV Audio, Purifi, RCF, SB Acoustics, SB Audience, Scan-Speak, SEAS, Sica, Tang Band, Visaton, Wavecor and 18 Sound
- Mounting dimensions from datasheets and drawings on the “Drivers” page and in `show-driver`: overall size, bolt circle, screw holes, cutout, basket, depth, flange, magnet, displacement and weight. Overall size, bolt circle, cutout or basket, and depth are all known for 1686 drivers
- Every driver is marked with what its manufacturer offers it for: hi-fi, PA, car audio or instruments, some with more than one. The “Drivers” page can show just one of them, and turns uses, whole manufacturers or single drivers on and off for the automatic search
- Favorites: mark drivers with a star, including your own. Show only favorites, swap to one right from the design, or search only among them
- Compare drivers: try up to six more drivers in your enclosure, as curves in the chart and side by side in a table
- The “Drivers” page shows the curve and key figures of your design with the selected driver before you use it

**Command line and AI**

- Command line tool `ohd` with up to 1,000,000 variants per call, and an MCP server for AI assistants. Commands and output are English, help and messages English or German (`--lang de`)
- Both use the same search, driver selection and favorites as the app: commands `optimize`, `find-drivers`, `driver-selection` and `favorite-drivers`, options `--use` and `--favorites`

**Accuracy and files**

- Paraflex PH1 to PH4 checked against 28 additional Hornresp cases: SPL, impedance, excursion and phase agree within 0.001 dB (0.01 dB with damping material, where Hornresp exports two decimals). Rear segments can be conical, exponential or parabolic and can hold damping material. For PH2, Hornresp shows a different acoustic impedance curve
- Read and write Hornresp files, export FRD, ZMA, CSV and AKABAK script

**Updates**

- The app tells you when a new version is available, with what is new and a download button. It asks GitHub at startup, sends no designs and can be turned off in the settings

**Feedback**

- “Feedback” button: report a bug or suggest an idea. Opens a filled-in GitHub form or an email with app version and operating system, nothing is sent by itself
