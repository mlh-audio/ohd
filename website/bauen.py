"""Baut die Webseite: python3 website/bauen.py ZIEL [VERSIONSMARKE]

Ohne Versionsmarke (z. B. v0.1.0) verweist die Seite auf GitHub statt auf einen Download. Braucht nur Python.
"""
import html, json, re, shutil, sys
from pathlib import Path

from texte import SPRACHEN

HIER = Path(__file__).resolve().parent
WURZEL = HIER.parent
REPO = 'https://github.com/mlh-audio/open-horn-designer'
ADRESSE = 'https://mlh-audio.github.io/open-horn-designer/'
POST = 'openspeakertools@gmail.com'
ziel = Path(sys.argv[1])
marke = sys.argv[2] if len(sys.argv) > 2 else ''


# Zeichen und Namen der Bauformen kommen aus der App
def bauformen(s):
    pfade = (WURZEL / 'app/lib/src/zeichenpfade.dart').read_text()
    block = re.search(r'bauformen = <String, String>\{(.+?)\};', (WURZEL / 'app/lib/src/beschriftung.dart').read_text(), re.S)[1]
    englisch = json.loads((WURZEL / 'app/assets/sprachen/en.json').read_text())
    aus = ''
    for t, name in re.findall(r"'(\w+)': '([^']+)'", block):
        d, x, y, w = re.search(rf"^  '{t}': \('([^']+)', \[\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)", pfade, re.M).groups()
        aus += (f'<li><svg viewBox="0 0 44 28" aria-hidden="true"><path d="{d}"/><path class="t" transform="translate({x} {y}) rotate({w})" d="M0-4V4L-4 2.5V-2.5z"/></svg>'
                f'{html.escape(name if s == "de" else englisch[name])}</li>')
    return f'<ul class="formen">{aus}</ul>'


# Treiberzahl und Hersteller stehen in der README, damit sie nur an einer Stelle gepflegt werden
def treiber(s):
    text = (WURZEL / ('README.md' if s == 'en' else 'README.de.md')).read_text()
    zahl, wer = re.search(r'\*\*(\d+) (?:drivers|Treiber)\*\* (?:from|von) (.+?), (?:ready|sofort)', text).groups()
    return zahl, html.escape(wer)


# Echte Ausgabe von ohd, gekuerzt wie in docs/images/terminal.gif
TERMINAL = '''<i>$</i> <b>ohd variants sub18 \\
    --grid br.vb=100,250 --grid br.d=10,30 \\
    --grid br.fb=25,50 --random 1000000 \\
    --rules "ripple_db&lt;=3" "v_max_ms&lt;=20" \\
    --limit 1 --no-save</b>
<em>calculated: 974984</em>
not_buildable: 25016
matching: 21583
best:
  driver: B&amp;C 18DS115ND
  br.vb: 241.22
  br.d: 27.11
  br.fb: 43.945
  metrics:
    <em>f3_hz: 35.388</em>
    max_spl_db: 122.003
    v_max_ms: 19.977
<em>duration_s: 17.05</em>'''


# --scope user: sonst gilt der Server nur in dem Ordner, in dem man den Befehl eingibt
VERBINDEN = '<div class="befehle"><div><span>Claude Code, Mac / Linux</span><pre tabindex="0">claude mcp add --scope user ohd -- ~/ohd/ohd mcp</pre></div><div><span>Claude Code, Windows (PowerShell)</span><pre tabindex="0">claude mcp add --scope user ohd -- "$HOME\\ohd\\ohd.exe" mcp</pre></div></div>'


def bild(name, s, w, breite, hoehe, alt, zuerst=False):
    laden = 'fetchpriority="high"' if zuerst else 'loading="lazy"'
    return (f'<picture><source media="(max-width: 640px)" srcset="{w}bilder/{name}-klein-{s}.webp">'
            f'<img src="{w}bilder/{name}-{s}.webp" width="{breite}" height="{hoehe}" {laden} alt="{html.escape(alt)}"></picture>')


