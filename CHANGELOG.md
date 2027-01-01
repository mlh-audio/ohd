# Changelog

## Unreleased

- Find matching drivers: choose an enclosure type, a goal and your limits. The app fits the dimensions to every driver that is turned on and shows the best ones. Also in `ohd` and the MCP server: command `treiber_finden`

## 0.1.0

First preview.

- App for Windows (installer) and Mac (disk image) in English and German, with 20 enclosure types
- Optimize, compare, filters, passive crossover, load measurements
- Database with 1969 ready-to-use drivers from 32 manufacturers: Accuton, B&C, Beyma, BMS, Celestion, Dayton Audio, Eminence, FaitalPRO, Fane, Fostex, Gradient, Lavoce, Mark Audio, Mivoc, Monacor, Morel, Oberton, Omnes Audio, Peerless, Precision Devices, PRV Audio, Purifi, RCF, SB Acoustics, SB Audience, Scan-Speak, SEAS, Sica, Tang Band, Visaton, Wavecor and 18 Sound
- Every driver is marked with what its manufacturer offers it for: hi-fi, PA, car audio or instruments, some with more than one. The “Drivers” page can show just one of them, and turns uses, whole manufacturers or single drivers on and off for the automatic search
- `ohd` and the MCP server use the same selection: command `treiberauswahl`, and `--bereich hifi`, `pa`, `car`, `instrumente` or `alle` for `treiber-suchen` and `varianten`
- Read and write Hornresp files, export FRD, ZMA, CSV and AKABAK script
- Command line tool `ohd` with up to 1,000,000 variants per call, and an MCP server for AI assistants
