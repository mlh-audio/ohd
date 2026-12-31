"""Baut die Webseite: python3 website/bauen.py ZIEL [VERSIONSMARKE]

Ohne Versionsmarke (z. B. v0.1.0) sagt die Seite, dass der Download noch vorbereitet wird. Braucht nur Python.
"""
import html, json, math, re, shutil, sys
from pathlib import Path

from texte import SPRACHEN

HIER = Path(__file__).resolve().parent
WURZEL = HIER.parent
REPO = 'https://github.com/mlh-audio/open-horn-designer'
ADRESSE = 'https://mlh-audio.github.io/open-horn-designer/'
SEITEN = ('start', 'paraflex', 'hornresp-mac')
ziel = Path(sys.argv[1])
marke = sys.argv[2] if len(sys.argv) > 2 else ''

kurven = json.loads((HIER / 'kurven.json').read_text())['bauformen']
beispiel = json.loads((HIER / 'entwuerfe/ph.json').read_text())['ph']

# Zeichen der Bauformen, aus app/lib/src/zeichenpfade.dart
dart = (WURZEL / 'app/lib/src/zeichenpfade.dart').read_text()


def zeichen(t):
    pfad, x, y, w = re.search(rf"^  '{t}': \('([^']+)', \[\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)", dart, re.M).groups()
    return f'<svg class="zeichen" viewBox="0 0 44 28" aria-hidden="true"><path d="{pfad}"/><path class="t" transform="translate({x} {y}) rotate({w})" d="M0-4V4L-4 2.5V-2.5z"/></svg>'


# Treiberzahl und Hersteller stehen in der README, damit sie nur an einer Stelle gepflegt werden
def treiber(s):
    text = (WURZEL / ('README.md' if s == 'en' else 'README.de.md')).read_text()
    return re.search(r'\*\*(\d+) (?:drivers|Treiber)\*\* (?:from|von) (.+?), (?:ready|sofort)', text).groups()


F0, F1, P0, P1 = 20, 200, 70, 110
X = lambda f: 100 * math.log(f / F0) / math.log(F1 / F0)
Y = lambda p: 100 * (P1 - p) / (P1 - P0)


def probe(T):
    a, vol, f3, mittel = T['spalten']
    reihen = ''.join(
        f'<label class="reihe"><input type="radio" name="form" id="w-{t}"{" checked" if t == "ph" else ""}><span>{zeichen(t)}</span>'
        f'<b>{T["formen"][t]}</b><span>{k["liter"]} L</span><span>{k["f3"]} Hz</span><span>{k["pegel"]} dB</span></label>'
        for t, k in kurven.items())
    # gewaehlte Kurven sollen oben liegen, Paraflex ist vorgewaehlt und kommt zuletzt
    linien = ''.join('<path class="kurve k-%s" d="M%s"/>' % (t, 'L'.join(f'{X(f):.2f} {min(Y(p), 130):.2f}' for f, p in kurven[t]['kurve'] if f <= 205))
                     for t in sorted(kurven, key=lambda t: t == 'ph'))
    gitter = ''.join(f'M{X(f):.2f} 0V100' for f in (20, 30, 40, 50, 60, 80, 100, 150, 200)) + ''.join(f'M0 {Y(p):g}H100' for p in range(P0, P1 + 1, 10))
    zahlen = ''.join(f'<span class="x" style="left:{X(f):.2f}%">{f}</span>' for f in (20, 30, 40, 60, 100))
    zahlen += '<span class="x ende">200 Hz</span>'
    zahlen += ''.join(f'<span class="y" style="top:{Y(p):g}%">{p}</span>' for p in range(P0, P1 + 1, 10))
    return (f'<div class="probe"><fieldset class="wahl"><legend>{T["wahl"]}</legend>'
            f'<div class="reihe titel" aria-hidden="true"><span></span><span style="text-align:left">{a}</span><span>{vol}</span><span>{f3}</span><span>{mittel}</span></div>{reihen}</fieldset>'
            f'<div class="bild"><svg viewBox="0 0 100 100" preserveAspectRatio="none" role="img" aria-label="{T["chart"]}"><path class="gitter" d="{gitter}"/>{linien}</svg>'
            f'<span class="einheit" aria-hidden="true">dB</span>{zahlen}</div></div><p class="unter">{T["probe_unter"]}</p>')


