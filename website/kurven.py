"""Rechnet die Beispielkurven der Webseite neu: python3 website/kurven.py PFAD/ZU/ohd

Liest website/entwuerfe/*.json, schreibt website/kurven.json. Nur noetig, wenn sich ein Entwurf oder der Rechenkern aendert.
"""
import json, os, subprocess, sys, tempfile
from pathlib import Path

HIER = Path(__file__).resolve().parent
BAND = ('60', '150')  # Hz, wie die Kennzahlen in der App


def ohd(*a):
    return subprocess.run([sys.argv[1], *map(str, a)], capture_output=True, text=True, check=True, cwd=tempfile.gettempdir()).stdout


aus = {'band_hz': [int(x) for x in BAND], 'bauformen': {}}
for t in ('closed', 'br', 'ph', 'th', 'horn'):
    datei = HIER / 'entwuerfe' / f'{t}.json'
    k = json.loads(ohd('rechnen', datei, '--bezug', *BAND, '--no-speichern', '--json'))['kennzahlen']
    with tempfile.TemporaryDirectory() as o:
        subprocess.run([sys.argv[1], 'exportieren', str(datei), 'frd', '--von', '20', '--bis', '300', '--punkte', '160'], check=True, capture_output=True, env={**os.environ, 'HOME': o})
        frd = next(Path(o).rglob('*.frd')).read_text()
    kurve = [z.split()[:2] for z in frd.splitlines() if z[:1].isdigit()]
    aus['bauformen'][t] = {
        'liter': round(k['luftvolumen_l']), 'f3': round(k['f3_hz']), 'pegel': round(k['bezugspegel_db']),
        'kurve': [[round(float(f), 2), round(float(p), 2)] for f, p in kurve],
    }
    print(t, {**aus['bauformen'][t], 'kurve': len(kurve)})
(HIER / 'kurven.json').write_text(json.dumps(aus, separators=(',', ':')) + '\n')
