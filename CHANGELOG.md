# Changelog

## Unreleased

- Paraflex: segments 5 to 7 can now also be exponential or parabolic, and can hold damping material. Hornresp files with these shapes can be read and written
- Paraflex checked against 28 more Hornresp cases, including PH2: SPL, impedance, excursion and phase agree within 0.001 dB (0.01 dB with damping material, where Hornresp exports two decimals)
- Paraflex PH2 and PH4: the driver now has the same polarity as in Hornresp, which turns the phase by 180 degrees. SPL, impedance and excursion are unchanged
- Paraflex: the acoustic impedance is now taken at the start of segment 2. That matches Hornresp for PH1, PH3 and PH4, for PH2 Hornresp shows a different curve

## 0.1.0

First preview.

- App for Windows (installer) and Mac (disk image) in English and German, with 20 enclosure types
- Optimize, compare, filters, passive crossover, load measurements
- Database with 1969 ready-to-use drivers from 32 manufacturers: Accuton, B&C, Beyma, BMS, Celestion, Dayton Audio, Eminence, FaitalPRO, Fane, Fostex, Gradient, Lavoce, Mark Audio, Mivoc, Monacor, Morel, Oberton, Omnes Audio, Peerless, Precision Devices, PRV Audio, Purifi, RCF, SB Acoustics, SB Audience, Scan-Speak, SEAS, Sica, Tang Band, Visaton, Wavecor and 18 Sound
- Every driver is marked with what its manufacturer offers it for: hi-fi, PA, car audio or instruments, some with more than one. The “Drivers” page can show just one of them, and turns uses, whole manufacturers or single drivers on and off for the automatic search
- `ohd` and the MCP server use the same selection: command `driver-selection`, and `--use hifi`, `pa`, `car`, `instruments` or `all` for `search-drivers` and `variants`
- Read and write Hornresp files, export FRD, ZMA, CSV and AKABAK script
- Command line tool `ohd` with up to 1,000,000 variants per call, and an MCP server for AI assistants. Commands and output are English, help and messages English or German (`--lang de`)