# Schemabilder: Horn waagerecht, hinterer Weg darunter. Treiber nach Abschnitt 1 (x=70) oder 3 (x=180), wie in core/lib/src/netzbau.dart
def schema(art):
    vorn, ein = (70, 180) if art % 2 else (180, 70)
    kurz = art > 2  # eigener kurzer Kanal am Treiber
    y = 90 if kurz else 68
    wand = lambda x: 37 + (x - 10) * 15 / 220
    ende = 36 if art % 2 else 214
    weg = f'M{ende} {y}H{ein}V{wand(ein) - 3:.1f}'
    oben = wand(vorn)
    hals = {3: f'M{vorn} {oben - 3:.1f}V63', 4: f'M{vorn} {y}V60'}.get(art, '')
    ty = {3: 63, 4: oben}.get(art, oben)
    tu = {3: y - 10, 4: 60}.get(art, y - 10)
    treiber = f'<path class="t" d="M{vorn - 13} {ty:.1f}H{vorn + 13}L{vorn + 6} {tu:.1f}H{vorn - 6}z"/>'
    deckel = f'<path class="wand" d="M{ende} {y - 10}V{y + 10}"/>'
    return (f'<svg viewBox="0 0 244 106" role="img" aria-label="PH{art}"><path class="wand" d="M230 8L10 23V37L230 52"/>'
            f'<path class="rohr" d="{weg}{hals}"/><path class="innen" d="{weg}{hals}"/>{deckel}{treiber}</svg>')


def tabelle(T):
    b, s = beispiel, [beispiel['a0']] + [x['s'] for x in beispiel['segs']]
    en = T['ordner'] == ''
    kopf = ('Segment', 'Start', 'End', 'Length') if en else ('Abschnitt', 'Anfang', 'Ende', 'Länge')
    s7 = (math.sqrt(b['s6']) + (math.sqrt(b['s8']) - math.sqrt(b['s6'])) * b['l5'] / (b['l5'] + b['l6'])) ** 2
    zeilen = [(i + 1, s[i], s[i + 1], x['l']) for i, x in enumerate(b['segs'])]
    zeilen += [(5, b['s6'], round(s7), b['l5']), (6, round(s7), b['s8'], b['l6']), (7, b['s8'], b['s9'], b['l7'])]
    ort = {1: 'Horn', 5: 'Rear path' if en else 'Hinterer Weg'}
    return ('<div class="rolle"><table style="max-width:44rem"><tr><th></th>' + ''.join(f'<th class="z">{k}</th>' for k in kopf) + '</tr>'
            + ''.join(f'<tr><th>{ort.get(n, "")}</th><td class="z">{n}</td><td class="z">{a} cm²</td><td class="z">{e} cm²</td><td class="z">{l} cm</td></tr>' for n, a, e, l in zeilen)
            + '</table></div>')


def fuelle(text, werte):
    aus = re.sub(r'\{([\w-]+)\}', lambda m: str(werte[m[1]]), text)
    return re.sub(r'\{([\w-]+)\}', lambda m: str(werte[m[1]]), aus)


def pfad(s, seite):
    return SPRACHEN[s]['ordner'] + ('' if seite == 'start' else seite + '/')


