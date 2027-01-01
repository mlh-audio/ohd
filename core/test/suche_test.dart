/// Kurze Pruefung der Suche bei jeder Aenderung. Die lange mit Massstab und 20 Laeufen je Bauform steht in werkzeug/suche_pruefen.dart.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:test/test.dart';

const drv = <String, dynamic>{'label': 'Gross', 're': 5.5, 'le': 1.6, 'bl': 25.7, 'mmd': 159.9, 'cms': .08611, 'rms': 6.83, 'sd': 880, 'xmax': 14.5, 'pe': 1600};
const klein = <String, dynamic>{'label': 'Klein', 're': 5.6, 'le': .5, 'bl': 7, 'mmd': 14, 'cms': 1.2, 'rms': 1, 'sd': 133, 'xmax': 6, 'pe': 80};

Future<List<Fund?>> rechne(List<Suchauftrag> l) => Isolate.run(() => rechneAuftraege(l));
final kerne = Platform.numberOfProcessors;

/// Rechnet jede Forderung selbst nach: eigenes, viel dichteres Raster und eigene Auswertung, nichts davon aus dem Suchkern.
List<String> verstoesse(Json entwurf, Pflichtenheft g) {
  final d = pruefe(entwurf), n = 1200, k = kurven(d, logRaster(g.von, g.bis, n), alles: true), o = <String>[];
  double min(List<double> x) => x.reduce(m.min);
  double max(List<double> x) => x.reduce(m.max);
  void hoechstens(String was, double ist, double? soll, double spiel) => soll != null && ist > soll + spiel ? o.add('$was $ist statt hoechstens $soll') : null;
  final mittel = k.spl.reduce((a, b) => a + b) / n, unten = [for (var i = 0; i < n; i++) if (k.f[i] < g.von * 4 / 3) k.spl[i]];
  hoechstens('Volumen', luftvolumen(d), g.volumen, 1e-6);
  hoechstens('Welligkeit', max(k.spl) - min(k.spl), g.welligkeit, .03);
  hoechstens('Pegel', -min(k.splMax), g.pegel == null ? null : -g.pegel!, .03);
  hoechstens('Abfall unten', mittel - min(unten), 3, .05);
  for (final (i, name) in k.mehr!.namen.indexed) if (name != 'Membran' && name != 'Passivmembran') hoechstens('Luft in $name', max(k.mehr!.geschwindigkeit[i]), g.luft, .03);
  hoechstens('Impedanz', -min(kurven(d, logRaster(20, 300, n)).z), g.impedanz == null ? null : -g.impedanz!, .01);
  return o;
}

Future<Fund> laut(Json basis, Pflichtenheft g, {int saat = 0}) async {
  final l = (await verteile([for (var i = 0; i < 4; i++) (basis: basis, ziel: Suchziel.laut, heft: g, start: startwerte(basis, g), versuche: suchumfang(basis, g), saat: saat * 100 + i)], rechne, kerne: kerne))!;
  return l.whereType<Fund>().reduce((a, b) => besser(b, a) ? b : a);
}

Json basis(String typ, [Json d = drv]) => suchbasis(neu('x', typ, d));

