"""Alle Texte der Webseite. {…} fuellt bauen.py. Neue Sprache: Block kopieren, uebersetzen, in SPRACHEN eintragen."""

EN = {
    'sprache': 'English', 'ordner': '', 'komma': '.',
    'nav': {'start': 'Overview', 'paraflex': 'Paraflex', 'hornresp-mac': 'Hornresp on Mac', 'anleitung': 'Manual'},
    'springe': 'Main menu',
    'formen': {'closed': 'Sealed', 'br': 'Bass reflex', 'ph': 'Paraflex PH1', 'th': 'Tapped horn', 'horn': 'Bass horn'},
    'wahl': 'One 18-inch driver, five enclosures',
    'spalten': ('Enclosure', 'Volume', '−3 dB', 'Average'),
    'chart': 'Calculated SPL from 20 to 200 Hz for five enclosures with the same driver',
    'probe_unter': 'SPL at 2.83 V and 1 m in half space, driver B&amp;C 18SW115ND. Average and −3 dB refer to 60 to 150 Hz. Calculated without losses (1D), not measured: in a real box, narrow dips are shallower.',
    'knopf_da': 'Download for Windows and Mac', 'knopf_code': 'View on GitHub',
    'tun_da': 'Free and open source. Preview, version {version}.',
    'tun_fehlt': 'Free and open source. The first download is being prepared.',
    'laden_da': '<p><a class="knopf" href="{release}">Download version {version}</a></p><p>For Windows (64 bit) and Mac (macOS 12 or later, Intel and Apple chips). This is a preview.</p><p>The app is not registered with Microsoft or Apple yet, so both systems show a warning at the first start. The <a href="{anleitung}#installing">manual</a> shows what to click.</p>',
    'laden_fehlt': '<p>Version 0.1 for Windows (64 bit) and Mac (macOS 12 or later, Intel and Apple chips) is being prepared. It will appear on the <a href="{repo}/releases">releases page</a>.</p><p>You do not want to wait? You can <a href="{repo}/blob/main/app/README.md">build the app yourself</a> today.</p>',
    'fuss': 'Open Horn Designer is an independent project and not affiliated with Hornresp, David McBean, the High Order Quarterwave Society or the driver manufacturers mentioned.',
    'fuss_links': (('Source code', '{repo}'), ('Manual', '{anleitung}'), ('Report a problem', '{repo}/issues'), ('License: GPL-3.0', '{repo}/blob/main/LICENSE')),
    'seiten': {
        'start': {
            'titel': 'Open Horn Designer: free Hornresp alternative for Mac and Windows',
            'text': 'Free, open source speaker enclosure simulator for Mac and Windows. Design bass horns, tapped horns, Paraflex and subwoofers. Opens Hornresp files.',
            'inhalt': '''
<div class="breit held">
<h1>Design bass horns and speaker enclosures before you build them</h1>
<p class="vor">Open Horn Designer calculates how loud and how low a box will play. It covers 20 enclosure types, from sealed boxes to tapped horns and Paraflex, and runs on Mac and Windows.</p>
{tun}
</div>
<div class="breit">{probe}</div>

<section><div class="breit">
<h2>Move a slider, see the curve</h2>
<p>Choose an enclosure, pick a driver and set the dimensions. SPL, maximum SPL, impedance, excursion, group delay and air velocity follow right away. Notes tell you when something gets critical, for example when the air in the port gets too fast.</p>
<img src="{w}bilder/design-en.webp" width="2720" height="1760" loading="lazy" alt="Open Horn Designer with a bass horn: sliders for the dimensions on the left, SPL curve on the right">
<div class="punkte">
<div><h3>{treiber} drivers included</h3><p>Datasheet values from {hersteller}, each with its source. You can add your own.</p></div>
<div><h3>Optimize</h3><p>Choose lower, smoother or louder. The app tries out dimensions and shows its best suggestion next to your design.</p></div>
<div><h3>Compare</h3><p>Overlay your designs, or load a measurement from REW on top of the calculation.</p></div>
<div><h3>Works with your other tools</h3><p>Reads and writes Hornresp files. Exports FRD and ZMA for VituixCAD and REW, CSV and an AKABAK script.</p></div>
<div><h3>A million variants in seconds</h3><p>The command line tool <code>ohd</code> searches 1,000,000 bass reflex boxes in about 25 seconds on 4 cores.</p></div>
<div><h3>Ask an AI assistant</h3><p>A built-in MCP server lets Claude and other assistants calculate boxes for you, on your own computer.</p></div>
</div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>You build Paraflex?</h2></div>
<div><p>Open Horn Designer calculates the four Paraflex layouts PH1 to PH4 known from Hornresp, with every segment and length, and also runs on a Mac.</p>
<p><a href="{paraflex}">Simulating Paraflex subwoofers</a></p></div>
</div></section>

<section><div class="breit zwei">
<div><h2>You know Hornresp?</h2></div>
<div><p>Hornresp by David McBean is the well-known horn simulator for Windows. Open Horn Designer is an independent alternative that runs on the Mac without Windows. It opens your Hornresp export files.</p>
<p><a href="{hornresp-mac}">Hornresp on a Mac: your options</a></p></div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>How accurate is it?</h2></div>
<div><p>The engine is checked against Hornresp with 109 stored comparisons. This compares one simulation with another, not with measurements.</p>
<div class="rolle"><table>
<tr><th>Compared with Hornresp</th><th class="z">Largest difference</th></tr>
<tr><td>Horns, sealed, bass reflex, passive radiator, Paraflex</td><td class="z">0.05 dB</td></tr>
<tr><td>Most bandpasses, damping material in the horn</td><td class="z">0.1 dB</td></tr>
<tr><td>6th order series and 8th order parallel bandpass</td><td class="z">0.35 dB</td></tr>
</table></div>
<p style="margin-top:1rem">1D works well for bass as long as the ducts are narrow compared with the wavelength. Measure the finished box before you run it at full power. All limits are listed <a href="{repo}#how-accurate-is-it">in the README</a>.</p></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>Get the app</h2></div><div>{laden}</div></div></section>''',
        },
        'paraflex': {
            'titel': 'Paraflex calculator for Mac and Windows | Open Horn Designer',
            'text': 'Simulate Paraflex subwoofers for free: PH1 to PH4 with every segment, SPL, excursion and impedance. Runs on Mac and Windows and opens Hornresp files.',
            'inhalt': '''
<div class="breit held">
<h1>Simulate Paraflex subwoofers on Mac and Windows</h1>
<p class="vor">Set every segment of a Paraflex, choose from {treiber} drivers and see SPL, excursion and impedance before you cut wood. Free and open source.</p>
{tun}
</div>
<div class="breit"><img src="{w}bilder/paraflex-en.webp" width="2720" height="1760" alt="A Paraflex PH1 with an 18-inch driver in Open Horn Designer: horn segments and rear path on the left, SPL curve on the right"></div>

<section><div class="breit zwei">
<div><h2>What is a Paraflex?</h2></div>
<div><p>In a Paraflex, both sides of the cone work. One side plays into the horn, the other into a second duct of a different length. Both paths meet inside the box and leave through one mouth. Each path has its own resonance, and good dimensions make them support each other over the bass range.</p>
<p>The name and the designs come from Matthew Morgan J. and the <a href="https://github.com/High-Order-Quarterwave-Society">High Order Quarterwave Society</a> (HOQS), whose community publishes building plans. Those plans are not part of this app and have their own license terms.</p></div>
</div></section>

<section class="band"><div class="breit">
<h2>The four layouts: PH1 to PH4</h2>
<p>The app uses the same names as Hornresp. They say where the driver sits and where the rear path joins the horn. The horn has four segments, counted from the closed end on the left to the mouth on the right.</p>
<div class="arten">
<div>{ph1}<h3>PH1</h3><p>Driver after segment 1. The rear path joins after segment 3, closer to the mouth.</p></div>
<div>{ph2}<h3>PH2</h3><p>Driver after segment 3. The rear path joins after segment 1, closer to the closed end.</p></div>
<div>{ph3}<h3>PH3</h3><p>Like PH1, but the front of the cone plays through a short duct of its own into the horn.</p></div>
<div>{ph4}<h3>PH4</h3><p>Like PH2, but the rear of the cone plays through a short duct of its own into the rear path.</p></div>
</div>
<p style="margin-top:2rem">For a first idea there is also a simplified Paraflex with only seven dimensions: chamber, short path, long path and mouth.</p>
</div></section>

<section><div class="breit">
<h2>An example with one 18-inch driver</h2>
<p>This PH1 is the design in the picture above: {ph_liter} litres of air volume, −3 dB at {ph_f3} Hz and {ph_pegel} dB on average between 60 and 150 Hz. It comes from a search through 60,000 random variants and is only calculated. It is not a finished building plan.</p>
{ph_tabelle}
<p style="margin-top:1rem"><a href="{w}paraflex-ph1-18.json" download>Download this example</a> and load it with “Open” in the app.</p>
<h2 style="margin-top:2.5rem">Compared with other enclosures</h2>
{probe}
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>What you should know</h2></div>
<div><ul>
<li>PH1, PH3 and PH4 were compared with Hornresp and differ by at most 0.05 dB. PH2 and the simplified Paraflex have no comparison yet.</li>
<li>Hornresp files with PH1 to PH4 can be opened if segments 5 to 7 are conical. Other shapes there cannot be read yet.</li>
<li>The calculation is one-dimensional. Folds and corners are not included, so measure the finished box.</li>
</ul></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>Get the app</h2></div><div>{laden}</div></div></section>''',
        },
        'hornresp-mac': {
            'titel': 'Hornresp for Mac? A free, native alternative | Open Horn Designer',
            'text': 'There is no Mac version of Hornresp. Open Horn Designer is a free, independent alternative that runs on macOS without Windows and opens Hornresp files.',
            'inhalt': '''
<div class="breit held">
<h1>Looking for Hornresp on a Mac?</h1>
<p class="vor">Hornresp is Windows software, there is no Mac version. Open Horn Designer is a free alternative that runs directly on macOS and opens your Hornresp files.</p>
{tun}
</div>
<div class="breit"><img src="{w}bilder/design-en.webp" width="2720" height="1760" alt="Open Horn Designer with a bass horn: sliders for the dimensions on the left, SPL curve on the right"></div>

<section><div class="breit zwei">
<div><h2>Your options on a Mac</h2></div>
<div>
<h3>Use a native app</h3>
<p>Open Horn Designer needs no Windows and no extra software. It runs on Macs with Intel and Apple chips from macOS 12.</p>
<h3>Run Hornresp itself</h3>
<p>If you want the original (many write “Horn Response”), you need Windows in a virtual machine or a compatibility layer such as Wine. In the <a href="https://www.diyaudio.com/community/threads/hornresp-for-macbook.182648/">diyAudio forum</a>, users share how that works for them. Hornresp is available from <a href="http://www.hornresp.net/">hornresp.net</a>.</p>
</div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Bring your Hornresp designs</h2></div>
<div><ol>
<li>In Hornresp, export the design as a text file (<code>.txt</code>).</li>
<li>In Open Horn Designer, click “Open” and choose the file.</li>
<li>Change the dimensions and compare the curves.</li>
<li>To go back, export the design as a Hornresp file.</li>
</ol>
<p>Horns, tapped horns, compound horns, Paraflex, bandpasses, bass reflex and sealed boxes can be read. If a file uses something the app does not know yet, it tells you. For example, a tapped horn with a chamber cannot be read yet.</p></div>
</div></section>

<section><div class="breit zwei">
<div><h2>Same results?</h2></div>
<div><p>For horns, sealed boxes, bass reflex and Paraflex, the largest difference in our reference cases is 0.05 dB. For most bandpasses it is 0.1 dB, and 0.35 dB for two rare ones. That compares simulation with simulation, not with a measurement.</p>
<p>Hornresp has been developed for many years and can do things that this app cannot. Open Horn Designer adds a driver database with {treiber} models, an optimizer, a command line tool and a connection to AI assistants.</p></div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>You build Paraflex?</h2></div>
<div><p>The layouts PH1 to PH4 have the same names and dimensions as in Hornresp.</p><p><a href="{paraflex}">Simulating Paraflex subwoofers</a></p></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>Get the app</h2></div><div>{laden}</div></div></section>''',
        },
    },
}