def baue(s, seite):
    T, S = SPRACHEN[s], SPRACHEN[s]['seiten'][seite]
    hier = pfad(s, seite)
    w = '../' * hier.count('/')
    link = {p: (w + pfad(s, p)) or './' for p in SEITEN}
    anleitung = REPO + ('/blob/main/docs/en/manual.md' if s == 'en' else '/blob/main/docs/de/anleitung.md')
    zahl, hersteller = treiber(s)
    werte = {
        'w': w, 'repo': REPO, 'release': f'{REPO}/releases/tag/{marke}', 'version': marke.lstrip('v'), 'anleitung': anleitung, **link,
        'treiber': zahl, 'hersteller': html.escape(hersteller), 'probe': probe(T), 'ph_tabelle': tabelle(T),
        'ph_liter': kurven['ph']['liter'], 'ph_f3': kurven['ph']['f3'], 'ph_pegel': kurven['ph']['pegel'],
        'laden': T['laden_da' if marke else 'laden_fehlt'], **{f'ph{i}': schema(i) for i in (1, 2, 3, 4)},
        'tun': '<div class="tun"><a class="knopf" href="{}">{}</a><p>{}</p></div>'.format(
            '#download' if marke else REPO, T['knopf_da' if marke else 'knopf_code'], T['tun_da' if marke else 'tun_fehlt']),
    }
    nav = ''.join(f'<a href="{link[p]}"{" aria-current=page" if p == seite else ""}>{T["nav"][p]}</a>' for p in SEITEN) + f'<a href="{anleitung}">{T["nav"]["anleitung"]}</a>'
    sprachen = ''.join(f'<a class="sprache" hreflang="{o}" lang="{o}" href="{(w + pfad(o, seite)) or "./"}">{SPRACHEN[o]["sprache"]}</a>' for o in SPRACHEN if o != s)
    andere = ''.join(f'<link rel="alternate" hreflang="{o}" href="{ADRESSE}{pfad(o, seite)}">' for o in SPRACHEN) + f'<link rel="alternate" hreflang="x-default" href="{ADRESSE}{pfad("en", seite)}">'
    app = {
        '@context': 'https://schema.org', '@type': 'SoftwareApplication', 'name': 'Open Horn Designer', 'url': ADRESSE + pfad(s, 'start'), 'description': S['text'],
        'applicationCategory': 'DesignApplication', 'operatingSystem': 'macOS, Windows', 'inLanguage': list(SPRACHEN), 'isAccessibleForFree': True,
        'license': REPO + '/blob/main/LICENSE', 'sameAs': REPO, 'image': ADRESSE + 'vorschau.png', 'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'EUR'},
        **({'softwareVersion': marke.lstrip('v'), 'downloadUrl': f'{REPO}/releases/tag/{marke}'} if marke else {}),
    }
    titel, text = html.escape(S['titel']), html.escape(S['text'])
    fuss = ''.join(f'<li><a href="{fuelle(u, werte)}">{n}</a></li>' for n, u in T['fuss_links'])
    seite_html = f'''<!doctype html>
<html lang="{s}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{titel}</title>
<meta name="description" content="{text}">
<link rel="canonical" href="{ADRESSE}{hier}">
{andere}
<meta property="og:type" content="website"><meta property="og:site_name" content="Open Horn Designer">
<meta property="og:title" content="{titel}"><meta property="og:description" content="{text}">
<meta property="og:url" content="{ADRESSE}{hier}"><meta property="og:image" content="{ADRESSE}vorschau.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#18181a">
<link rel="icon" href="{w}logo.svg" type="image/svg+xml">
<link rel="stylesheet" href="{w}stil.css">
<script type="application/ld+json">{json.dumps(app, ensure_ascii=False)}</script>
</head>
<body>
<header class="kopf"><div class="breit"><a class="marke" href="{link['start']}"><img src="{w}logo.svg" width="34" height="34" alt="" style="width:34px;border:0;border-radius:0">Open Horn Designer</a>
<nav aria-label="{T['springe']}">{nav}</nav>{sprachen}</div></header>
<main>{fuelle(S['inhalt'], werte)}</main>
<footer><div class="breit"><ul>{fuss}</ul><p>{T['fuss']}</p></div></footer>
</body>
</html>
'''
    datei = ziel / hier / 'index.html'
    datei.parent.mkdir(parents=True, exist_ok=True)
    datei.write_text(seite_html)


for s in SPRACHEN:
    for seite in SEITEN:
        baue(s, seite)
for ordner in ('bilder', 'schrift'):
    shutil.copytree(HIER / ordner, ziel / ordner, dirs_exist_ok=True)
shutil.copy(HIER / 'stil.css', ziel)
shutil.copy(HIER / 'entwuerfe/ph.json', ziel / 'paraflex-ph1-18.json')
shutil.copy(WURZEL / 'docs/images/logo.svg', ziel)
shutil.copy(WURZEL / 'docs/images/social-preview.png', ziel / 'vorschau.png')
shutil.copy(WURZEL / 'app/assets/schrift/Inter-LIZENZ.txt', ziel / 'schrift')
adressen = ''.join(f'<url><loc>{ADRESSE}{pfad(s, p)}</loc></url>' for s in SPRACHEN for p in SEITEN)
(ziel / 'sitemap.xml').write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{adressen}</urlset>\n')
print(f'{len(SPRACHEN) * len(SEITEN)} Seiten in {ziel}')