def tabelle(kopf, zeilen):
    reihe = lambda z, t: '<tr>' + ''.join(f'<{t}>{html.escape(x)}</{t}>' for x in z) + '</tr>'
    return f'<table>{reihe(kopf, "th")}{"".join(reihe(z, "td") for z in zeilen)}</table>'


# Befehl und Ausgabezeilen einzeln, damit beleben.js sie nacheinander zeigen kann
def terminal():
    befehl, ausgabe = TERMINAL.split('</b>\n')
    return befehl + '</b>\n' + '\n'.join(f'<span>{z}</span>' for z in ausgabe.split('\n'))


def gespraech(teile):
    aus = ''
    for art, *x in teile:
        if art == 'frage':
            aus += f'<p class="frage">{html.escape(x[0])}</p>'
        elif art == 'rufe':
            aus += '<ul class="rufe">' + ''.join(f'<li><code>{n}</code> {html.escape(t)}</li>' for n, t in x[0]) + '</ul>'
        else:
            text, kopf, zeilen, schluss = x
            aus += f'<div class="antwort"><p>{html.escape(text)}</p>{tabelle(kopf, zeilen)}{f"<p>{html.escape(schluss)}</p>" if schluss else ""}</div>'
    return aus


def film(name, s, w, text):
    eins = lambda k, b, h: f'<video class="{k or "weit"}" muted playsinline controls preload="none" width="{b}" height="{h}" poster="{w}bilder/{name}{"-" if k else ""}{k}-{s}.webp" src="{w}bilder/{name}{"-" if k else ""}{k}-{s}.mp4" aria-label="{html.escape(text)}"></video>'
    return f'<div class="film" data-spiel="film">{eins("", 1440, 1184)}{eins("klein", 784, 864)}</div>'


# Karten nebeneinander, oben beschriftete Reiter. Ohne Skript laesst sich die Bahn von Hand schieben.
def karussell(karten, s, w, T, knopf, klein=''):
    reiter = ''.join(f'<li><a href="#{n}">{r}</a></li>' for n, r, _, _ in karten)
    bahn = ''.join(f'<article id="{n}"><div class="vorfuehrung">{film(n, s, w, T["aufnahme"] + r)}<p class="klein">{knopf}{klein}</p></div><div class="text"><h3>{u}</h3><p>{t}</p></div></article>' for n, r, u, t in karten)
    return f'<div class="karussell" style="--karten:{len(karten)}"><div class="halt"><ul class="reiter">{reiter}</ul><div class="bahn">{bahn}</div></div></div>'


def fuelle(text, werte):
    for _ in range(2):
        text = re.sub(r'\{(\w+)\}', lambda m: str(werte[m[1]]), text)
    return text


