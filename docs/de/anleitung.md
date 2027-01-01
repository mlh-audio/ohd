# Anleitung

[English](../en/manual.md) | **Deutsch**

Der Open Horn Designer rechnet, wie eine Bassbox oder ein Horn klingen wird, bevor du sie baust. Du wählst Bauform und Treiber, stellst die Maße ein und siehst sofort den Pegel.

Alle Ergebnisse sind **gerechnet, nicht gemessen**. Die Rechnung ist eindimensional: Sie passt gut im Bass, solange die Kanäle schmal gegen die Wellenlänge sind. Miss die fertige Box nach, bevor du sie voll belastest.

## Installieren

Die fertigen Pakete liegen unter [Releases](https://github.com/mlh-audio/open-horn-designer/releases). Die App ist noch nicht bei Apple oder Microsoft angemeldet. Darum warnen beide Systeme beim ersten Start. Lade sie nur von dieser Seite.

### Windows (64 Bit)

1. `open-horn-designer-setup.exe` laden und öffnen.
2. Meldet Windows „Der Computer wurde durch Windows geschützt“: auf „Weitere Informationen“ klicken, dann auf „Trotzdem ausführen“.
   <img src="../images/warning-windows-1.png" width="300" alt="Meldung von Windows: Der Computer wurde durch Windows geschützt, mit dem Link More info"> <img src="../images/warning-windows-2.png" width="300" alt="Dieselbe Meldung nach dem Klick, mit dem Knopf Run anyway">
3. Dem Installationsprogramm folgen. Administratorrechte sind nicht nötig. Danach steht die App im Startmenü.

Entfernen kannst du sie in den Windows-Einstellungen unter „Apps“. Deine Entwürfe bleiben dabei erhalten.

Ohne Installation: `open-horn-designer-windows.zip` laden, mit Rechtsklick „Alle extrahieren“ und dann `open_horn_designer.exe` öffnen.

Ist die „Intelligente App-Steuerung“ von Windows 11 eingeschaltet, kann Windows die App ganz sperren.

### Mac (ab macOS 12)

1. `open-horn-designer.dmg` laden und öffnen.
2. „Open Horn Designer“ auf den Ordner „Applications“ daneben ziehen. Das ist dein Ordner „Programme“.
3. Die App öffnen. macOS blockiert sie, je nach Version sieht die Meldung etwas anders aus. Schließ das Fenster, aber nicht mit „In den Papierkorb legen“.
   <img src="../images/warning-mac.png" width="220" alt="Meldung auf dem Mac: „Open Horn Designer“ kann nicht geöffnet werden, weil Apple es nicht prüfen kann">
4. Systemeinstellungen öffnen, „Datenschutz & Sicherheit“ wählen, nach unten scrollen und „Dennoch öffnen“ klicken.
5. Noch einmal bestätigen. Danach startet die App normal. Nach einem Update kann die Warnung wiederkommen, auch unter Windows.

### Linux (64 Bit, x86)

1. `open-horn-designer-x86_64.AppImage` laden. Das ist eine einzelne Datei, installiert wird nichts.
2. Ausführen erlauben: Rechtsklick, „Eigenschaften“ und dort „Als Programm ausführbar“ einschalten (heißt je nach Oberfläche etwas anders). Oder im Terminal: `chmod +x open-horn-designer-x86_64.AppImage`.
3. Doppelklicken.

Nötig ist ein System ab 2022, zum Beispiel Ubuntu 22.04, Debian 12 oder ein aktuelles Fedora oder Arch, und GTK 3, das die üblichen Oberflächen schon mitbringen. Passiert nichts, starte die Datei im Terminal, dann siehst du die Meldung. Geht es darin um FUSE, hänge `--appimage-extract-and-run` an. Fehlt `libGLESv2.so.2`, installiere das Paket `libgles2` (Debian, Ubuntu) oder `libglvnd-gles` (Fedora).

## Sprache

Die App startet in der Sprache deines Systems, wenn es sie gibt, sonst auf Englisch. Umstellen kannst du sie unter „Einstellungen“ bei „Sprache“. Namen deiner Entwürfe und der bisherige Verlauf bleiben, wie sie sind.

Eine weitere Sprache ergänzen: [Sprache ergänzen](sprachen.md).

## Der erste Entwurf

![Entwurfsseite](../images/de/design.png)

1. Links auf „Neu“ klicken und eine Bauform wählen. Du kannst sie später oben in der Leiste wechseln, weitere Formen stehen unter „Weitere“.
2. Unter „Treiber“ auf „Wechseln“ klicken und einen Treiber aussuchen. Rechts siehst du vor dem Übernehmen, wie sich die Kurve mit ihm ändert. Mit den Pfeiltasten blätterst du durch die Liste.
3. Die Regler unter „Maße“ bewegen oder die Zahl direkt eintippen: anklicken, tippen, Enter. Diagramm und Kennzahlen bleiben dabei im Blick, hinter jeder Kennzahl steht der Wert vorher.
4. Auf die Hinweise oben achten. Dort steht zum Beispiel, wenn die Luft im Port zu schnell wird.

Alle Entwürfe werden automatisch gespeichert.

## Was wo ist

| Stelle | Was du dort machst |
|---|---|
| Regler | die wichtigsten Maße der Bauform |
| Alle Werte | jedes einzelne Maß, Treiberwerte, Dämmstoff, Raum, Endstufe |
| Filter | aktive Filter und passive Weiche |
| Diagramme | Pegel, Impedanz, Auslenkung, Maximalpegel. Unter „Mehr“ stehen weitere |
| Zweites Diagramm | zwei Diagramme gleichzeitig sehen, zum Beispiel Pegel und Auslenkung |
| Festhalten | die aktuelle Kurve stehen lassen und weiter ändern. Die Kennzahlen vergleichen dann mit ihr |
| Springen zu | unter „Alle Werte“ und „Filter“ direkt zu einem Feld |
| Messung laden | gemessenen Pegel (zum Beispiel FRD aus REW) oder gemessene Impedanz (zum Beispiel ZMA aus REW oder DATS) über die Rechnung legen. Danach stehen unter „Messung“ Versatz und Entfernen |
| Form des Ports | bei Bassreflex und Bandpass 4. Ordnung: rund mit Durchmesser oder eckig mit Breite und Höhe |
| Verlauf | zu einem früheren Stand zurückspringen |
| Klick auf den Namen des gewählten Entwurfs (links) | umbenennen, Enter übernimmt, Esc bricht ab |
| Rechtsklick auf einen Entwurf | umbenennen, duplizieren, löschen |

### Kennzahlen

| Name | Bedeutung |
|---|---|
| Unten bis (−3 dB) | tiefste Frequenz, die die Box noch laut genug spielt |
| Pegel im Mittel | Lautstärke bei 2,83 V in 1 m Abstand |
| Welligkeit | wie stark der Pegel zwischen 60 und 150 Hz schwankt, weniger ist ruhiger |
| Kleinste Impedanz | wichtig für die Endstufe |
| Maximal bei 50 Hz | lautester Pegel, bevor Hub, Wärme oder Endstufe begrenzen |
| Luft im Port | über etwa 17 bis 20 m/s kann man die Luft hören |

### Messung und Rechnung vergleichen

Die Impedanz ist leicht zu messen und verrät viel. Beim Bassreflex liegt die Abstimmung nah am Tiefpunkt zwischen den beiden Höckern. Liegt er in der Messung tiefer als in der Rechnung, ist der Port in echt etwas zu lang. Enthält die Datei auch die Phase, erscheint sie unter „Impedanzphase“. Pegel und Impedanz lassen sich gleichzeitig laden und werden mit dem Entwurf gespeichert.

### Gestrichelte Linien im Diagramm

| Diagramm | Linie | Bedeutung |
|---|---|---|
| Auslenkung | Xmax | erlaubter Hub des Treibers |
| Luftgeschwindigkeit | 17 m/s und 10 m/s | übliche Richtwerte für PA und HiFi. Darüber kann der Port rauschen, gerundete Kanten vertragen mehr |
| Gruppenlaufzeit | 1/f bis 500 Hz | Faustregel für den Bass: eine Schwingung Verzögerung, zum Beispiel 20 ms bei 50 Hz. Gemessene Hörschwellen für so tiefe Töne sind uns nicht bekannt |
| Gruppenlaufzeit | Hörschwelle ab 500 Hz | gemessen von Blauert und Laws (1978) |

Bei der Gruppenlaufzeit zählt der Anstieg zum Bass hin. Ein langer Weg durchs Horn hebt die ganze Kurve an, das hört man nicht.

### Eckiger Port

Breite und Höhe sind Innenmaße je Port. Beim Umschalten bleibt die Fläche gleich. Gerechnet wird er wie ein runder Port mit gleicher Fläche, wie in Hornresp. Zwei Dinge fehlen dabei: Liegt der Schlitz an einer Boxenwand, stimmt er in echt etwas tiefer ab. Und in sehr flachen Schlitzen bremst die Reibung. Plane deshalb Spielraum bei der Länge ein und miss nach. „Optimieren“ behält Anzahl und Breite und sucht Höhe und Länge.

## Werkzeuge

![Optimieren](../images/de/optimize.png)

- **Optimieren** sucht Maße, die deine Vorgaben einhalten, siehe [unten](#optimieren).
- **Passende Treiber finden** sucht umgekehrt den Treiber zur Box, siehe [Treiber](#passende-treiber-finden).
- **Auf den Treiber auslegen** setzt Startmaße nach Lehrbuchformeln.
- **Größe ändern** macht die ganze Box größer oder kleiner.
- **Flächenverlauf und Maße** gibt die Fläche an jeder Stelle des Horns für den Bau aus.
- **Volumen vor der Membran** rechnet den Hohlraum vor dem Konus aus.
- **Schaltbild** zeigt, wie Treiber, Kammern und Kanäle in der Rechnung verbunden sind.

### Optimieren

Bauform und Treiber bleiben gleich, die App ändert nur die Maße.

1. Einsatzbereich eintragen: unten der tiefste Ton, den die Box voll schaffen soll, oben die Trennfrequenz. Nur dort zählen Pegel, Welligkeit und Luft.
2. Grenzen eintragen. Ein leeres Feld heißt egal.
3. Auf „Suchen“ klicken. Nach ein paar Sekunden stehen bis zu fünf Vorschläge neben deinem jetzigen Entwurf: der lauteste, der tiefste, der gleichmäßigste, der kleinste und ein ausgewogener. Sind zwei praktisch gleich, erscheint nur einer.
4. Einen anklicken, Kurve und Maße ansehen und übernehmen. „Rückgängig“ holt die alten Maße zurück.

Darunter steht, was den Pegel begrenzt und welche lockerere Vorgabe wie viel bringt. Gelbe Werte verfehlen eine Vorgabe. Gehen nicht alle Vorgaben zusammen, zeigt die App stattdessen, mit welcher Änderung es ginge.

| Begriff | Bedeutung |
|---|---|
| Pegel | so laut spielt die Box überall im Einsatzbereich mindestens, in 1 m |
| Spielt ab | tiefste Frequenz, bis zu der alle Vorgaben eingehalten sind |
| Luftgeschwindigkeit | schnellste Luft in Ports, Öffnungen und inneren Kanälen bei vollem Pegel |

Die Vorschläge halten auch Regeln für den Bau ein: Der Treiber passt in die Kammer, Ports sind nicht zu lang oder zu groß für sie, Hörner öffnen sich deutlich, und ihre Mündung ist mindestens so groß wie die Membran. Für ein Horn ist eine sehr kleine Box deshalb oft nicht möglich. Das sind Erfahrungswerte. Ob sich das Gehäuse gut falten lässt, prüft die App nicht.

## Vergleichen

![Vergleich](../images/de/compare.png)

Auf der Seite „Vergleich“ hakst du Entwürfe an. Ihre Kurven liegen dann übereinander.

## Treiber

![Treiber](../images/de/drivers.png)

Die Datenbank enthält Datenblattwerte mit Quelle. Mit „Eigener Treiber“ trägst du einen weiteren ein, entweder mit Grundwerten oder mit Thiele-Small-Werten. Vergleiche die Werte vor dem Bau mit dem aktuellen Datenblatt des Herstellers.

Bei jedem Treiber steht, wofür ihn der Hersteller anbietet: HiFi, PA, Car-HiFi oder Instrumente (Gitarre, Bass). Manche gehören zu mehreren Bereichen, ein PA-Tieftöner zum Beispiel auch in Bassboxen. Mit den Knöpfen über der Liste zeigst du nur einen Bereich.

**Favoriten:** Ein Klick auf den Stern merkt sich einen Treiber, zum Beispiel alles, was du schon besitzt. Das geht auch mit eigenen Treibern. Der Knopf „Favoriten“ zeigt nur diese. Im Entwurf stehen sie gleich unter „Wechseln“. Mit „Nur Favoriten“ rechnet „Passende Treiber finden“ nur sie durch, auch abgeschaltete. `ohd` und KI-Assistenten benutzen dieselbe Liste.

**Automatische Suche:** Die Häkchen legen fest, welche Treiber „Passende Treiber finden“ und die Suche mit [`ohd` und KI-Assistenten](automatisierung.md) durchprobieren. Schalte ganze Bereiche ab, einen Hersteller oder einzelne Treiber. Ein Treiber mit mehreren Bereichen bleibt dabei, solange einer davon an ist. Ein einzeln geschalteter Treiber geht vor. Von Hand kannst du weiter jeden Treiber wählen. „Optimieren“ ändert nur die Maße, nicht den Treiber.

### Treiber vergleichen

Prüfe bis zu sechs weitere Treiber im selben Gehäuse. Alle Maße bleiben gleich, auch die Zahl der Treiber in der Box.

1. Im Entwurf beim Treiber auf „Vergleichen“ klicken und einen Favoriten wählen. „Aus allen Treibern wählen“ führt zur ganzen Liste, dort nimmt „Zum Vergleich“ einen Treiber dazu.
2. Die Kurven stehen jetzt im Diagramm, auch während du Maße änderst.
3. „Zahlen vergleichen“ zeigt alle Treiber als Tabelle. „Verwenden“ setzt einen davon in den Entwurf ein.

Ob ein Treiber in den Ausschnitt passt, prüft die App dabei nicht. Der Maximalpegel rechnet mit Xmax aus dem Datenblatt, und das messen die Hersteller verschieden.

### Passende Treiber finden

![Passende Treiber finden](../images/de/find-drivers.png)

Den Knopf findest du auf der Seite „Treiber“ und unter „Werkzeuge“.

1. Bauform, Treibergröße und Zahl der Treiber je Box wählen.
2. Ziel wählen: möglichst laut, ausgewogen, tief, gleichmäßig oder klein.
3. Einsatzbereich und Grenzen eintragen wie beim [Optimieren](#optimieren). Bei „Möglichst tief“ und „Möglichst klein“ lohnt sich ein Mindestpegel, sonst gewinnen oft kleine, leise Treiber.
4. Auf „Suchen“ klicken. Die App passt die Maße an jeden eingeschalteten Treiber einzeln an. Alle Treiber zusammen dauern je nach Rechner etwa eine halbe bis ganze Minute.
5. Einen der besten anklicken, Kurve und Maße ansehen und als neuen Entwurf anlegen.

Die Suche beginnt bei den Maßen deines offenen Entwurfs und übernimmt Raumwinkel und Luftwerte. Filter und Weiche rechnen nicht mit. Damit Hersteller vergleichbar sind, zählt Xmax nach einer gemeinsamen Regel, sofern dieser Wert bekannt ist. Im fertigen Entwurf steht der Wert aus dem Datenblatt, der Pegel kann deshalb etwas abweichen.

„Endstufe je Treiber höchstens“ gilt in Watt und für jede Impedanz gleich. So gewinnt kein 4-Ohm-Treiber nur, weil er aus derselben Spannung mehr Leistung zieht. Bleibt das Feld leer, begrenzt die Endstufe nicht.

#### Treiber für einen fertigen Plan

Du hast einen Plan oder eine Hornresp-Datei und suchst dafür einen Treiber:

1. Plan als Entwurf anlegen: Maße eingeben oder Hornresp-Datei öffnen. Als Treiber den aus dem Plan wählen oder einen ähnlichen.
2. In „Passende Treiber finden“ den Haken „Maße festhalten, für fertige Pläne“ setzen. Jetzt tauscht die App nur den Treiber.
3. „Ausschnitt höchstens“ und „Einbautiefe höchstens“ eintragen, damit der Treiber hineinpasst. Fehlt ein Maß im Datenblatt, bleibt der Treiber in der Liste und zeigt dort einen Strich. Prüfe es dann selbst.
4. Suchen. Die Zeile „Jetzt“ zeigt zum Vergleich deinen jetzigen Treiber.

Lochkreis, Schraublöcher, Magnet und weitere Einbaumaße stehen auf der Seite „Treiber“ beim einzelnen Treiber. Klick dort auf „Einbaumaße“. Was der Hersteller nicht nennt, fehlt dort oder heißt „nicht angegeben“. Ob sie zum Plan passen, prüfst du selbst. Nennt ein Hersteller keinen Ausschnitt oder einen kleineren als den Korb, zählt der Korb hinter dem Flansch. Nennt er nur die Gesamttiefe, zählt diese.

## Dateien

- **Öffnen:** Entwürfe dieser App (`.json`) und Hornresp-Exportdateien (`.txt`).
- **Exportieren:** Pegel (FRD) und Impedanz (ZMA) für VituixCAD und REW, alle Kurven als CSV, Hornresp-Datei, AKABAK-Skript und der Entwurf selbst.

Zum Sichern exportierst du den Entwurf als `.json`. Die automatisch gespeicherten Daten liegen hier:

- Windows: `%APPDATA%\Open Speaker Tools\Open Horn Designer`
- Mac: `~/Library/Containers/org.openspeakertools.openHornDesigner`
- Linux: `~/.local/share/org.openspeakertools.open_horn_designer`

Die App braucht kein Internet. Deine Entwürfe bleiben auf deinem Rechner.

## Neue Versionen

Beim Start fragt die App bei GitHub nach der neuesten Version. Gibt es eine neue, steht oben rechts „Version … ist da“. Ein Klick zeigt die Neuerungen und den Knopf „Herunterladen“. Schließ die App vor dem Installieren, deine Entwürfe bleiben erhalten. Von selbst lädt und installiert die App nichts.

GitHub sieht dabei wie bei jedem Seitenaufruf deine IP-Adresse, sonst schickt die App nichts mit. Abschalten: „Einstellungen“, „Beim Start nach einer neuen Version sehen“.

## Grenzen

- Falten, Ecken und Abstrahlung im Detail braucht eine 3D-Rechnung.
- Bündelung, Klirr der Luft, Leistungskompression und Raumeinfluss sind Richtwerte.
- Dämmstoff in Kammern ist geschätzt.
- Das AKABAK-Skript wurde noch nicht in AKABAK selbst geöffnet.
- Was gegen Hornresp geprüft ist und was nicht, steht in der App unter „Einstellungen“.

## Feedback

Fehler gefunden oder eine Idee? Klick unten links auf „Feedback“, schreib deine Nachricht und wähle einen Weg:

- **Auf GitHub:** Der Browser öffnet ein ausgefülltes Formular. GitHub ist öffentlich und braucht ein kostenloses Konto.
- **Per E-Mail:** Dein Mailprogramm öffnet eine Nachricht an openspeakertools@gmail.com.

App-Version und Betriebssystem stehen schon drin. Gesendet wird erst, wenn du selbst abschickst. Sieht ein Ergebnis falsch aus, häng bitte den exportierten Entwurf an (`.json`, als ZIP).
