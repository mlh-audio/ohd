# Treiber ergänzen

[English](../en/drivers.md) | **Deutsch**

**Nur für dich:** In der App auf der Seite „Treiber“ auf „Eigener Treiber“ klicken. Diese Treiber bleiben auf deinem Rechner.

**Für alle:** Die Datenbank ist die Datei [`app/assets/daten/treiberdatenbank.json`](../../app/assets/daten/treiberdatenbank.json). Jeder Treiber ist eine Zeile. Häng eine Zeile an und schick sie als Pull Request, oder schreib die Werte mit Quelle in ein Issue.

```json
{"Hersteller": "Beispiel", "Modell": "18XY100", "Bereich": "PA", "Unterart": "Subwoofer", "Größe (Zoll)": 18, "Nennimpedanz (Ohm)": 8, "AES-Leistung (W)": 1200, "Re (Ohm)": 5.1, "Le (mH)": 1.6, "Bl (Tm)": 24.5, "Sd (cm²)": 1210, "Mms (g)": 210, "Cms (mm/N)": 0.11, "Rms (kg/s)": 6.2, "fs (Hz)": 33, "Qts": 0.33, "Vas (Liter)": 225, "Xmax (mm)": 9, "Quelle": "Beispiel Katalog 2026, Seite 12"}
```

## Regeln

- Nur technische Werte aus einem öffentlichen Datenblatt oder Katalog. Keine Beschreibungstexte, keine Bilder.
- `Quelle` ist Pflicht: Name und Jahr des Katalogs oder Datenblatts, möglichst mit Seite.
- Nichts raten. Was im Datenblatt fehlt, bleibt weg.
- Pflicht sind `Hersteller`, `Modell`, `Bereich`, `Größe (Zoll)` und `Quelle`.
- `Bereich` nennt, wofür der Hersteller den Treiber anbietet: `HiFi` (auch Studio und Heimkino), `PA` (auch Beschallung), `Car-HiFi` oder `Instrumente` (Gitarre, Bass). Nennt er mehrere, stehen sie in dieser Reihenfolge mit Komma: `"PA, Instrumente"`. Nur eintragen, was Datenblatt oder Produktseite wirklich sagen.
- Gibt es ein Modell mit mehreren Impedanzen, bekommt jede eine eigene Zeile. Die 8-Ohm-Fassung behält den Modellnamen, die anderen heißen zum Beispiel `18LW2600 4 Ohm`.
- Konustreiber stehen unter `Konus`, Koaxialtreiber unter `Koax`.

Rechnen kann die App mit einem Treiber erst, wenn auch `Re`, `Bl`, `Sd`, `Mms` oder `Mmd`, `Cms`, `Rms`, `Xmax` und `AES-Leistung` da sind. Andere Einträge bleiben in der Datei, erscheinen aber nicht in der App. Fehlt `Cms` oder `Rms` im Datenblatt, darf der aus anderen Datenblattwerten berechnete Wert unter `Cms gerechnet (mm/N)` oder `Rms gerechnet (kg/s)` stehen.

## Einbaumaße

Alle freiwillig, in mm. Die Spalten heißen zum Beispiel `Lochkreis (mm)`. Dazu kommen `Eigenvolumen (Liter)` und `Gewicht (kg)`.

| Spalte | Bedeutung |
|---|---|
| `Außenmaß` | größtes Maß des Flansches, das gedruckt ist, bei eckigen Körben oft die Seite |
| `Breite`, `Höhe` | bei eckigen oder abgeflachten Körben |
| `Lochkreis` | Durchmesser durch die Lochmitten, bei Langlöchern die Mitte |
| `Lochbild` | Lochabstand als Text, zum Beispiel `"75 x 75"`, wenn es keinen Kreis gibt |
| `Löcher` | Zahl der Schraublöcher, ohne „(mm)“ |
| `Lochgröße` | Durchmesser, bei Langlöchern die Breite |
| `Langloch` | Länge des Langlochs |
| `Senkung` | Durchmesser der Senkung |
| `Schrauben` | empfohlene Schraube als Text, zum Beispiel `"M8"`, ohne „(mm)“ |
| `Ausschnitt` | vom Hersteller empfohlenes Loch im Brett |
| `Ausschnitt hinten` | dasselbe für den Einbau von hinten |
| `Korbdurchmesser` | Korb hinter dem Flansch, muss durch den Ausschnitt passen |
| `Einbautiefe` | Tiefe ab Flanschrückseite |
| `Gesamttiefe` | Tiefe mit Flansch |
| `Flanschdicke` | Dicke des Flansches, je nach Hersteller mit Dichtung |
| `Magnetdurchmesser`, `Magnethöhe` | dickste Stelle hinten am Antrieb (Magnet, Abdeckung oder Korb) und seine Höhe |

Stammen die Maße aus einer anderen Stelle als die übrigen Werte, steht das in `Herkunft der Maße`. Die Suche nimmt den Korbdurchmesser, wenn der Ausschnitt fehlt oder laut Hersteller kleiner als der Korb ist, und für die Einbautiefe ersatzweise die Gesamttiefe.

Prüfen: `cd app`, dann `flutter test test/treiberdatenbank_test.dart`.
