"""Baut die Webseite: python3 website/bauen.py ZIEL [VERSIONSMARKE]

Ohne Versionsmarke (z. B. v0.1.0) sagt die Seite, dass der Download noch vorbereitet wird. Braucht nur Python.
"""
import html, json, re, shutil, sys
from pathlib import Path

from texte import SPRACHEN

HIER = Path(__file__).resolve().parent
WURZEL = HIER.parent
REPO = 'https://github.com/mlh-audio/open-horn-designer'
ADRESSE = 'https://mlh-audio.github.io/open-horn-designer/'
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


# Echte Ausgabe von ohd, gekuerzt wie in docs/images/terminal.png
TERMINAL = '''<i>$</i> <b>ohd varianten sub18 \\
    --raster br.vb=100,250 --raster br.d=10,30 \\
    --raster br.fb=25,50 --zufall 1000000 \\
    --regeln "welligkeit_db&lt;=3" "v_max_ms&lt;=20" \\
    --anzahl 1 --no-speichern</b>
<em>gerechnet: 974984</em>
nicht_baubar: 25016
passen: 21583
beste:
  treiber: B&amp;C 18DS115ND
  br.vb: 241.22
  br.d: 27.11
  br.fb: 43.945
  kennzahlen:
    <em>f3_hz: 35.388</em>
    max_spl_db: 122.003
    v_max_ms: 19.977
<em>dauer_s: 17.05</em>'''
# ohd varianten, 18 Zoll, br.vb=200 br.np=4 br.d=16 br.fb=30:42:1, f3_hz<=35 welligkeit_db<=3 v_max_ms<=17, lauteste zuerst, umax 60 V
ANTWORT = (('FaitalPRO 18HP1030', 125.2, 34.7, 16.5), ('FaitalPRO 18HP1060', 125.1, 34.9, 16.8), ('FaitalPRO 18FX800', 124.8, 34.6, 13.0))


def bild(name, s, w, breite, hoehe, alt, zuerst=False):
    laden = 'fetchpriority="high"' if zuerst else 'loading="lazy"'
    return (f'<picture><source media="(max-width: 640px)" srcset="{w}bilder/{name}-klein-{s}.webp">'
            f'<img src="{w}bilder/{name}-{s}.webp" width="{breite}" height="{hoehe}" {laden} alt="{html.escape(alt)}"></picture>')


def fuelle(text, werte):
    for _ in range(2):
        text = re.sub(r'\{(\w+)\}', lambda m: str(werte[m[1]]), text)
    return text


