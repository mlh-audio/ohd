<div align="center">

<a href="https://mlh-audio.github.io/open-horn-designer/de/"><img src="docs/images/de/website.webp" alt="Die Webseite von Open Horn Designer: Startseite, Vorführungen der Suche und ein Gespräch mit einer KI"></a>

### [Alle Vorführungen auf der Webseite ansehen](https://mlh-audio.github.io/open-horn-designer/de/)

<img src="docs/images/logo.svg" width="96" alt="">

# Open Horn Designer

**Findet passende Treiber, optimiert die Maße und simuliert die Box, bevor du sie baust.**

Basshörner, Tapped Horns, Paraflex und Subwoofer. Eine kostenlose Hornresp-Alternative für Mac, Windows und Linux.

[English](README.md) | **Deutsch**

[![Tests](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml/badge.svg?branch=main)](https://github.com/mlh-audio/open-horn-designer/actions/workflows/bauen.yml)
[![Lizenz: GPL-3.0](https://img.shields.io/badge/Lizenz-GPL--3.0-5A93E0)](LICENSE)
![Windows, Mac und Linux](https://img.shields.io/badge/f%C3%BCr-Windows%20%7C%20Mac%20%7C%20Linux-5A93E0)

[![Für Mac laden](https://img.shields.io/badge/F%C3%BCr%20Mac%20laden-.dmg-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer.dmg)
[![Für Windows laden](https://img.shields.io/badge/F%C3%BCr%20Windows%20laden-.exe-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-setup.exe)
[![Für Linux laden](https://img.shields.io/badge/F%C3%BCr%20Linux%20laden-.AppImage-5A93E0?style=for-the-badge)](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-x86_64.AppImage)

[Laden](#laden) · [Suche](#finde-die-passende-box) · [Frag eine KI](#frag-eine-ki) · [Funktionen](#was-die-app-sonst-noch-kann) · [Feedback](#feedback) · [Anleitung](docs/de/anleitung.md) · [Befehlszeile und KI](docs/de/automatisierung.md) · [Mitmachen](CONTRIBUTING.md#deutsch)

</div>

![Entwurfsseite mit einem Basshorn und seiner Pegelkurve](docs/images/de/design.png)

- **Findet die Box für dich:** Trag ein, was sie können muss, und du bekommst mehrere baubare Vorschläge
- **20 Bauformen:** geschlossen, Bassreflex, Passivmembran, Bandpass, Transmission Line, Basshorn, Tapped Horn, Compound Horn, Paraflex und mehr
- **1975 Treiber** von 33 Herstellern wie 18 Sound, B&C, Celestion, Dayton Audio, FaitalPRO, RCF, SB Acoustics und Scan-Speak, sofort benutzbar
- **Gegen Hornresp validiert:** [dieselben Boxen in beiden Programmen berechnet und verglichen](#wie-genau-ist-das)
- **Eine Million Varianten in Sekunden** auf der Befehlszeile
- **Arbeitet mit KI:** Über den eingebauten MCP-Server suchen, optimieren und vergleichen Claude und andere Assistenten Boxen für dich, [so sieht das aus](#frag-eine-ki)
- Kostenlos, quelloffen, läuft ohne Internet, auf Deutsch und Englisch

> **Vorschau, Version 0.1:** Die App ist noch in Arbeit, und [dein Feedback](#feedback) ist sehr willkommen.
>
> Gefällt dir das Projekt? Ein ⭐ oben rechts auf dieser Seite hilft anderen, es zu finden.

## Laden

- **Mac (ab macOS 12, Intel und Apple-Chips):** [open-horn-designer.dmg](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer.dmg) laden, öffnen und die App in „Programme“ ziehen
- **Windows (64 Bit):** [open-horn-designer-setup.exe](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-setup.exe) laden, öffnen und dem Installationsprogramm folgen
- **Linux (64-Bit-PC):** [open-horn-designer-x86_64.AppImage](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/open-horn-designer-x86_64.AppImage) laden, mit Rechtsklick unter „Eigenschaften“ als Programm ausführbar machen (oder `chmod +x`) und öffnen. Eine Installation ist nicht nötig

### Beim ersten Start kommt eine Warnung

Mac und Windows warnen vor Programmen, deren Entwickler sie nicht kennen. Die Anmeldung als Entwickler kostet Geld, und dieses Projekt ist kostenlos. Die Meldung heißt nicht, dass etwas Schädliches gefunden wurde. Lade die App trotzdem nur von dieser Seite. Nach dem ersten Start öffnet sie sich normal, nach einem Update kann die Warnung wiederkommen.

<details>
<summary><b>Mac: So öffnest du die App</b></summary>

<img src="docs/images/warning-mac.png" width="220" alt="Meldung auf dem Mac: „Open Horn Designer“ kann nicht geöffnet werden, weil Apple es nicht prüfen kann">

1. Auf „OK“ oder „Fertig“ klicken, nicht auf „In den Papierkorb legen“. Je nach macOS-Version sieht die Meldung etwas anders aus.
2. Systemeinstellungen öffnen, „Datenschutz & Sicherheit“ wählen und nach unten scrollen.
3. Auf „Dennoch öffnen“ klicken und bestätigen.

</details>

<details>
<summary><b>Windows: So öffnest du die App</b></summary>

<img src="docs/images/warning-windows-1.png" width="300" alt="Meldung von Windows: Der Computer wurde durch Windows geschützt, mit dem Link More info"> <img src="docs/images/warning-windows-2.png" width="300" alt="Dieselbe Meldung nach dem Klick, mit dem Knopf Run anyway">

1. Auf „Weitere Informationen“ klicken (englisch: „More info“).
2. Auf „Trotzdem ausführen“ klicken („Run anyway“).

</details>

Die Befehlszeile und alle Versionen liegen unter [Releases](https://github.com/mlh-audio/open-horn-designer/releases). Die App meldet sich, wenn es eine neue Version gibt. Du kannst sie auch [selbst bauen](app/README.md).

Die App ist noch nicht bei Microsoft oder Apple angemeldet. Darum warnen beide Systeme beim ersten Start. Die [Anleitung](docs/de/anleitung.md#installieren) zeigt, was du anklickst.

Danach: Bauform wählen, Treiber aussuchen, Regler schieben. Die Kurve folgt sofort.

## Finde die passende Box

![Bildschirmaufnahme: Vorgaben für ein Tapped Horn eintragen, die Suche findet vier Vorschläge, einer wird übernommen](docs/images/de/search.gif)

Die meisten Simulatoren rechnen die Box, die du eingibst. Dieser findet sie auch. Sag, was die Box können muss: Frequenzbereich, Volumen, Pegel, Welligkeit, Luftgeschwindigkeit, Impedanz. Die Suche liefert mehrere Vorschläge, die **alle Vorgaben einhalten und sich bauen lassen**, vom lautesten bis zum kleinsten.

In der Aufnahme schrumpft ein Tapped Horn für einen B&C 15DS100ND von 326 auf 125 Liter. Die Welligkeit zwischen 40 und 100 Hz sinkt von 6,9 auf 1,2 dB, und der Maximalpegel ist nur 0,8 dB niedriger.

| Womit du anfängst | Was du benutzt | Was du bekommst |
|---|---|---|
| **Du hast einen Treiber** | Optimieren | Maße dazu, bis zu fünf verschiedene Vorschläge |
| **Du suchst einen Treiber** | Passende Treiber finden | für jeden der 1975 Treiber eine eigene Box nach deinen Vorgaben, davon die zehn besten Kombinationen |
| **Deine Box steht schon fest** | Maße festhalten | die besten Treiber für genau diese Abmessungen, auf Wunsch nur solche, die zu Ausschnitt und Einbautiefe passen |

Was die Suche besonders macht:

- **Sie kennt die Bauformen.** Jede hat eigene Regeln: Der Treiber passt in seine Kammer, Ports werden nicht zu lang, Hörner öffnen sich deutlich. Die Maße sind auf baubare Werte gerundet.
- **Sie sagt, was die Box bremst:** Hub, Wärme oder Endstufe, und bei welcher Frequenz.
- **Sie zeigt, was eine lockerere Vorgabe bringt,** zum Beispiel 1,5 dB für 225 statt 150 Liter.
- **Geht es nicht, sagt sie das** und nennt die Änderung, mit der es klappt.
- **Treiber treten fair an.** Die Endstufe zählt als Leistung je Treiber, ein 4-Ohm-Treiber gewinnt also nicht nur wegen seiner Impedanz.

![Zehn Treiber für ein fertiges Tapped Horn im Vergleich mit dem jetzigen](docs/images/de/keep-dimensions.png)

*Maße festhalten: zehn Treiber in einem fertigen Tapped Horn, darunter der jetzige.*

Die Bauregeln sind Erfahrungswerte, und wie sich ein Horn falten lässt, prüft die Suche nicht. Mehr steht in der [Anleitung](docs/de/anleitung.md#optimieren).

## Frag eine KI

Die Befehlszeile `ohd` ist auch ein [MCP](https://modelcontextprotocol.io)-Server mit 25 Werkzeugen. Claude, andere KI-Assistenten und auch Modelle auf deinem eigenen Rechner benutzen damit dieselbe Suche wie die App. Du beschreibst mit eigenen Worten, was du brauchst, der Assistent wählt die Werkzeuge, und die Zahlen kommen aus dem Rechenkern.

![Gespräch: drei Fragen zu einem PA-Subwoofer, die benutzten Werkzeuge und die Antworten mit Tabellen](docs/images/de/ask-ai.gif)

Das ist ein echter Ablauf, nur die Antworten und Wartezeiten sind gekürzt. Der Assistent

1. entwirft mit jedem von 1154 PA-Treibern die lauteste Box, einmal als Tapped Horn und einmal als Bassreflex,
2. erkennt, dass 125 dB ab 35 Hz nicht in 120 Liter passen, und nennt zwei Auswege,
3. findet Maße für den Treiber, den du schon hast, sucht Ersatz mit gleichem Ausschnitt und speichert die Box als Hornresp-Datei.

<details>
<summary><b>Alle Aufrufe in diesem Gespräch</b></summary>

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

`compare` liefert die Kurven auch als Bild, das dir der Assistent zeigen kann:

![Pegel, Maximalpegel, Impedanz und Hub desselben Tapped Horns mit zwei Treibern](docs/images/ask-ai-curves.png)

Maximum heißt in den Antworten: So laut wird die Box überall von 40 bis 100 Hz, in 1 m, simuliert. `env.umax` ist die Spannung der Endstufe für 1000 W am Gleichstromwiderstand des Treibers.

</details>

Der Server läuft auf deinem Rechner und öffnet keinen Netzwerkanschluss.

### So richtest du es ein

1. **Laden:** [ohd-mac.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-mac.zip), [ohd-windows.zip](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-windows.zip) oder [ohd-linux.tar.gz](https://github.com/mlh-audio/open-horn-designer/releases/latest/download/ohd-linux.tar.gz) auspacken und den Ordner `ohd` in deinen Benutzerordner ziehen. Auf dem Mac musst du das Programm einmal [erlauben](docs/de/automatisierung.md#installieren).
2. **Verbinden:** In Claude Code reicht ein Befehl im Terminal. Für Claude Desktop trägst du den Pfad einmal [in die Einstellungen ein](docs/de/automatisierung.md#in-claude-einrichten).

   Mac und Linux:

   ```sh
   claude mcp add --scope user ohd -- ~/ohd/ohd mcp
   ```

   Windows, in PowerShell:

   ```powershell
   claude mcp add --scope user ohd -- "$HOME\ohd\ohd.exe" mcp
   ```
3. **Fragen:** Claude neu starten und loslegen.

**Lieber eine lokale KI?** Mit Programmen wie [Jan](https://docs.jan.ai/desktop/integrations/mcp-servers) (quelloffen) oder [LM Studio](https://lmstudio.ai/docs/app/mcp) läuft das Modell auf deinem eigenen Rechner. [So richtest du es ein](docs/de/automatisierung.md#mit-einer-ki-auf-deinem-rechner). Kleine Modelle tun sich mit den vielen Werkzeugen schwerer.

Das kannst du noch fragen:

> Welcher 12-Zöller spielt in 80 Litern Bassreflex am tiefsten und schafft noch 115 dB?

> Lies diese Hornresp-Datei und mach die Box 20 Prozent kleiner. Was verliere ich?

> Ich habe den Plan einer fertigen Box. Welche Treiber gehen statt des originalen?

Alle Werkzeuge und andere KI-Programme: [Befehlszeile und KI](docs/de/automatisierung.md).

## Was die App sonst noch kann

### Maße ändern und sofort sehen, was passiert

![Bildschirmaufnahme: Volumen und Port einer Bassreflexbox ändern, Kurve und Kennzahlen folgen](docs/images/de/sliders.gif)

Zieh an einem Regler oder tipp die genaue Zahl ein. Kurve und Kennzahlen bleiben dabei immer im Blick. „Festhalten“ lässt die bisherige Kurve stehen, hier in Orange.

Die App zeigt Pegel, Maximalpegel, Impedanz, Auslenkung, Luftgeschwindigkeit, Gruppenlaufzeit und mehr. Dazu kommen Filter, passive Weiche, Dämmstoff sowie mehrere Treiber und Boxen. Hinweise melden, wenn etwas kritisch wird, zum Beispiel zu schnelle Luft im Port.

### Unter den Grenzwerten bleiben

![Pegel und darunter die Luftgeschwindigkeit im Port mit gestrichelten Linien bei 17 und 10 m/s](docs/images/de/limits.png)

Ein zweites Diagramm zeigt zum Beispiel die Luft im Port direkt unter dem Pegel. Gestrichelte Linien markieren übliche Richtwerte, hier 17 m/s für PA und 10 m/s für HiFi. Auch für Auslenkung und Gruppenlaufzeit gibt es solche Linien.

### Boxen vergleichen

![Drei Entwürfe in einem Diagramm](docs/images/de/compare.png)

Leg deine Entwürfe übereinander oder lade gemessenen Pegel und gemessene Impedanz über die Rechnung, zum Beispiel aus REW.

### Treiber vergleichen

![Vier Treiber in derselben Bassreflexbox mit Kurven und Tabelle](docs/images/de/compare-drivers.png)

Setz bis zu sechs weitere Treiber in dieselbe Box, mit Kurven und Zahlen nebeneinander. Grün ist der beste Wert je Spalte.

### Favoriten

![Treiberliste, nur mit den drei Favoriten](docs/images/de/favorites.png)

Markier Treiber mit einem Stern, zum Beispiel alle, die du schon besitzt. Auf Wunsch sucht die App nur unter ihnen. `ohd` und KI-Assistenten benutzen dieselbe Liste.

### 1975 Treiber mit Datenblattwerten

![Treiberdatenbank mit der Kurve des gewählten Treibers im eigenen Entwurf](docs/images/de/drivers.png)

Klick einen Treiber an, und die Kurve zeigt ihn in deiner Box, noch bevor du ihn übernimmst.

| Hersteller | Treiber | Hersteller | Treiber | Hersteller | Treiber |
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

Bei jedem Treiber stehen die Datenblattwerte und die Einbaumaße, soweit der Hersteller sie nennt, mit Quelle. Dazu steht, wofür der Hersteller ihn anbietet: HiFi (687), PA (1288), Car-HiFi (161) oder Instrumente (87). Manche Treiber gehören zu mehreren Bereichen. Was du nicht brauchst, schaltest du ab, dann übergeht es die automatische Suche. **Die Datenbank wächst weiter.** Eigene Treiber kannst du in der App anlegen oder [für alle ergänzen](docs/de/treiber.md).

### Dateien austauschen

Liest und schreibt Hornresp-Dateien. Exportiert Pegel (FRD) und Impedanz (ZMA) für VituixCAD und REW, Kurven als CSV und ein AKABAK-Skript.

### Paraflex

Die vier Paraflex-Arten PH1 bis PH4 sind wie in Hornresp eingebaut, mit jedem Abschnitt, jeder Länge, allen drei Trichterformen von Hornresp und Dämmstoff in jedem Abschnitt. Für eine erste Idee gibt es auch eine vereinfachte Paraflex.

Name und Konstruktionen stammen von Matthew Morgan J. und der [High Order Quarterwave Society](https://github.com/High-Order-Quarterwave-Society). Ihre Baupläne sind nicht Teil dieses Projekts.

## Du kommst von Hornresp?

Hornresp ist ein Windows-Programm, eine Mac-Version gibt es nicht. Open Horn Designer ist eine unabhängige Alternative, die direkt auf macOS und Linux läuft, ohne Windows. Deine Exportdateien aus Hornresp kann die App öffnen und auch schreiben.

## Wie genau ist das?

Der Rechenkern wurde gegen [Hornresp](http://www.hornresp.net/) validiert, den bekannten Hornsimulator von David McBean. **Wir haben dieselben Boxen in beiden Programmen berechnet. So weit liegt der Pegel höchstens auseinander:**

| Verglichen mit Hornresp | Größte Abweichung |
|---|---|
| Hörner, geschlossen, Bassreflex, Passivmembran, Paraflex | 0,05 dB |
| Die meisten Bandpässe, Dämmstoff im Horn | 0,1 dB |
| Bandpass 6. Ordnung in Reihe und 8. Ordnung parallel | 0,35 dB, an einer schmalen Resonanz über 490 Hz |

Auch Filter, Weiche, Spule mit Verlusten und ähnliche Zusätze sind verglichen. Die meisten Abweichungen bleiben dort unter 0,02 dB. Der Rest bleibt unter 0,45 dB, vor allem dort, wo Hornresp bekannt anders rechnet.

Die vier Paraflex-Arten PH1 bis PH4 stimmen auf 0,001 dB überein, mit Dämmstoff in den hinteren Abschnitten auf 0,01 dB.

Das solltest du wissen:

- **Alle Ergebnisse sind simuliert, nicht gemessen.** Wie Hornresp rechnet der Kern in 1D, und gemessen ist noch keine der Boxen. Miss die fertige Box nach, bevor du sie voll belastest.
- Bei drei seltenen Bandpässen ist der Vergleich eingeschränkt: Zwei sind nur über die Impedanz geprüft, einer gar nicht, weil die Ausgabe von Hornresp dort selbst nicht plausibel war.
- Traktrix, OS-Waveguide, mehrere Ports und die vereinfachte Paraflex sind nicht mit Hornresp verglichen.
- Dämmstoff in Kammern, Bündelung, Klirr der Luft, Leistungskompression und Raumeinfluss sind Schätzungen.
- 1D passt gut im Bass, solange die Kanäle schmal gegen die Wellenlänge sind. Faltungen und genaue Abstrahlung brauchen eine 3D-Rechnung.

## Befehlszeile

```sh
# 18-Zöller mit hoher Belastbarkeit und viel Hub finden
ohd search-drivers --inch 18 --rules "aes_w>=1200" "xmax_mm>=12"

# Bassreflexbox mit 180 Litern und 35 Hz anlegen und rechnen
ohd new-design br "B&C 18DS115" sub18 --set br.vb=180 --set br.fb=35
ohd simulate sub18 --image

# Die beste Box für einen Treiber: 35 bis 100 Hz in höchstens 200 Litern
ohd optimize sub18 --from 35 --to 100 --volume-max 200

# Der beste 12-Zöller für eine Box mit 80 Litern, die 115 dB schafft
ohd find-drivers --type br --inch 12 --goal low --from 45 --to 120 --volume-max 80 --spl-min 115

# Jeden 18-Zöller in 7 Volumen und 18 Abstimmungen probieren, lauteste zuerst
ohd variants sub18 --inch 18 --grid br.vb=100:250:25 --grid br.fb=28:45:1 --rules "ripple_db<=4" --sort=-max_spl_db
```

Befehle und Angaben sind englisch, Hilfe und Meldungen gibt es mit `--lang de` auf Deutsch. Mit `--json` wird die Ausgabe für Skripte lesbar. Alles Weitere steht unter [Befehlszeile und KI](docs/de/automatisierung.md).

### Eine Million Varianten in Sekunden

Wenn du lieber nach eigenen Regeln suchst, probiert `variants` alles durch. Hier eine Million Bassreflexboxen für einen 18-Zöller, übrig bleiben die mit wenig Welligkeit und leisen Ports:

![Terminal mit der Suche und dem Ergebnis nach 17 Sekunden](docs/images/terminal.gif)

Zeit für 1.000.000 zufällige Varianten mit je 170 Frequenzen, gemessen auf einem Cloud-Rechner mit 4 Kernen (Intel Xeon, 2,3 GHz):

| Bauform | Zeit |
|---|---|
| Geschlossen | rund 15 s |
| Bassreflex | rund 25 s |
| Basshorn | rund 25 s |

Die Zeit hängt von deinem Rechner ab und davon, wie viele Maße du veränderst.

## Feedback

Open Horn Designer ist noch in Arbeit. Schreib uns, was nicht stimmt, was fehlt und was dir gefällt: Davon hängt ab, was als Nächstes kommt.

In der App klickst du unten links auf „Feedback“, schreibst deine Nachricht und wählst GitHub oder E-Mail. Die App-Version und dein System stehen schon drin, und abgeschickt wird erst, wenn du selbst auf Senden klickst.

![Bildschirmaufnahme: In der App „Feedback“ öffnen, „Idee“ wählen und eine Nachricht schreiben](docs/images/de/feedback.gif)

Ohne App geht es auch: [auf GitHub](https://github.com/mlh-audio/open-horn-designer/issues/new/choose) oder per E-Mail an openspeakertools@gmail.com.

## Mitmachen

Fehler, Ideen, Treiber und Übersetzungen sind willkommen, auf Deutsch oder Englisch. Treiber und Sprachen gehen ohne Programmieren: siehe [CONTRIBUTING.md](CONTRIBUTING.md#deutsch).

| Ordner | Inhalt |
|---|---|
| [`app`](app/README.md) | die App (Flutter) |
| [`core`](core/README.md) | Rechenkern, Befehlszeile `ohd` und MCP-Server (Dart) |
| [`docs`](docs) | Anleitungen auf Deutsch und Englisch |
| [`website`](website/README.md) | die Webseite |

Was sich geändert hat: [CHANGELOG.md](CHANGELOG.md)

## Lizenz

[GPL-3.0](LICENSE). Schriften und Bibliotheken: [fremde Bestandteile](docs/THIRD-PARTY.md).

Teil der Open Speaker Tools. Dieses Projekt ist unabhängig von Hornresp und den genannten Herstellern.