for s, T in SPRACHEN.items():
    w = '../' * T['ordner'].count('/')
    zahl, hersteller = treiber(s)
    werte = {'repo': REPO, 'anleitung': T['anleitung'], 'automatik': T['automatik'], 'release': f'{REPO}/releases/tag/{marke}', 'version': marke.lstrip('v'), 'treiber': zahl, 'hersteller': hersteller}
    werte |= {'ohd_' + x.split('.')[0]: f'{REPO}/releases/download/{marke}/ohd-{x}' if marke else f'{REPO}/releases' for x in ('mac.zip', 'windows.zip', 'linux.tar.gz')}
    f = lambda text: fuelle(text, werte)
    kopf = lambda k: f'<h2>{f(T[k][0])}</h2><p>{f(T[k][1])}</p>'
    spiel = f'<button class="spiel" type="button" hidden>{T["spiel"]}</button>'
    da = bool(marke)
    datei = lambda name: f'{REPO}/releases/download/{marke}/{name}'
    stern = f'<a class="knopf leer" href="{REPO}"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3.2l2.7 5.6 6.1.8-4.5 4.2 1.1 6.1L12 17l-5.4 2.9 1.1-6.1L3.2 9.6l6.1-.8z"/></svg>{T["stern"]}</a>'
    laden = f'<a class="knopf" href="{datei("open-horn-designer.dmg")}">{T["mac"]}</a><a class="knopf" href="{datei("open-horn-designer-setup.exe")}">{T["windows"]}</a><a class="knopf" href="{datei("open-horn-designer-x86_64.AppImage")}">{T["linux"]}</a>' if da else f'<a class="knopf" href="{REPO}">{T["knopf_fehlt"]}</a>'
    karten = lambda k, klein='': f(karussell(T[k], s, w, T, spiel, klein))
    schritte = ''.join(f'<li><b>{a}</b><p>{f(b)}</p></li>' for a, b in T['einrichten'][1])
    # Warnungen beim ersten Start, erst mit einem Download sinnvoll
    anker, titel, warum, mac, windows, alt = T['start']
    meldung = lambda n, b, h, a: f'<img src="{w}warnung/{n}.png" width="{b}" height="{h}" loading="lazy" alt="{html.escape(a)}">'
    weg = lambda k, bilder: f'<div><h3>{k[0]}</h3><div class="meldungen">{bilder}</div><ol>{"".join(f"<li>{x}</li>" for x in k[1])}</ol></div>'
    start = f'<section class="breit start" id="{anker}"><div class="text"><h2>{titel}</h2><p>{warum}</p></div><div class="wege">{weg(mac, meldung("warning-mac", 516, 608, alt[0]))}{weg(windows, meldung("warning-windows-1", 532, 498, alt[1]) + meldung("warning-windows-2", 532, 498, alt[2]))}</div></section>\n' if da else ''
    app = {
        '@context': 'https://schema.org', '@type': 'SoftwareApplication', 'name': 'Open Horn Designer', 'url': ADRESSE + T['ordner'], 'description': T['text'],
        'applicationCategory': 'DesignApplication', 'operatingSystem': 'macOS, Windows, Linux', 'inLanguage': list(SPRACHEN), 'isAccessibleForFree': True,
        'license': REPO + '/blob/main/LICENSE', 'sameAs': REPO, 'image': ADRESSE + 'vorschau.png', 'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'EUR'},
        **({'softwareVersion': werte['version'], 'downloadUrl': werte['release']} if da else {}),
    }
    links = lambda liste: ''.join(f'<li><a href="{f(u)}">{n}</a></li>' for n, u in liste)
    sprachen = ''.join(f'<li><a hreflang="{o}" lang="{o}" href="{(w + O["ordner"]) or "./"}">{O["sprache"]}</a></li>' for o, O in SPRACHEN.items() if o != s)
    andere = ''.join(f'<link rel="alternate" hreflang="{o}" href="{ADRESSE}{O["ordner"]}">' for o, O in SPRACHEN.items()) + f'<link rel="alternate" hreflang="x-default" href="{ADRESSE}">'
    seite = f'''<!doctype html>
<html lang="{s}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{T['titel']}</title>
<meta name="description" content="{T['text']}">
<link rel="canonical" href="{ADRESSE}{T['ordner']}">
{andere}
<meta property="og:type" content="website"><meta property="og:site_name" content="Open Horn Designer">
<meta property="og:title" content="{T['titel']}"><meta property="og:description" content="{T['text']}">
<meta property="og:url" content="{ADRESSE}{T['ordner']}"><meta property="og:image" content="{ADRESSE}vorschau.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#131315">
<link rel="icon" href="{w}logo.svg" type="image/svg+xml">
<link rel="stylesheet" href="{w}stil.css">
<script src="{w}hintergrund.js" defer></script>
<script src="{w}beleben.js" defer></script>
<script type="application/ld+json">{json.dumps(app, ensure_ascii=False)}</script>
</head>
<body>
<div class="buehne">
<header class="breit"><a class="marke" href="./"><img src="{w}logo.svg" width="36" height="36" alt="">Open Horn Designer</a><ul>{links(T['nav'])}{sprachen}</ul></header>
<div class="breit held"><h1>{T['h1']}</h1><p>{T['vor']}</p>
<div class="tun">{laden}{stern if da else ''}<span>{f(T['tun_da' if da else 'tun_fehlt'])}</span></div></div>
</div>
<main>
<div class="breit gross">{bild('entwurf', s, w, 2720, 1760, T['bild_entwurf'], True)}<div class="text quer">{kopf('entwurf')}</div>{karten('entwerfen')}</div>
<section class="breit"><div class="text">{kopf('formen')}</div>{bauformen(s)}</section>
<section class="breit"><div class="text">{kopf('treiber')}</div>{karten('auswaehlen')}</section>
<section class="breit"><div class="text">{kopf('suche')}</div>{karten('suchen', T['spiel_klein'])}</section>
<div class="tief">
<div class="halteplatz"><section class="breit paar"><div class="text">{kopf('befehl')}<p class="klein">{T['befehl'][2]}</p></div><div class="vorfuehrung"><pre class="terminal" tabindex="0" data-spiel="terminal">{terminal()}</pre><p class="klein">{spiel}</p></div></section></div>
<div class="halteplatz"><section class="breit paar links"><div class="text">{kopf('mcp')}</div>
<div class="vorfuehrung"><div class="gespraech" tabindex="0" data-spiel="gespraech">{gespraech(T['gespraech'])}</div><p class="klein">{spiel}{T['mcp'][2]}</p></div></section></div>
<section class="breit einrichten"><h3>{T['einrichten'][0]}</h3><ol>{schritte}</ol>{VERBINDEN}<p class="lokal">{f(T['einrichten'][2])}</p></section>
</div>
<section class="breit spalten"><div><h2>{T['hornresp'][0]}</h2>{f(T['hornresp'][1])}</div><div><h2>{T['gleich'][0]}</h2>{T['gleich'][1]}{tabelle(T['gleich'][2], T['gleich'][3])}{f(T['gleich'][4])}</div></section>
<div class="halteplatz" id="feedback"><section class="breit paar"><div class="text">{kopf('feedback')}<p>{T['feedback'][2]}</p><div class="tun"><a class="knopf" href="{REPO}/issues/new/choose">{T['feedback'][3]}</a><a class="knopf leer" href="mailto:{POST}?subject=Open%20Horn%20Designer">{T['feedback'][4]}</a></div></div><div class="vorfuehrung">{film('feedback', s, w, T['aufnahme'] + 'Feedback')}<p class="klein">{spiel}</p></div></section></div>
<section class="breit laden" id="download"><div class="text"><h2>{T['laden']}</h2>{f(T['laden_da' if da else 'laden_fehlt'])}<div class="tun">{laden}</div></div><div class="text"><p>{T['stern_text']}</p>{stern}</div></section>
{start}</main>
<footer><div class="breit"><ul>{links(T['fuss_links'])}</ul><p>{T['fuss']}</p></div></footer>
</body>
</html>
'''
    aus = ziel / T['ordner'] / 'index.html'
    aus.parent.mkdir(parents=True, exist_ok=True)
    aus.write_text(seite)

for ordner in ('bilder', 'schrift'):
    shutil.copytree(HIER / ordner, ziel / ordner, dirs_exist_ok=True)
(ziel / 'warnung').mkdir(exist_ok=True)
for datei in (WURZEL / 'docs/images').glob('warning-*.png'):
    shutil.copy(datei, ziel / 'warnung')
for datei in (HIER / 'stil.css', HIER / 'kurven.svg', HIER / 'beleben.js', HIER / 'hintergrund.js', WURZEL / 'docs/images/logo.svg'):
    shutil.copy(datei, ziel)
shutil.copy(WURZEL / 'docs/images/social-preview.png', ziel / 'vorschau.png')
shutil.copy(WURZEL / 'app/assets/schrift/Inter-LIZENZ.txt', ziel / 'schrift')
adressen = ''.join(f'<url><loc>{ADRESSE}{T["ordner"]}</loc></url>' for T in SPRACHEN.values())
(ziel / 'sitemap.xml').write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{adressen}</urlset>\n')
print(f'{len(SPRACHEN)} Seiten in {ziel}')
