"""Erzeugt lib/src/io/schrift.dart: Buchstaben fuer die Diagramme als Graustufen (DejaVu Sans, freie Lizenz). Aufruf: python schrift_erzeugen.py ORDNER_MIT_TTF ZIEL"""
import base64, sys, zlib
from PIL import Image, ImageDraw, ImageFont
Z = [chr(c) for c in range(32, 127)] + list("äöüÄÖÜß°²³µ·ΩéèáàóíñçøåÅØÉ€…")
aus = ['/// Erzeugt von werkzeug/schrift_erzeugen.py aus DejaVu Sans. Nicht von Hand aendern.', 'library;', '',
       '/// Zeichen in der Reihenfolge der Bilder.', "const zeichen = r'''" + "".join(Z) + "''';", '']
for name, datei, px in (("klein", "DejaVuSans.ttf", 15), ("fett", "DejaVuSans-Bold.ttf", 17)):
    f = ImageFont.truetype(f"{sys.argv[1]}/{datei}", px)
    a, d = f.getmetrics(); h = a + d; breiten, daten = [], b""
    for z in Z:
        w = max(1, round(f.getlength(z))); b = Image.new("L", (w + 2, h)); ImageDraw.Draw(b).text((1, 0), z, 255, f)
        breiten.append(w); daten += b.tobytes()
    s = base64.b64encode(zlib.compress(daten, 9)).decode()
    aus += [f"const {name}Hoehe = {h};", f"const {name}Breiten = {breiten};", f"const {name}Bilder =", *[f"    '{s[i:i+150]}'" for i in range(0, len(s), 150)]]
    aus[-1] += ";"
    aus.append("")
open(sys.argv[2], "w", encoding="utf-8").write("\n".join(aus))
