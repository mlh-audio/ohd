// Paraflex PH1 bis PH4 gegen Kurven aus Hornresp 60.90: konische, exponentielle und parabolische Abschnitte, Flaechenspruenge,
// Aufstellung, Kabelwiderstand, genauere Spule, Daemmstoff in den Abschnitten 5 bis 7 (den gibt Hornresp nur mit 2 Nachkommastellen aus).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:test/test.dart';

List<double> liste(Object? x) => [for (final v in x as List) (v as num).toDouble()];
double winkel(double a, double b) => (a - b - 360 * ((a - b) / 360).round()).abs();

void main() {
  final daten = jsonDecode(File('test/hornresp_paraflex.json').readAsStringSync()) as Map, faelle = daten['faelle'] as Map;
  void gleich(List<double> wir, Object? hornresp, double grenze, String wo, [double Function(double, double)? abstand]) {
    final h = liste(hornresp);
    for (var i = 0; i < h.length; i++) expect((abstand ?? (a, b) => (a - b).abs())(wir[i], h[i]), lessThanOrEqualTo(grenze), reason: '$wo, Punkt $i');
  }

  test('PH1 bis PH4: Pegel, Impedanz, Hub, Phase und akustische Impedanz wie Hornresp', () {
    expect({for (final n in faelle.keys) (n as String)[2]}, {'1', '2', '3', '4'});
    for (final MapEntry(key: n, value: o) in faelle.entries) {
      final h = o['hornresp'] as Map, k = kurven(leseHornresp(o['datei']).entwurf, liste(h['f']), alles: true);
      gleich(k.spl, h['spl'], .001, '$n Pegel');
      gleich(k.z, h['ze'], 1e-3, '$n Impedanz', (a, b) => (a / b - 1).abs());
      gleich(k.hub, h['hub'], 1e-4, '$n Hub');
      gleich(k.phase, h['phase'], .01, '$n Phase', winkel);
      gleich(k.zPhase, h['zphase'], .01, '$n Phase der Impedanz', winkel);
      if (h.containsKey('ra')) {
        gleich(k.mehr!.halsR, h['ra'], .001, '$n akustische Impedanz, Realteil', (a, b) => (a - b).abs() / (1 + b.abs()));
        gleich(k.mehr!.halsX, h['xa'], .001, '$n akustische Impedanz, Imaginaerteil', (a, b) => (a - b).abs() / (1 + b.abs()));
      }
    }
  });

  test('Daemmstoff in den Abschnitten 5 bis 7 wie Hornresp', () {
    for (final MapEntry(key: n, value: o) in (daten['daemmstoff'] as Map).entries) {
      final h = o['hornresp'] as Map, d = leseHornresp(faelle[o['fall']]['datei']).entwurf;
      for (var i = 0; i < 3; i++) (d['ph'] as Map)['fr${i + 5}'] = o['fr'][i];
      final k = kurven(pruefe(d), liste(h['f']));
      gleich(k.spl, h['spl'], .01, '$n Pegel');
      gleich(k.phase, h['phase'], .05, '$n Phase', winkel);
    }
  });

  test('Formen der Abschnitte 5 bis 7 ueberstehen Schreiben und Lesen, Daemmstoff wird gemeldet', () {
    for (final f6 in [0, 1, 2]) {
      for (final f7 in [0, 1, 2]) {
        final d = leseHornresp(faelle['pa1con']['datei']).entwurf;
        (d['ph'] as Map).addAll(<String, dynamic>{'f6': f6, 'f7': f7});
        final w = schreibeHornresp(pruefe(d)), z = leseHornresp(w.text).entwurf, f = [for (var i = 0; i < 40; i++) 20.0 * m.pow(1.1, i)];
        final a = kurven(pruefe(d), f).spl, b = kurven(z, f).spl;
        for (var i = 0; i < f.length; i++) expect(b[i], closeTo(a[i], 1e-9));
        expect(w.hinweise.any((x) => x.contains('5 bis 7')), isFalse);
        (d['ph'] as Map)['fr6'] = 1000;
        expect(schreibeHornresp(pruefe(d)).hinweise.any((x) => x.contains('5 bis 7')), isTrue);
      }
    }
  });
}
