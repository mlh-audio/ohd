// Gegen Kurven aus Hornresp 60.90: Spule mit Verlusten, belegte Rueckwand, geschlossene Muendung, Port am Horn, Filter, Weiche, Bandpaesse.
// gelesen: Datei einlesen und rechnen. geschrieben: Entwurf rechnen, dessen Datei Hornresp selbst geoeffnet und gerechnet hat (es rundet die Eingaben).
// bandpass: ebenso, Pegel nur mit 2 Nachkommastellen und bis 40 dB unter dem Hoechstwert.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:test/test.dart';

/// Groessere Grenzen in dB, wo Hornresp bekannt anders rechnet (Port an der Kammer, Bessel, Endkorrektur, belegte Rueckwand).
const grenzen = {'nvhn': .1, 'vh2': .1, 'vh3': .1, 'nclo4': .02, 'wv1': .005, 'mf3': .16, 'wbr': .3, 'xab': .3, 'xn2': .3, 'xpa': .1, 'xf3': .45};

void main() {
  final daten = jsonDecode(File('test/hornresp_neu.json').readAsStringSync()) as Map;
  for (final MapEntry(key: art, value: faelle) in daten.entries) {
    test('Hornresp $art: ${(faelle as Map).length} Faelle', () {
      for (final MapEntry(key: name, value: o) in faelle.entries) {
        final h = o['hornresp'] as Map, d = art == 'gelesen' ? leseHornresp(o['datei'], endstufe: true).entwurf : pruefe(o['entwurf']);
        if (name == 'xp1') d['env']['passiv'][0]['l'] = 2.3; // so rundet Hornresp
        List<double> l(String k) => [for (final x in h[k] as List) (x as num).toDouble()];
        final k = kurven(d, l('f')), s = l('spl'), mx = s.reduce(m.max);
        var spl = 0.0;
        for (var i = 0; i < s.length; i++) if (art != 'bandpass' || s[i] >= mx - 40) spl = m.max(spl, (s[i] - k.spl[i]).abs());
        expect(spl, lessThanOrEqualTo(grenzen[name] ?? const {'gelesen': 1e-4, 'bandpass': .2}[art] ?? .015), reason: '$name');
      }
    });
  }
}