void main() {
  const g = Pflichtenheft(von: 40, bis: 100, volumen: 180, welligkeit: 5);

  group('Findet sie das Beste', () {
    test('geschlossen: Vollsuche ueber das Volumen', () async {
      const h = Pflichtenheft(von: 60, bis: 120, volumen: 200, welligkeit: 9);
      final b = basis('closed'), f = await laut(b, h), p = Pruefer(h, Suchziel.laut, fein: true);
      var best = double.negativeInfinity;
      for (var v = 9.0; v <= 200; v += .1) {
        final e = p.pruefe(setze(b, {'closed.vb': v}))!;
        if (e.verstoss == 0) best = m.max(best, e.hart);
      }
      expect(f.verstoss, 0);
      expect(f.punkte, greaterThan(best - .02));
    });

    test('Bassreflex: Vollsuche ueber Volumen, Port und Laenge', () async {
      final b = basis('br'), f = await laut(b, g);
      final teile = await Future.wait([
        for (var t = 0; t < kerne; t++)
          Isolate.run(() {
            final p = Pruefer(g, Suchziel.laut, fein: true);
            var best = double.negativeInfinity;
            for (var v = 40 + 3 * t; v <= 180; v += 3 * kerne) {
              for (final np in [1, 2]) {
                for (var d = 8.0; d <= 30; d += 1) {
                  for (var l = 5.0; l <= 80; l += 3) {
                    final e = p.pruefe({...b, 'br': {...b['br'] as Json, 'vb': v, 'd': d, 'lp': l, 'np': np}});
                    if (e != null && e.verstoss == 0) best = m.max(best, e.hart);
                  }
                }
              }
            }
            return best;
          }),
      ]);
      expect(f.verstoss, 0);
      expect(f.punkte, greaterThan(teile.reduce(m.max)));
    });

    test('verschiedener Zufall, gleiches Ergebnis', () async {
      for (final t in ['horn', 'bp6p']) {
        final l = [for (var s = 0; s < 4; s++) (await laut(basis(t), g, saat: s)).leistung.pegel]..sort();
        expect(l.last - l.first, lessThan(.35), reason: '$t $l');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 4)));

  group('Haelt sie die Vorgaben ein', () {
    test('jede Bauform, von Hand nachgerechnet', () async {
      for (final t in typen.keys) {
        // Geschlossen schafft dieser Treiber 45 Hz nicht
        final h = Pflichtenheft(von: t == 'closed' ? 60 : 45, bis: 100, volumen: 200, welligkeit: 8, luft: 20);
        final f = (await verteile([(basis: basis(t), ziel: Suchziel.laut, heft: h, start: startwerte(basis(t), h), versuche: 4000, saat: 1)], rechne))!.single!;
        expect(f.verstoss, 0, reason: t);
        expect(verstoesse(f.entwurf, h), isEmpty, reason: t);
        expect(regelverstoss(f.entwurf), lessThan(1e-6), reason: t);
      }
    });

    test('Eckiger Port behaelt seine Breite', () async {
      final h = Pflichtenheft(von: 45, bis: 100, volumen: 200, welligkeit: 8, luft: 20), b = pruefe(setze(basis('br'), {'br.np': 1, 'br.pb': 40, 'br.ph': 6}));
      final e = (await optimiere(b, h, rechne: rechne, kerne: kerne))!;
      expect(e.vorschlaege, isNotEmpty);
      for (final v in e.vorschlaege) {
        expect([v.entwurf['br']['np'], v.entwurf['br']['pb']], [1, 40]);
        expect(v.entwurf['br']['ph'], isNot(6));
        expect(verstoesse(v.entwurf, h), isEmpty);
      }
    });

    test('Treiber von 6,5 bis 21 Zoll aus der Datenbank', () async {
      final db = Treiberdb(jsonDecode(File('../app/assets/daten/treiberdatenbank.json').readAsStringSync()));
      for (final (name, liter, von) in [('Dayton Audio CFC180-4', 15.0, 50.0), ('B&C 12NDL88', 70.0, 55.0), ('18 Sound 18LW1400 4 Ohm', 200.0, 40.0), ('18 Sound 21iD', 300.0, 38.0)]) {
        final h = Pflichtenheft(von: von, bis: von * 2.5, volumen: liter, impedanz: null), e = (await optimiere(pruefe(neu('x', 'br', db.finde(name).drv())), h, rechne: rechne, kerne: kerne))!;
        expect(e.vorschlaege, isNotEmpty, reason: name);
        for (final v in e.vorschlaege) expect(verstoesse(v.entwurf, h), isEmpty, reason: '$name ${v.arten}');
      }
    });

    test('Platz fuer Korb und Magnet im Kanal, keine abgewuergte Box', () async {
      final zwei = {...drv, 'n': 2, 'wiring': 'parallel'}, sd = 880.0;
      for (final t in ['th', 'ph']) {
        final f = await laut(basis(t, zwei), const Pflichtenheft(von: 40, bis: 100, volumen: 400, welligkeit: 6, luft: 20, impedanz: null)), b = f.entwurf[t] as Map, s = b['segs'] as List;
        expect(f.verstoss, 0, reason: t);
        final an = t == 'th' ? [for (final k in ['tap1', 'tap2']) zahl(s[zahl(b, k).toInt() - 1], 's')] : [zahl(s[zahl(b, 'art').toInt().isOdd ? 0 : 2], 's'), phS7(b)];
        expect(an.reduce(m.min), greaterThan(.3 * 2 * sd * .999), reason: t);
        expect(an.reduce(m.max), greaterThan(.8 * sd * .999), reason: t);
      }
      // Starker Antrieb, breiter Bereich: Ein Bandpass wird hier nur gleichmaessig, indem er fast nichts mehr abgibt. Das gilt nicht als Loesung
      final d = setze(basis('bp', {...drv, 'bl': 40}), {'bp.vr': 30, 'bp.vf': 150, 'bp.d': 9, 'bp.lp': 70});
      expect(Pruefer(const Pflichtenheft(von: 40, bis: 100, impedanz: null, welligkeit: null), Suchziel.laut).pruefe(d)!.verstoss, greaterThan(1));
    });

    test('innerer Kanal zaehlt mit: seine Luft passt zur Erhaltung der Masse', () {
      // Doppelreflex, tief unter allen Abstimmungen und dicht: durch beide Kanaele fliesst dieselbe Luft
      final d = setze(neu('x', 'dbr', drv), {'dbr.ql': 0, 'dbr.a1': 300, 'dbr.a2': 150}), k = Rechner([2, 3, 4]).rechne(netz(d), umgebung(d), innen: true);
      expect(k.vInnen[0] * 300 / (k.v[0] * 150), closeTo(1, .01));
    });
  }, timeout: const Timeout(Duration(minutes: 4)));

  group('Ist sie logisch', () {
    test('mehr Volumen und lockerere Grenzen bringen nie weniger', () async {
      for (final t in ['br', 'th']) {
        var vorher = 0.0;
        for (final v in [100.0, 140.0, 200.0, 300.0]) {
          final f = await laut(basis(t), g.mit(Muss.volumen, v));
          if (f.verstoss > 0) continue;
          expect(f.leistung.pegel, greaterThan(vorher - .3), reason: '$t $v L');
          vorher = f.leistung.pegel;
        }
        expect(vorher, greaterThan(0), reason: t);
      }
    });

    test('eine kleine Aenderung wirft nicht alles um', () async {
      final a = await laut(basis('br'), g), b = await laut(basis('br'), g.mit(Muss.von, 40.5));
      expect((a.leistung.pegel - b.leistung.pegel).abs(), lessThan(.5));
      // Das Optimum ist flach, das Volumen darf also wandern. Die alte Box muss aber fast so gut bleiben wie die neue
      final alt = Pruefer(g.mit(Muss.von, 40.5), Suchziel.laut, fein: true).pruefe(a.entwurf)!;
      expect(alt.verstoss, 0);
      expect(alt.hart, greaterThan(b.punkte - .3));
    });

    test('Vorschlaege unterscheiden sich und halten, was sie versprechen', () async {
      final e = (await optimiere(neu('x', 'br', drv), g, rechne: rechne, kerne: kerne))!, v = e.vorschlaege;
      Leistung l(Suchziel z) => v.firstWhere((x) => x.arten.contains(z)).leistung;
      expect({for (final x in v) ...x.arten}, {Suchziel.laut, Suchziel.ausgewogen, Suchziel.tief, Suchziel.glatt, Suchziel.klein});
      expect(l(Suchziel.klein).volumen, lessThan(l(Suchziel.laut).volumen));
      expect(l(Suchziel.tief).von, lessThan(l(Suchziel.laut).von));
      expect(l(Suchziel.glatt).welligkeit, lessThanOrEqualTo(l(Suchziel.laut).welligkeit));
      for (final x in v) expect(x.leistung.pegel, lessThan(l(Suchziel.laut).pegel + .3));
      expect(e.hebel.map((h) => h.muss), contains(Muss.von), reason: 'weniger tief heisst lauter');
      for (final h in e.hebel) expect(h.gewinn, greaterThan(.2));
      expect(e.auswege, isEmpty);
      final nochmal = (await optimiere(neu('x', 'br', drv), g, rechne: rechne, kerne: 1))!;
      expect(jsonEncode([for (final x in nochmal.vorschlaege) x.entwurf]), jsonEncode([for (final x in v) x.entwurf]), reason: 'haengt nicht von der Zahl der Kerne ab');
    });

    test('unloesbare Aufgaben: geht nicht, warum, und was hilft', () async {
      const zuViel = Pflichtenheft(von: 30, bis: 100, volumen: 50, pegel: 130);
      final e = (await optimiere(neu('x', 'br', drv), zuViel, rechne: rechne, kerne: kerne))!;
      expect(e.vorschlaege, isEmpty);
      expect(e.naechster!.leistung.verfehlt(zuViel), isNotEmpty);
      expect(e.auswege, isNotEmpty);
      // Ein zu hoher Pegel allein: genau dieser Wert wird genannt, und mit ihm geht es wirklich
      final laut = g.mit(Muss.pegel, 135), x = (await optimiere(neu('x', 'br', drv), laut, rechne: rechne, kerne: kerne))!;
      final w = x.auswege.firstWhere((w) => w.lockern.length == 1 && w.lockern.single.$1 == Muss.pegel);
      expect(verstoesse(w.entwurf, laut.mit(Muss.pegel, w.lockern.single.$2)), isEmpty);
      for (final a in [...e.auswege]) {
        var h = zuViel;
        for (final (m, v) in a.lockern) h = h.mit(m, v);
        expect(verstoesse(a.entwurf, h), isEmpty, reason: '${a.lockern}');
      }
    });

    test('falsche Eingaben und Abbruch', () async {
      expect(() => const Pflichtenheft(von: 80, bis: 90).pruefe(), throwsA(isA<Fehler>()));
      expect(() => const Pflichtenheft(volumen: -5).pruefe(), throwsA(isA<Fehler>()));
      var anteil = 0.0;
      expect(await optimiere(neu('x', 'br', drv), g, rechne: rechne, fortschritt: (x) => anteil = x, abbruch: () => anteil > 0), isNull);
    });
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('Treibersuche: die Vorauswahl uebersieht bei vielen Massen keinen guten Treiber', () async {
    final db = Treiberdb(jsonDecode(File('../app/assets/daten/treiberdatenbank.json').readAsStringSync()));
    final l = [for (final h in ['18 Sound', 'B&C', 'Faital', 'PRV Audio']) ...db.suche(zoll: 12, bereich: 'PA', hersteller: h)];
    expect(l.length, greaterThan(2 * suchfinale));
    final b = suchbasis(neu('x', 'ph', {...l.first.drv('vergleich'), 'n': 2, 'wiring': 'parallel'})), h = const Pflichtenheft(von: 37, bis: 100, volumen: 185, luft: 25, impedanz: null);
    final t = (await sucheTreiber(b, [for (final t in l) t.drv('vergleich')], Suchziel.laut, h, rechne: rechne, kerne: kerne, anzahl: 12))!;
    // Diese vier liegen vorn, wenn alle Treiber die volle Suche bekommen
    expect([for (final x in t) l[x.treiber].d['Modell']], containsAll(['12W2000', '12RS1066', '12HP1060', '12XL1200']));
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('Treibersuche: unabhaengig von Kernen und Reihenfolge, kleine Treiber gewinnen in kleinen Boxen', () async {
    final liste = <Json>[drv, klein, {...drv, 'label': 'Schwach', 'bl': 14, 'xmax': 5, 'pe': 200}];
    Future<List<String>> namen(List<Json> ts, int k, Suchziel z, Pflichtenheft g) async => [for (final t in (await sucheTreiber(basis('br'), ts, z, g, rechne: rechne, kerne: k))!) '${ts[t.treiber]['label']} ${t.fund.punkte}'];
    final x = await namen(liste, 1, Suchziel.laut, g);
    expect(x, await namen(liste.reversed.toList(), 3, Suchziel.laut, g));
    expect(x.first, startsWith('Gross'));
    expect((await namen(liste, kerne, Suchziel.tief, const Pflichtenheft(von: 60, bis: 120, volumen: 15))).first, startsWith('Klein'));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Treibersuche mit festen Massen: nur der Treiber wechselt, 4 und 8 Ohm sind gleich gut', () async {
    // Gleicher Motor, Spule fuer die doppelte Impedanz gewickelt
    final doppelt = <String, dynamic>{...drv, 'label': 'Doppelt', 're': drv['re'] * 2, 'le': drv['le'] * 2, 'bl': drv['bl'] * m.sqrt2};
    final liste = <Json>[drv, doppelt, {...drv, 'label': 'Schwach', 'bl': 14, 'xmax': 5, 'pe': 200}];
    final b = basis('br'), h = const Pflichtenheft(von: 40, bis: 100, luft: null, impedanz: null);
    for (final watt in [null, 200.0]) {
      final t = (await sucheTreiber(b, liste, Suchziel.laut, h, rechne: rechne, kerne: kerne, fest: true, endstufe: watt))!;
      expect(t, hasLength(3));
      for (final x in t) {
        expect(x.fund.entwurf['br'], b['br']);
        expect(x.fund.leistung.volumen, closeTo(luftvolumen(pruefe(b)), 1e-6));
      }
      Fund von(int i) => t.firstWhere((x) => x.treiber == i).fund;
      expect(von(1).leistung.pegel, closeTo(von(0).leistung.pegel, .1), reason: 'Endstufe $watt W');
      expect(t.last.treiber, 2);
    }
    final u = mitTreiber(b, drv, 200)['env']['umax'];
    expect(u * u / drv['re'], closeTo(200, 1));
  });

  test('Ein fast gerades Rohr ist kein Horn, auch nicht mit einem Trichter am Ende', () {
    Json horn(List<List<num>> w) {
      final d = neu('x', 'horn', drv);
      d['horn']['a0'] = 400;
      d['horn']['segs'] = [for (final x in w) <String, dynamic>{'s': x[0], 'l': x[1], 'form': 'con'}];
      return d;
    }

    expect(regelverstoss(horn([[700, 80], [1300, 80]])), 0);
    expect(regelverstoss(horn([[420, 80], [600, 30]])), greaterThan(.5));
    expect(regelverstoss(horn([[420, 130], [1300, 15]])), greaterThan(.3));
  });

  test('Treibersuche: die uebliche Impedanzgrenze laesst Treiber mit 4 Ohm zu, 2 Ohm nicht', () async {
    for (final (re, geht) in [(2.6, true), (1.3, false)]) {
      final f = m.sqrt(re / drv['re']), d = <String, dynamic>{...drv, 're': re, 'le': drv['le'] * f * f, 'bl': drv['bl'] * f};
      final t = (await sucheTreiber(basis('br'), [d], Suchziel.laut, const Pflichtenheft(volumen: 200), rechne: rechne))!;
      expect(t.single.fund.verstoss == 0, geht, reason: '$re Ohm');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