DE = {
    'sprache': 'Deutsch', 'ordner': 'de/', 'komma': ',',
    'nav': {'start': 'Überblick', 'paraflex': 'Paraflex', 'hornresp-mac': 'Hornresp auf dem Mac', 'anleitung': 'Anleitung'},
    'springe': 'Hauptmenü',
    'formen': {'closed': 'Geschlossen', 'br': 'Bassreflex', 'ph': 'Paraflex PH1', 'th': 'Tapped Horn', 'horn': 'Basshorn'},
    'wahl': 'Ein 18-Zöller, fünf Gehäuse',
    'spalten': ('Bauform', 'Volumen', '−3 dB', 'Mittel'),
    'chart': 'Berechneter Pegel von 20 bis 200 Hz für fünf Gehäuse mit demselben Treiber',
    'probe_unter': 'Pegel bei 2,83 V in 1 m Abstand im Halbraum, Treiber B&amp;C 18SW115ND. Mittel und −3 dB beziehen sich auf 60 bis 150 Hz. Ohne Verluste gerechnet (1D), nicht gemessen: In der echten Box sind schmale Einbrüche flacher.',
    'knopf_da': 'Für Windows und Mac laden', 'knopf_code': 'Auf GitHub ansehen',
    'tun_da': 'Kostenlos und quelloffen. Vorschau, Version {version}.',
    'tun_fehlt': 'Kostenlos und quelloffen. Der erste Download wird gerade vorbereitet.',
    'laden_da': '<p><a class="knopf" href="{release}">Version {version} laden</a></p><p>Für Windows (64 Bit) und Mac (ab macOS 12, Intel und Apple-Chips). Das ist eine Vorschau.</p><p>Die App ist noch nicht bei Microsoft oder Apple angemeldet. Darum warnen beide Systeme beim ersten Start. Die <a href="{anleitung}#installieren">Anleitung</a> zeigt, was du anklickst.</p>',
    'laden_fehlt': '<p>Version 0.1 für Windows (64 Bit) und Mac (ab macOS 12, Intel und Apple-Chips) wird gerade vorbereitet. Sie erscheint auf der <a href="{repo}/releases">Seite mit den Veröffentlichungen</a>.</p><p>Du willst nicht warten? Du kannst die App schon heute <a href="{repo}/blob/main/app/README.md">selbst bauen</a>.</p>',
    'fuss': 'Open Horn Designer ist ein unabhängiges Projekt. Es gehört nicht zu Hornresp, David McBean, der High Order Quarterwave Society oder den genannten Treiberherstellern.',
    'fuss_links': (('Quellcode', '{repo}'), ('Anleitung', '{anleitung}'), ('Fehler melden', '{repo}/issues'), ('Lizenz: GPL-3.0', '{repo}/blob/main/LICENSE')),
    'seiten': {
        'start': {
            'titel': 'Open Horn Designer: kostenlose Hornresp-Alternative für Mac und Windows',
            'text': 'Kostenloses, quelloffenes Programm zum Simulieren von Lautsprechergehäusen: Basshorn, Tapped Horn, Paraflex, Subwoofer. Für Mac und Windows, öffnet Hornresp-Dateien.',
            'inhalt': '''
<div class="breit held">
<h1>Basshörner und Lautsprecher&shy;gehäuse entwerfen, bevor du sie baust</h1>
<p class="vor">Open Horn Designer rechnet aus, wie laut und wie tief eine Box spielt. Er kennt 20 Bauformen, von der geschlossenen Box bis zu Tapped Horn und Paraflex, und läuft auf Mac und Windows.</p>
{tun}
</div>
<div class="breit">{probe}</div>

<section><div class="breit">
<h2>Regler schieben, Kurve sehen</h2>
<p>Wähl eine Bauform und einen Treiber und stell die Maße ein. Pegel, Maximalpegel, Impedanz, Auslenkung, Gruppenlaufzeit und Luftgeschwindigkeit folgen sofort. Hinweise melden, wenn etwas kritisch wird, zum Beispiel zu schnelle Luft im Port.</p>
<img src="{w}bilder/design-de.webp" width="2720" height="1760" loading="lazy" alt="Open Horn Designer mit einem Basshorn: links die Regler für die Maße, rechts die Pegelkurve">
<div class="punkte">
<div><h3>{treiber} Treiber dabei</h3><p>Datenblattwerte von {hersteller}, jeweils mit Quelle. Eigene Treiber kannst du ergänzen.</p></div>
<div><h3>Optimieren</h3><p>Wähl tiefer, gleichmäßiger oder lauter. Die App probiert Maße durch und zeigt den besten Vorschlag neben deinem Entwurf.</p></div>
<div><h3>Vergleichen</h3><p>Leg deine Entwürfe übereinander oder lade eine Messung aus REW über die Rechnung.</p></div>
<div><h3>Passt zu deinen Programmen</h3><p>Liest und schreibt Hornresp-Dateien. Exportiert FRD und ZMA für VituixCAD und REW, CSV und ein AKABAK-Skript.</p></div>
<div><h3>Eine Million Varianten in Sekunden</h3><p>Die Befehlszeile <code>ohd</code> durchsucht 1.000.000 Bassreflexboxen in rund 25 Sekunden auf 4 Kernen.</p></div>
<div><h3>Einen KI-Assistenten fragen</h3><p>Über den eingebauten MCP-Server rechnen Claude und andere Assistenten Boxen für dich, auf deinem eigenen Rechner.</p></div>
</div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Du baust Paraflex?</h2></div>
<div><p>Open Horn Designer rechnet die vier Paraflex-Arten PH1 bis PH4, die du aus Hornresp kennst, mit jedem Abschnitt und jeder Länge. Auch auf dem Mac.</p>
<p><a href="{paraflex}">Paraflex-Subwoofer simulieren</a></p></div>
</div></section>

<section><div class="breit zwei">
<div><h2>Du kennst Hornresp?</h2></div>
<div><p>Hornresp von David McBean ist der bekannte Hornsimulator für Windows. Open Horn Designer ist eine unabhängige Alternative, die auf dem Mac ohne Windows läuft. Deine Exportdateien aus Hornresp kannst du öffnen.</p>
<p><a href="{hornresp-mac}">Hornresp auf dem Mac: deine Möglichkeiten</a></p></div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Wie genau ist das?</h2></div>
<div><p>Der Rechenkern ist mit 109 gespeicherten Vergleichen gegen Hornresp geprüft. Verglichen wurde Simulation mit Simulation, nicht mit Messungen.</p>
<div class="rolle"><table>
<tr><th>Verglichen mit Hornresp</th><th class="z">Größte Abweichung</th></tr>
<tr><td>Hörner, geschlossen, Bassreflex, Passivmembran, Paraflex</td><td class="z">0,05 dB</td></tr>
<tr><td>Die meisten Bandpässe, Dämmstoff im Horn</td><td class="z">0,1 dB</td></tr>
<tr><td>Bandpass 6. Ordnung in Reihe und 8. Ordnung parallel</td><td class="z">0,35 dB</td></tr>
</table></div>
<p style="margin-top:1rem">1D passt gut im Bass, solange die Kanäle schmal gegen die Wellenlänge sind. Miss die fertige Box nach, bevor du sie voll belastest. Alle Grenzen stehen <a href="{repo}/blob/main/README.de.md#wie-genau-ist-das">in der README</a>.</p></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>App laden</h2></div><div>{laden}</div></div></section>''',
        },
        'paraflex': {
            'titel': 'Paraflex berechnen auf Mac und Windows | Open Horn Designer',
            'text': 'Paraflex-Subwoofer kostenlos simulieren: PH1 bis PH4 mit allen Abschnitten, Pegel, Auslenkung und Impedanz. Für Mac und Windows, öffnet Hornresp-Dateien.',
            'inhalt': '''
<div class="breit held">
<h1>Paraflex-Subwoofer auf Mac und Windows simulieren</h1>
<p class="vor">Stell jeden Abschnitt einer Paraflex ein, wähl aus {treiber} Treibern und sieh Pegel, Auslenkung und Impedanz, bevor du Holz sägst. Kostenlos und quelloffen.</p>
{tun}
</div>
<div class="breit"><img src="{w}bilder/paraflex-de.webp" width="2720" height="1760" alt="Eine Paraflex PH1 mit 18-Zöller im Open Horn Designer: links Hornabschnitte und hinterer Weg, rechts die Pegelkurve"></div>

<section><div class="breit zwei">
<div><h2>Was ist eine Paraflex?</h2></div>
<div><p>Bei einer Paraflex arbeiten beide Seiten der Membran. Eine Seite spielt ins Horn, die andere in einen zweiten Kanal mit anderer Länge. Beide Wege treffen sich in der Box und kommen aus einer gemeinsamen Mündung. Jeder Weg hat seine eigene Resonanz, und mit den richtigen Maßen unterstützen sie sich im Bass gegenseitig.</p>
<p>Name und Konstruktionen stammen von Matthew Morgan J. und der <a href="https://github.com/High-Order-Quarterwave-Society">High Order Quarterwave Society</a> (HOQS), deren Community Baupläne veröffentlicht. Diese Pläne sind nicht Teil der App und haben eigene Lizenzbedingungen.</p></div>
</div></section>

<section class="band"><div class="breit">
<h2>Die vier Arten: PH1 bis PH4</h2>
<p>Die App benutzt dieselben Namen wie Hornresp. Sie sagen, wo der Treiber sitzt und wo der hintere Weg ins Horn mündet. Das Horn hat vier Abschnitte, gezählt vom geschlossenen Ende links bis zur Mündung rechts.</p>
<div class="arten">
<div>{ph1}<h3>PH1</h3><p>Treiber nach Abschnitt 1. Der hintere Weg kommt nach Abschnitt 3 dazu, näher an der Mündung.</p></div>
<div>{ph2}<h3>PH2</h3><p>Treiber nach Abschnitt 3. Der hintere Weg kommt nach Abschnitt 1 dazu, näher am geschlossenen Ende.</p></div>
<div>{ph3}<h3>PH3</h3><p>Wie PH1, aber die Vorderseite der Membran spielt durch einen eigenen kurzen Kanal ins Horn.</p></div>
<div>{ph4}<h3>PH4</h3><p>Wie PH2, aber die Rückseite der Membran spielt durch einen eigenen kurzen Kanal in den hinteren Weg.</p></div>
</div>
<p style="margin-top:2rem">Für eine erste Idee gibt es auch eine vereinfachte Paraflex mit nur sieben Maßen: Kammer, kurzer Weg, langer Weg und Mündung.</p>
</div></section>

<section><div class="breit">
<h2>Ein Beispiel mit einem 18-Zöller</h2>
<p>Diese PH1 ist der Entwurf im Bild oben: {ph_liter} Liter Luftvolumen, −3 dB bei {ph_f3} Hz und im Mittel {ph_pegel} dB zwischen 60 und 150 Hz. Sie stammt aus einer Suche über 60.000 zufällige Varianten und ist nur gerechnet. Ein fertiger Bauplan ist sie nicht.</p>
{ph_tabelle}
<p style="margin-top:1rem"><a href="{w}paraflex-ph1-18.json" download>Dieses Beispiel laden</a> und in der App über „Öffnen“ einlesen.</p>
<h2 style="margin-top:2.5rem">Im Vergleich mit anderen Bauformen</h2>
{probe}
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Das solltest du wissen</h2></div>
<div><ul>
<li>PH1, PH3 und PH4 sind mit Hornresp verglichen und weichen höchstens 0,05 dB ab. Für PH2 und die vereinfachte Paraflex fehlt der Vergleich noch.</li>
<li>Hornresp-Dateien mit PH1 bis PH4 lassen sich öffnen, wenn die Abschnitte 5 bis 7 konisch sind. Andere Formen liest die App dort noch nicht.</li>
<li>Gerechnet wird eindimensional. Faltungen und Ecken sind nicht enthalten, darum miss die fertige Box nach.</li>
</ul></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>App laden</h2></div><div>{laden}</div></div></section>''',
        },
        'hornresp-mac': {
            'titel': 'Hornresp für Mac? Kostenlose Alternative | Open Horn Designer',
            'text': 'Hornresp gibt es nicht für den Mac. Open Horn Designer ist eine kostenlose, unabhängige Alternative, läuft auf macOS ohne Windows und öffnet Hornresp-Dateien.',
            'inhalt': '''
<div class="breit held">
<h1>Du suchst Hornresp für den Mac?</h1>
<p class="vor">Hornresp ist ein Windows-Programm, eine Mac-Version gibt es nicht. Open Horn Designer ist eine kostenlose Alternative, die direkt auf macOS läuft und deine Hornresp-Dateien öffnet.</p>
{tun}
</div>
<div class="breit"><img src="{w}bilder/design-de.webp" width="2720" height="1760" alt="Open Horn Designer mit einem Basshorn: links die Regler für die Maße, rechts die Pegelkurve"></div>

<section><div class="breit zwei">
<div><h2>Deine Möglichkeiten auf dem Mac</h2></div>
<div>
<h3>Eine App für den Mac benutzen</h3>
<p>Open Horn Designer braucht kein Windows und keine weitere Software. Er läuft auf Macs mit Intel- und Apple-Chips ab macOS 12.</p>
<h3>Hornresp selbst starten</h3>
<p>Willst du das Original (viele schreiben „Horn Response“), brauchst du Windows in einer virtuellen Maschine oder eine Umgebung wie Wine. Im <a href="https://www.diyaudio.com/community/threads/hornresp-for-macbook.182648/">diyAudio-Forum</a> beschreiben Nutzer, wie das bei ihnen klappt. Hornresp bekommst du auf <a href="http://www.hornresp.net/">hornresp.net</a>.</p>
</div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Bring deine Hornresp-Entwürfe mit</h2></div>
<div><ol>
<li>Exportiere den Entwurf in Hornresp als Textdatei (<code>.txt</code>).</li>
<li>Klick im Open Horn Designer auf „Öffnen“ und wähl die Datei.</li>
<li>Ändere die Maße und vergleiche die Kurven.</li>
<li>Für den Rückweg exportierst du den Entwurf als Hornresp-Datei.</li>
</ol>
<p>Hörner, Tapped Horns, Compound Horns, Paraflex, Bandpässe, Bassreflex und geschlossene Boxen lassen sich lesen. Nutzt eine Datei etwas, das die App noch nicht kennt, sagt sie es dir. Ein Tapped Horn mit Kammer liest sie zum Beispiel noch nicht.</p></div>
</div></section>

<section><div class="breit zwei">
<div><h2>Kommt dasselbe heraus?</h2></div>
<div><p>Bei Hörnern, geschlossenen Boxen, Bassreflex und Paraflex beträgt die größte Abweichung in unseren Referenzfällen 0,05 dB. Bei den meisten Bandpässen sind es 0,1 dB, bei zwei seltenen 0,35 dB. Verglichen wurde Simulation mit Simulation, nicht mit einer Messung.</p>
<p>Hornresp wird seit vielen Jahren entwickelt und kann Dinge, die diese App nicht kann. Open Horn Designer bringt dafür eine Datenbank mit {treiber} Treibern mit, dazu einen Optimierer, eine Befehlszeile und den Anschluss an KI-Assistenten.</p></div>
</div></section>

<section class="band"><div class="breit zwei">
<div><h2>Du baust Paraflex?</h2></div>
<div><p>Die Arten PH1 bis PH4 haben dieselben Namen und Maße wie in Hornresp.</p><p><a href="{paraflex}">Paraflex-Subwoofer simulieren</a></p></div>
</div></section>

<section id="download"><div class="breit zwei"><div><h2>App laden</h2></div><div>{laden}</div></div></section>''',
        },
    },
}

SPRACHEN = {'en': EN, 'de': DE}
