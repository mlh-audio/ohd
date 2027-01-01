import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:test/test.dart';

const drv = <String, dynamic>{'re': 5.5, 'le': 1.6, 'bl': 25.7, 'mmd': 159.9, 'cms': .08611, 'rms': 6.83, 'sd': 880, 'xmax': 14.5, 'pe': 1600};
double maxAb(List<num> a, List<num> b) => [for (var i = 0; i < a.length; i++) (a[i] - b[i]).abs().toDouble()].reduce(m.max);
Matcher fehler(String t) => throwsA(isA<Fehler>().having((e) => e.text, 'text', contains(t)));

void main() {
  final f = logRaster(15, 400, 100);

  test('Einbaumasse: Korb und Gesamttiefe springen nur ein, wenn Ausschnitt oder Einbautiefe fehlen', () {
    final a = Datenblatt('Konus', {'Korbdurchmesser (mm)': 280, 'Gesamttiefe (mm)': 150}), b = Datenblatt('Konus', {'Ausschnitt (mm)': 284, 'Korbdurchmesser (mm)': 280, 'Einbautiefe (mm)': 138, 'Gesamttiefe (mm)': 150});
    expect([a.oeffnung, a.einbautiefe, b.oeffnung, b.einbautiefe], [280, 150, 284, 138]);
    expect([b.kurz()['cutout_mm'], b.kurz()['depth_mm']], [284, 138]);
    expect(Datenblatt('Konus', {'Ausschnitt (mm)': 353, 'Korbdurchmesser (mm)': 355}).oeffnung, 355, reason: 'der Korb muss hindurch');
    expect([a.einbau()['ausschnitt_mm'], a.einbau()['korb_hinten_mm']], [null, 280], reason: 'das Datenblatt selbst bleibt unveraendert');
  });

  test('Beispiele der unabhaengigen Python-Fassung: gleiche Zahlen fuer jeden Typ', () {
    final soll = jsonDecode(File('test/beispiele/erwartet.json').readAsStringSync()) as Map, F = [for (final x in soll['f_hz']) (x as num).toDouble()];
    expect((soll['entwuerfe'] as Map).keys.toSet(), typen.keys.toSet());
    for (final MapEntry(key: t, value: w) in (soll['entwuerfe'] as Map).entries) {
      final d = jsonDecode(File('test/beispiele/$t.json').readAsStringSync());
      expect(gleich(pruefe(d), d), isTrue, reason: t);
      final k = kurven(d, F);
      for (final (n, l) in [('spl', k.spl), ('z', k.z), ('hub', k.hub)]) expect(maxAb(l, (w[n] as List).cast<num>()), lessThan(1e-3), reason: '$t $n');
    }
  });

  test('Mehrere Netze nacheinander auf einem Rechner = jedes einzeln', () {
    final R = Rechner(f), ds = [for (final t in typen.keys) pruefe(neu('x', t, drv))];
    for (final d in [...ds, ...ds.reversed]) {
      expect(maxAb(R.rechne(netz(d), umgebung(d), wiederverwenden: true).spl, kurven(d, f).spl), 0, reason: d['type']);
    }
  });

  test('Energie: Schallleistung nie groesser als die elektrische', () {
    for (final t in typen.keys) {
      for (final w in kurven(pruefe(neu('x', t, drv)), f, alles: true).mehr!.wirkungsgrad) expect(w, inInclusiveRange(0, 100 + 1e-9), reason: t);
    }
  });

  test('Hornresp-Datei schreiben und lesen gibt denselben Pegel', () {
    for (final t in ['closed', 'br', 'horn', 'th', 'bp8p', 'ph', 'dbr']) {
      final d = pruefe(setze(neu('x', t, drv, {'c': 344}), t == 'br' ? {'br.np': 1, 'br.ek': .1952 * m.pi} : null)), z = leseHornresp(schreibeHornresp(d).text).entwurf;
      expect(maxAb(kurven(d, f).spl, kurven(z, f).spl), lessThan(.01), reason: t);
    }
  });

  test('Kanal mit genau einer halben Wellenlaenge gibt keinen Ausreisser', () {
    // 210 cm bei 343 m/s: 490 Hz ist 3 * lambda / 2
    final d = pruefe(neu('x', 'tl', drv));
    d['tl']['segs'] = [<String, dynamic>{'s': d['tl']['a0'], 'l': 210, 'form': 'con'}];
    final k = kurven(d, [489.999, 490, 490.001]);
    expect((k.spl[1] - (k.spl[0] + k.spl[2]) / 2).abs(), lessThan(1e-3));
  });

  test('Eckiger Port rechnet wie ein runder mit gleicher Flaeche', () {
    for (final t in ['br', 'bp']) {
      final rund = pruefe(setze(neu('x', t, drv), {'$t.np': 1, '$t.d': 2 * m.sqrt(30 * 5 / m.pi)})), eckig = pruefe(setze(neu('x', t, drv), {'$t.np': 1, '$t.pb': 30, '$t.ph': 5}));
      final a = kurven(rund, f), b = kurven(eckig, f);
      expect(maxAb(a.spl, b.spl), lessThan(1e-9), reason: t);
      expect(maxAb(a.v, b.v), lessThan(1e-9), reason: t);
      expect(abstimmung(eckig), closeTo(abstimmung(rund)!, 1e-9));
      expect(luftvolumen(eckig), closeTo(luftvolumen(rund), 1e-9));
      expect(gleich(pruefe(jsonDecode(jsonEncode(eckig))), eckig), isTrue);
      expect(zusaetze(eckig), containsAll(['$t.pb', '$t.ph']));
      // Abstimmung stellen, groesser bauen, wieder rund
      expect(abstimmung(setze(eckig, {'$t.fb': 40})), closeTo(40, 1e-6));
      final doppelt = skaliere(eckig, 2)[t];
      expect([doppelt['pb'], doppelt['ph']], [60, 10]);
      final zurueck = pruefe(setze(eckig, {'$t.d': 15}));
      expect(portEckig(zurueck[t]), isFalse);
      expect(zurueck[t].keys, isNot(contains('pb')));
      // Hornresp kennt nur die Flaeche
      final h = schreibeHornresp(eckig);
      expect(h.hinweise.join(), contains('Breite und Hoehe'));
      expect(portflaeche(leseHornresp(h.text).entwurf[t]), closeTo(150, .01));
      expect([for (final r in reglerFuer(eckig)) r.id], containsAll(['$t.pb', '$t.ph']));
      expect([for (final r in reglerFuer(rund)) r.id], contains('$t.d'));
    }
    final d = neu('x', 'br', drv);
    expect(() => pruefe(setze(d, {'br.pb': 30})), fehler('Breite und'));
    expect(() => setze(d, {'br.pb': 30, 'br.ph': 5, 'br.fb': 200}), fehler('30 x 5 cm'));
    final z = auslegen(pruefe(setze(d, {'br.np': 1, 'br.pb': 30, 'br.ph': 5})))['br'];
    expect([z['np'], z['pb']], [1, 30]);
  });

  test('Entwurf: verstaendliche Fehler', () {
    final d = neu('x', 'br', drv);
    expect(() => pruefe(setze(d, {'br.vb': -5})), fehler('br.vb'));
    expect(() => setze(d, {'br.volumen': 5}), fehler('br.volumen'));
    expect(() => pruefe({...d, 'drv': {...drv, 'bl': 'viel'}}), fehler('keine Zahl'));
    expect(() => setze(d, {'br.fb': 200}), fehler('Port waere kuerzer'));
  });

  test('Vereinfachte Paraflex: Kammer und langer Weg vor der Membran, Magnetseite im kurzen Weg', () {
    final n = netz(pruefe(jsonDecode(File('test/beispiele/pf.json').readAsStringSync())));
    double weg(int i) => n.teile.whereType<Kanal>().firstWhere((k) => k.i == i).st.fold(0.0, (s, e) => s + e.L);
    expect(n.teile.whereType<Kammer>().single.i, n.treiber.vorn);
    expect(weg(n.treiber.vorn), closeTo(2.6, 1e-9));
    expect(weg(n.treiber.hinten), closeTo(.8, 1e-9));
  });

  test('Neue Funktionen wirken und stehen im Entwurf', () {
    final d = pruefe(neu('x', 'horn', drv)), n = pruefe(setze(d, {'env.boxen': 2}));
    expect(zusaetze(d), isEmpty);
    expect(zusaetze(n), ['env.boxen']);
    expect(maxAb(kurven(d, f).spl, kurven(n, f).spl), greaterThan(1));
    for (final form in ['tra', 'os']) {
      final x = pruefe(setze(d, {'horn.segs.1.form': form}));
      expect(zusaetze(x).single, contains(form));
      expect(kurven(x, f).spl.every((v) => v.isFinite), isTrue);
    }
  });

  test('Zusaetze am Gehaeuse: geschlossene Muendung, Port, Daemmschicht, Spule, Abstand, Zusatzmasse', () {
    Json mit(String t, Map<String, dynamic> w) => pruefe(setze(pruefe(neu('x', t, drv)), w));
    List<double> spl(Json d) => kurven(d, f).spl;
    final horn = mit('horn', {'horn.vrc': 60});
    // Port ohne pa steht nicht im Entwurf, der Rest nur, wenn er wirkt
    expect(zusaetze(mit('horn', {'horn.pl': 30, 'horn.pq': 7})), isEmpty);
    expect(mit('horn', {'horn.pa': 100, 'horn.zu': true})['horn'], allOf(containsPair('zu', 1), containsPair('pa', 100)));
    // geschlossen ohne Port: nur die Membran strahlt, die Kammer zaehlt nicht
    final zu = mit('horn', {'horn.vrc': 60, 'horn.zu': 1});
    expect(netz(zu).oeffnungen.map((o) => o.name), ['Membran']);
    expect(luftvolumen(horn) - luftvolumen(zu), closeTo(60, 1e-9));
    expect(netz(mit('horn', {'horn.vrc': 60, 'horn.zu': 1, 'horn.pa': 100})).oeffnungen.map((o) => o.name), ['Port']);
    // Schicht so dick wie die Kammer tief = ganz gefuellt
    final voll = {'closed.lrc': 40, 'closed.fr': 8000};
    expect(maxAb(spl(mit('closed', voll)), spl(mit('closed', {...voll, 'closed.tal': 40}))), lessThan(1e-9));
    expect(maxAb(spl(mit('closed', voll)), spl(mit('closed', {...voll, 'closed.tal': 5}))), greaterThan(.01));
    // Verluste der Spule aendern den Schall, nicht die Impedanz. Mit genauerem Spulenmodell wirken sie nicht
    final vl = mit('horn', {'horn.vrc': 60, 'drv.vl': 1});
    expect(maxAb(spl(horn), spl(vl)), greaterThan(.1));
    expect(maxAb(kurven(horn, f).z, kurven(vl, f).z), 0);
    expect(maxAb(spl(mit('br', {'drv.leb': .3})), spl(mit('br', {'drv.leb': .3, 'drv.vl': 1}))), 0);
    // weit auseinander: Leistungen addieren sich, dicht beieinander wie ohne Abstand
    expect(maxAb(spl(mit('tl', {})), spl(mit('tl', {'env.abst': .001}))), lessThan(1e-6));
    expect(maxAb(spl(mit('tl', {})), spl(mit('tl', {'env.abst': 200}))), greaterThan(.5));
    expect(abstimmung(mit('pm', {'pm.mz': 200}))!, lessThan(abstimmung(mit('pm', {}))!));
  });

  test('Filter und Weiche gehen durch die Hornresp-Datei, AKABAK-Skript', () {
    final d = pruefe(setze(neu('x', 'closed', drv, {'c': 344}), {'env.filter': {...neuerFilter(), 'hp': {'f': 40, 'art': 'q', 'n': 4, 'q': .9}, 'eq': [{'art': 'tief', 'f': 90, 'g': -4, 'q': .8}]}}));
    final z = leseHornresp(schreibeHornresp(d).text).entwurf;
    expect(maxAb(kurven(d, f).spl, kurven(z, f).spl), lessThan(.01));
    final w = pruefe(setze(d, {'env.filter': neuerFilter(), 'env.passiv': [{'wo': 's', 'l': 2.5}, {'wo': 'p', 'innen': 'p', 'r': 8, 'c': 33.3}]}));
    final y = leseHornresp(schreibeHornresp(w).text).entwurf;
    expect(gleich(y['env']['passiv'], w['env']['passiv']), isTrue);
    final a = schreibeAkabak(pruefe(neu('Hörn', 'horn', drv)));
    expect(a.text, allOf(contains('|Hoern'), contains("Def_Driver 'Treiber'"), contains('  Waveguide '), contains("  Radiator 'Muendung'")));
    expect(() => schreibeAkabak(pruefe(neu('x', 'pm', drv))), fehler('Passivmembran'));
  });

  test('Treiberdatenbank: genauer Name gewinnt, Luecken werden gemeldet', () {
    Json t(String modell, [Map<String, dynamic> mehr = const {}]) => {'Hersteller': 'X&Y', 'Modell': modell, 'Größe (Zoll)': 12, ...mehr};
    final db = Treiberdb({
      'daten': {
        'Konus': [
          t('12A', {'Re (Ohm)': 5, 'Bl (Tm)': 20, 'Sd (cm²)': 530, 'Mms (g)': 80, 'Cms (mm/N)': .15, 'Rms (kg/s)': 4, 'Xmax (mm)': 8, 'AES-Leistung (W)': 700}),
          t('12AB'),
        ],
      },
    });
    expect(db.finde('x&y 12a').id, 'X&Y 12A');
    expect(() => db.finde('12'), fehler('nicht eindeutig'));
    expect(() => db.finde('99'), fehler('steht nicht'));
    expect(() => db.finde('12AB').drv(), fehler('Es wird nichts geraten'));
    expect(db.suche().single.id, 'X&Y 12A');
    final d = db.finde('X&Y 12A').drv();
    expect(d['mmd'], closeTo(80 - 8 / 3 * 1.205 * m.pow(m.sqrt(.053 / m.pi), 3) * 1000, 1e-3));
    expect(d['quelle']['abgeleitet']['Mmd'], startsWith('abgeleitet'));
  });
}
