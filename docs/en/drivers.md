# Adding drivers

**English** | [Deutsch](../de/treiber.md)

**Just for you:** on the “Drivers” page of the app, click “Custom driver”. These drivers stay on your computer.

**For everyone:** the database is the file [`app/assets/daten/treiberdatenbank.json`](../../app/assets/daten/treiberdatenbank.json). Each driver is one line. Add a line and send it as a pull request, or post the values with their source in an issue. The column names are German and must stay as they are.

```json
{"Hersteller": "Beispiel", "Modell": "18XY100", "Bereich": "PA", "Unterart": "Subwoofer", "Größe (Zoll)": 18, "Nennimpedanz (Ohm)": 8, "AES-Leistung (W)": 1200, "Re (Ohm)": 5.1, "Le (mH)": 1.6, "Bl (Tm)": 24.5, "Sd (cm²)": 1210, "Mms (g)": 210, "Cms (mm/N)": 0.11, "Rms (kg/s)": 6.2, "fs (Hz)": 33, "Qts": 0.33, "Vas (Liter)": 225, "Xmax (mm)": 9, "Quelle": "Beispiel Katalog 2026, Seite 12"}
```

| Column | Meaning |
|---|---|
| `Hersteller`, `Modell`, `Unterart` | manufacturer, model, kind of driver |
| `Größe (Zoll)` | size in inches |
| `Nennimpedanz (Ohm)` | nominal impedance |
| `AES-Leistung (W)` | AES power handling |
| `Quelle` | source |

The other columns use the usual parameter names.

## Rules

- Only technical values from a public datasheet or catalog. No descriptions, no pictures.
- `Quelle` is required: name and year of the catalog or datasheet, with the page if possible.
- Do not guess. Leave out what the datasheet does not say.
- Required: `Hersteller`, `Modell`, `Bereich`, `Größe (Zoll)` and `Quelle`.
- `Bereich` (use) says what the manufacturer offers the driver for: `HiFi` (also studio and home cinema), `PA` (also public address), `Car-HiFi` (car audio) or `Instrumente` (guitar, bass). If there are several, list them in this order with a comma: `"PA, Instrumente"`. Only enter what the datasheet or product page really says.
- If a model comes in several impedances, each gets its own line. The 8 ohm version keeps the model name, the others are named like `18LW2600 4 Ohm`.
- Cone drivers belong under `Konus`, coaxial drivers under `Koax`.

The app can only calculate with a driver once `Re`, `Bl`, `Sd`, `Mms` or `Mmd`, `Cms`, `Rms`, `Xmax` and `AES-Leistung` are there too. Other entries stay in the file but do not appear in the app. If the datasheet lacks `Cms` or `Rms`, you may enter the value calculated from other datasheet values as `Cms gerechnet (mm/N)` or `Rms gerechnet (kg/s)`.

## Mounting dimensions

All optional, in mm. Columns are named like `Lochkreis (mm)`. `Eigenvolumen (Liter)` (driver displacement) and `Gewicht (kg)` (weight) go with them.

| Column | Meaning |
|---|---|
| `Außenmaß` | largest printed flange size, for square frames often the side |
| `Breite`, `Höhe` | for square or flattened frames |
| `Lochkreis` | diameter through the hole centers, for slots the middle |
| `Lochbild` | hole spacing as text, for example `"75 x 75"`, if there is no circle |
| `Löcher` | number of screw holes, without “(mm)” |
| `Lochgröße` | diameter, for slots the width |
| `Langloch` | length of the slot |
| `Senkung` | countersink diameter |
| `Schrauben` | recommended screw as text, for example `"M8"`, without “(mm)” |
| `Ausschnitt` | cutout recommended by the manufacturer |
| `Ausschnitt hinten` | the same for rear mounting |
| `Korbdurchmesser` | basket behind the flange, must fit through the cutout |
| `Einbautiefe` | depth from the back of the flange |
| `Gesamttiefe` | depth including the flange |
| `Flanschdicke` | flange thickness, with gasket for some manufacturers |
| `Magnetdurchmesser`, `Magnethöhe` | widest part at the back of the motor (magnet, cover or basket) and its height |

If the dimensions come from a different place than the other values, `Herkunft der Maße` says so. If the cutout is missing, or smaller than the basket according to the manufacturer, the search uses the basket diameter. If the mounting depth is missing, it uses the overall depth.

Check: `cd app`, then `flutter test test/treiberdatenbank_test.dart`.