for s, T in SPRACHEN.items():
    w = '../' * T['ordner'].count('/')
    zahl, hersteller = treiber(s)
    werte = {'repo': REPO, 'anleitung': T['anleitung'], 'automatik': T['automatik'], 'release': f'{REPO}/releases/tag/{marke}', 'version': marke.lstrip('v'), 'treiber': zahl, 'hersteller': hersteller}
    f = lambda text: fuelle(text, werte)
    kopf = lambda k: f'<h2>{f(T[k][0])}</h2><p>{f(T[k][1])}</p>'
    zahlwort = lambda x: str(x).replace('.', ',') if s == 'de' else str(x)
    da = bool(marke)
    app = {
        '@context': 'https://schema.org', '@type': 'SoftwareApplication', 'name': 'Open Horn Designer', 'url': ADRESSE + T['ordner'], 'description': T['text'],
        'applicationCategory': 'DesignApplication', 'operatingSystem': 'macOS, Windows', 'inLanguage': list(SPRACHEN), 'isAccessibleForFree': True,
        'license': REPO + '/blob/main/LICENSE', 'sameAs': REPO, 'image': ADRESSE + 'vorschau.png', 'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'EUR'},
        **({'softwareVersion': werte['version'], 'downloadUrl': werte['release']} if da else {}),
    }
    links = lambda liste: ''.join(f'<li><a href="{f(u)}">{n}</a></li>' for n, u in liste)
    sprachen = ''.join(f'<li><a hreflang="{o}" lang="{o}" href="{(w + O["ordner"]) or "./"}">{O["sprache"]}</a></li>' for o, O in SPRACHEN.items() if o != s)
    andere = ''.join(f'<link rel="alternate" hreflang="{o}" href="{ADRESSE}{O["ordner"]}">' for o, O in SPRACHEN.items()) + f'<link rel="alternate" hreflang="x-default" href="{ADRESSE}">'
    a, b, c, d = T['spalten']
    antwort = ''.join(f'<tr><td>{n}</td><td>{zahlwort(p)} dB</td><td>{zahlwort(u)} Hz</td><td>{zahlwort(v)} m/s</td></tr>' for n, p, u, v in ANTWORT)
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
<script type="application/ld+json">{json.dumps(app, ensure_ascii=False)}</script>
</head>
<body>
<div class="buehne">
<header class="breit"><a class="marke" href="./"><img src="{w}logo.svg" width="36" height="36" alt="">Open Horn Designer</a><ul>{links(T['nav'])}{sprachen}</ul></header>
<div class="breit held"><h1>{T['h1']}</h1><p>{T['vor']}</p>
<div class="tun"><a class="knopf" href="{'#download' if da else REPO}">{T['knopf_da' if da else 'knopf_fehlt']}</a><span>{f(T['tun_da' if da else 'tun_fehlt'])}</span></div></div>
</div>
<main>
<div class="breit gross">{bild('entwurf', s, w, 2720, 1760, T['bild_entwurf'], True)}<div class="text quer">{kopf('entwurf')}</div></div>
<section class="breit"><div class="text">{kopf('formen')}</div>{bauformen(s)}</section>
<section class="breit paar"><div class="text">{kopf('vergleich')}</div>{bild('vergleich', s, w, 2244, 1478, T['bild_vergleich'])}</section>
<section class="breit paar links"><div class="text">{kopf('treiber')}</div>{bild('treiber', s, w, 2244, 1334, T['bild_treiber'])}</section>
<div class="tief">
<section class="breit paar"><div class="text">{kopf('befehl')}<p class="klein">{T['befehl'][2]}</p></div><pre class="terminal" tabindex="0">{TERMINAL}</pre></section>
<section class="breit paar links"><div class="text">{kopf('mcp')}<p>{T['mcp'][2]}</p><pre tabindex="0">claude mcp add ohd -- {'/path/to' if s == 'en' else '/pfad/zu'}/ohd mcp</pre></div>
<div class="gespraech"><p class="frage">{T['frage']}</p><div class="antwort"><p>{T['antwort']}</p><table><tr><th>{a}</th><th>{b}</th><th>{c}</th><th>{d}</th></tr>{antwort}</table></div><p class="klein">{T['mcp'][3]}</p></div></section>
</div>
<section class="breit spalten"><div><h2>{T['hornresp'][0]}</h2>{f(T['hornresp'][1])}</div><div id="download"><h2>{T['laden']}</h2>{f(T['laden_da' if da else 'laden_fehlt'])}</div></section>
</main>
<footer><div class="breit"><ul>{links(T['fuss_links'])}</ul><p>{T['fuss']}</p></div></footer>
</body>
</html>
'''
    datei = ziel / T['ordner'] / 'index.html'
    datei.parent.mkdir(parents=True, exist_ok=True)
    datei.write_text(seite)

for ordner in ('bilder', 'schrift'):
    shutil.copytree(HIER / ordner, ziel / ordner, dirs_exist_ok=True)
for datei in (HIER / 'stil.css', HIER / 'kurven.svg', WURZEL / 'docs/images/logo.svg'):
    shutil.copy(datei, ziel)
shutil.copy(WURZEL / 'docs/images/social-preview.png', ziel / 'vorschau.png')
shutil.copy(WURZEL / 'app/assets/schrift/Inter-LIZENZ.txt', ziel / 'schrift')
adressen = ''.join(f'<url><loc>{ADRESSE}{T["ordner"]}</loc></url>' for T in SPRACHEN.values())
(ziel / 'sitemap.xml').write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{adressen}</urlset>\n')
print(f'{len(SPRACHEN)} Seiten in {ziel}')
