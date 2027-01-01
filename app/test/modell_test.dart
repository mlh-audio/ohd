import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:open_horn_designer/src/ansichten.dart';
import 'package:open_horn_designer/src/beschriftung.dart';
import 'package:open_horn_designer/src/modell.dart';

void main() {
  final db = ausDatenbank(Treiberdb(jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())));

  test('Treiberdatenbank ist rechenbar', () {
    expect(db.length, greaterThan(300));
    for (final t in db) expect(thieleSmall(t.drv).fs, inInclusiveRange(10, 1000), reason: t.id);
  });

  test('Kennzahlen, Regler und Hinweise wie im Prototyp', () {
    void nah(num? a, num? b, String wo, [double tol = 1e-3]) {
      expect(a == null, b == null, reason: '$wo: $a statt $b');
      if (a != null) expect(a, closeTo(b!, tol * (1 + b.abs() * .01)), reason: wo);
    }

    for (final f in jsonDecode(File('test/daten/prototyp.json').readAsStringSync()) as List) {
      final t = f['t'] as String, drv = (f['drv'] as Json)..['wiring'] = 'parallel';
      final d = neuerEntwurf('t', t, drv), r = rein(d), e = kennwerte(r);
      nah(e.z.f3, f['f3'], '$t f3');
      nah(e.z.bezug, f['ref'], '$t Pegel');
      nah(e.z.welligkeit, f['ripple'], '$t Welligkeit');
      nah(e.z.zMin, f['z'], '$t Zmin');
      nah(e.z.volumen, f['vol'], '$t Volumen');
      nah(e.max50, f['max50'], '$t max50');
      nah(e.z.fb, f['fb'], '$t fb');
      nah(e.hubPassiv, f['xpm'], '$t Hub PM');
      expect([for (final h in auffaelligkeiten(r, e)) h.$1], f['h'], reason: '$t Hinweise');
      expect(regler[t]!.length, (f['reg'] as List).length, reason: t);
      for (final (i, q) in (f['reg'] as List).indexed) {
        final g = regler[t]![i], n = kopie(d) as Json, wo = '$t ${q['label']}';
        expect((g.name, g.min, g.max, g.einheit), (q['label'], q['min'], q['max'], q['einheit']), reason: wo);
        g.setze(n, (q['v'] as num).toDouble());
        final x = rein(n), y = kennwerte(x);
        nah(g.wert(n), q['ist'], '$wo Wert');
        nah(y.z.f3, q['f3'], '$wo f3');
        nah(y.z.bezug, q['ref'], '$wo Pegel');
        nah(y.z.volumen, q['vol'], '$wo Volumen');
        nah(y.max50, q['max50'], '$wo max50');
        expect([for (final h in auffaelligkeiten(x, y)) h.$1], q['h'], reason: '$wo Hinweise');
      }
    }
  });

  test('Alle Diagramme liefern endliche Werte, alle Dateien gehen hin und zurück', () {
    final s = Rechenspeicher(), zeit = Stopwatch()..start();
    for (final t in bauformen.keys) {
      final d = neuerEntwurf('Test $t', t, db.first.drv);
      for (final v in ansichten.keys) {
        if (bilder.contains(v)) continue;
        for (final (_, p) in s.linien(d, bereiche[2], v)) expect(p.y.every((x) => x.isFinite), isTrue, reason: '$t $v');
      }
      final e = oeffne(alsDatei(d)).entwurf;
      expect(rein(e), rein(d), reason: t);
      if (t == 'pf') continue;
      final h = oeffne(schreibeHornresp(rein(d)).text).entwurf;
      expect(kennwerte(rein(h)).z.zMin, closeTo(kennwerte(rein(d)).z.zMin, 1.5), reason: t);
    }
    // ignore: avoid_print
    print('Alle Diagramme und Dateien: ${zeit.elapsedMilliseconds} ms');
    final z = Stopwatch()..start();
    s.kurven(neuerEntwurf('x', 'horn', db[3].drv), bereiche[2]);
    // ignore: avoid_print
    print('Ein Horn 20 bis 1000 Hz: ${z.elapsedMilliseconds} ms');
  });

  test('Zahlen und Texte', () {
    expect(fmt(-0.04), '0,0');
    expect(fmt(-3.25), '−3,3');
    expect(lies('−3,5'), -3.5);
    expect(lies('abc'), isNull);
    expect(deutscheMeldung('Muendung groesser, ausserhalb, Quelle, neue Hoerner, Frequenz, aktuell, Daemmstoff fuellt'), 'Mündung größer, außerhalb, Quelle, neue Hörner, Frequenz, aktuell, Dämmstoff füllt');
    expect(leseKurve('* x\n20  78,5\n25  83,1\n31,5  88,0'), [[20, 78.5], [25, 83.1], [31.5, 88]]);
    expect(() => leseKurve('abc'), throwsA(isA<Fehler>()));
    // Impedanz: ZMA mit Phase, REW mit Kopfzeilen, ohne Phase
    expect(leseKurve('* x\n20 8.5 35\n25 14.2 41\n31.5 38 -12', impedanz: true), [[20, 8.5, 35], [25, 14.2, 41], [31.5, 38, -12]]);
    expect(leseKurve('Freq(Hz), Z(Ohms), Phase(degrees)\n20.0, 8.5, 35\n25.0, 14.2, 41\n31.5, 38, -12', impedanz: true).last, [31.5, 38, -12]);
    expect(leseKurve('20;8,5\n25;14,2;3\n31,5;38', impedanz: true), [[20, 8.5], [25, 14.2], [31.5, 38]]);
    expect(() => leseKurve('20 -3\n25 4\n31 5', impedanz: true), throwsA(isA<Fehler>()));
  });
}
