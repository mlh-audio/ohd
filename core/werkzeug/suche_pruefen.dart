/// Lange Pruefung der Suche, vor jeder Veroeffentlichung von Hand: `dart run werkzeug/suche_pruefen.dart [Bauformen] [Laeufe] [Treiber] [von,bis,Liter,Welligkeit]`, Dauer einige Minuten.
///
/// Je Bauform: 20 Laeufe mit verschiedenem Zufall, eine hundertmal laengere Suche als Massstab und das fruehere zufaellige Klettern am selben Pflichtenheft.
/// Ziel: Streuung und Abstand zum Massstab hoechstens 0,3 dB, nie mehr als 0,05 dB schlechter als der beste Kletterlauf. Die kurzen Pruefungen stehen in test/suche_test.dart.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';

/// Die Suche bis Version 0.1: 600 zufaellige Schritte an den Reglern, erst weit, dann eng.
Fund? klettern(Json start, Pflichtenheft g, int saat) {
  final p = Pruefer(g, Suchziel.laut, fein: true), r = regler[start['type']]!, z = m.Random(saat);
  Fund? wert(Json d) {
    try {
      final q = pruefe(d), e = p.pruefe(q);
      return e == null ? null : (entwurf: q, leistung: e.leistung, punkte: e.hart, verstoss: e.verstoss);
    } on Fehler {
      return null;
    }
  }

  var b = wert(start)!;
  for (var n = 1; n <= 600; n++) {
    final d = kopie(b.entwurf) as Json, weite = .35 * m.pow(.06, n / 600);
    for (final s in r) {
      if (r.length > 1 && z.nextDouble() >= .6) continue;
      s.setze(d, s.raste(s.wert(d) + (z.nextDouble() * 2 - 1) * weite * (s.max - s.min)).clamp(s.min, s.max));
    }
    final f = wert(d);
    if (f != null && besser(f, b)) b = f;
  }
  return b;
}

Future<void> main(List<String> a) async {
  final typen_ = a.isEmpty || a[0] == 'alle' ? typen.keys.toList() : a[0].split(','), laeufe = a.length > 1 ? int.parse(a[1]) : 20;
  final db = Treiberdb(jsonDecode(File('../app/assets/daten/treiberdatenbank.json').readAsStringSync()));
  final treiber = a.length > 2 ? a[2] : '18 Sound 18LW2400 4 Ohm', zahlen = [for (final x in a.length > 3 ? a[3].split(',') : const ['40', '100', '200', '5']) double.parse(x)];
  final g = Pflichtenheft(von: zahlen[0], bis: zahlen[1], volumen: zahlen[2], welligkeit: zahlen[3], impedanz: null);
  // Gedruckt werden Punkte: Pegel in dB minus ein kleiner Abzug fuer Volumen und Welligkeit
  final kerne = Platform.numberOfProcessors;
  Future<List<Fund?>> rechne(List<Suchauftrag> l) => Isolate.run(() => rechneAuftraege(l));
  var gut = true;
  for (final t in typen_) {
    final d = pruefe(neu('x', t, db.finde(treiber).drv())), basis = suchbasis(d), n = suchumfang(basis, g), uhr = Stopwatch()..start();
    Suchauftrag auf(int saat, int versuche) => (basis: basis, ziel: Suchziel.laut, heft: g, start: startwerte(basis, g), versuche: versuche, saat: saat);
    // Ein Lauf ist, was auch die App rechnet: vier Anlaeufe, der beste zaehlt
    final l = (await verteile([for (var i = 0; i < laeufe * 4; i++) auf(1000 * (i ~/ 4) + i % 4, n)], rechne, kerne: kerne))!;
    final jeLauf = uhr.elapsedMilliseconds * kerne / laeufe / 1000;
    final lang = (await verteile([for (var i = 0; i < 50; i++) auf(777000 + i, n * 4)], rechne, kerne: kerne))!;
    final alt = await Future.wait([for (var i = 0; i < 4; i++) Isolate.run(() => [for (var k = i; k < laeufe; k += 4) klettern(d, g, k)])]);
    Fund bester(Iterable<Fund?> x) => x.whereType<Fund>().reduce((a, b) => besser(b, a) ? b : a);
    final x = [for (var i = 0; i < laeufe; i++) bester(l.sublist(4 * i, 4 * i + 4))], masstab = bester([...lang, ...x]), altB = bester(alt.expand((e) => e));
    String f(double v) => v.toStringAsFixed(2);
    if (masstab.verstoss > 0) {
      final ok = x.every((e) => e.verstoss > 0 && e.verstoss < masstab.verstoss + .3) && altB.verstoss >= masstab.verstoss - .01;
      gut &= ok;
      print('${ok ? 'gut ' : 'FEHL'} ${t.padRight(7)} nicht erfuellbar, daneben ${f(masstab.verstoss)}, Laeufe bis ${f(x.map((e) => e.verstoss).reduce(m.max))}');
      continue;
    }
    final p = [for (final e in x) if (e.verstoss == 0) e.punkte]..sort(), ok = p.length == laeufe && masstab.punkte - p.first <= .3 && !(altB.verstoss == 0 && altB.punkte > p.first + .05);
    gut &= ok;
    final altOk = [for (final e in alt.expand((e) => e)) if (e != null && e.verstoss == 0) e.punkte]..sort();
    print('${ok ? 'gut ' : 'FEHL'} ${t.padRight(7)} Massstab ${f(masstab.punkte)}, ${p.length}/$laeufe Laeufe ${p.isEmpty ? '' : '${f(p.first)} bis ${f(p.last)}'}, frueher ${altOk.length}/$laeufe erlaubt${altOk.isEmpty ? '' : ', ${f(altOk.first)} bis ${f(altOk.last)}'}, ${jeLauf.toStringAsFixed(1)} s Rechenzeit je Lauf');
  }
  exitCode = gut ? 0 : 1;
}
