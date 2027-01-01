import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:horn_kern/befehle.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:horn_kern/src/io/ausgabesprache.dart';
import 'package:horn_kern/src/io/bild.dart';
import 'package:horn_kern/src/io/sprachtexte.dart';
import 'package:test/test.dart';

import '../werkzeug/sprachen_erzeugen.dart' as sprachen;

const drv = <String, dynamic>{'re': 5.5, 'le': 1.6, 'bl': 25.7, 'mmd': 159.9, 'cms': .08611, 'rms': 6.83, 'sd': 880, 'xmax': 14.5, 'pe': 1600};
Matcher fehler(String t) => throwsA(isA<Fehler>().having((e) => e.text, 'text', contains(t)));

void main() {
  tearDown(() => setzeAusgabesprache(null));

  test('pruefen: alle Hornresp-Faelle bestehen', () async {
    final r = await ausfuehren('verify', {});
    expect(r['cases'], hasLength(42));
    expect([for (final x in r['cases']) if (!x['passed']) x], isEmpty);
  });

  test('rechnen, vergleichen, auswerten fuer jeden Typ', () async {
    for (final t in typen.keys) {
      final d = neu('x', t, drv), r = await ausfuehren('simulate', {'design': d, 'save': false});
      expect(r['metrics']['air_volume_l'], greaterThan(0), reason: t);
      for (final w in ['curves', 'openings', 'heat', 'radiation', 'impulse', 'decay', if (typen[t]!.segs != null) 'profile']) {
        jsonEncode(await ausfuehren('analyze', {'design': d, 'what': w, 'points': 20, 'fine': w == 'curves'}));
      }
    }
  });

  test('varianten: unabhaengig von der Zahl der Kerne, beste Variante stimmt', () async {
    final d = neu('v', 'br', drv);
    final a = Auftrag(pruefe(d), [d['drv']], {'br.vb': [for (var i = 60; i < 180; i++) i], 'br.lp': [5, 10, 20]}, 0, logRaster(15, 400, 60), standardBezug);
    final x = await rechneVarianten(a, kerne: 1), y = await rechneVarianten(a, kerne: 4);
    expect(x.kz, hasLength(360 * kzFelder.length));
    expect([for (final v in x.kz) '$v'], [for (final v in y.kz) '$v']);
    final r = await ausfuehren('variants', {'design': d, 'grid': {'br.vb': [60, 100, 140], 'br.fb': {'from': 30, 'to': 50, 'step': 10}}, 'save': false});
    expect(r['calculated'] + r['not_buildable'], 9);
    final einzeln = await ausfuehren('simulate', {'design': r['best_design'], 'save': false});
    expect(einzeln['metrics'], r['best'][0]['metrics']);
    await expectLater(ausfuehren('variants', {'design': d, 'grid': {'br.vv': [1, 2]}}), fehler('br.vv'));
    await expectLater(ausfuehren('variants', {'design': d, 'grid': {'br.vb': {'from': 1, 'to': 3000, 'step': .001}}}), fehler('zu viele'));
  });

  group('Treibersuche', () {
    const klein = <String, dynamic>{'label': 'Klein', 're': 5.6, 'le': .5, 'bl': 7, 'mmd': 14, 'cms': 1.2, 'rms': 1, 'sd': 133, 'xmax': 6, 'pe': 80};
    final liste = <Json>[{...drv, 'label': 'Gross'}, klein, {...drv, 'label': 'Schwach', 'bl': 14, 'xmax': 5, 'pe': 200}];
    Future<List<Treffer>> hier(Suchteil t) async => rechneSuchteil(t);

    test('jede Bauform: Vorgaben gelten, Ergebnis haengt nicht von Kernen und Reihenfolge ab', () async {
      for (final t in typen.keys) {
        final b = suchbasis(neu('x', t, drv)), l = (await sucheTreiber(b, [liste.first], Suchziel.tief, const Vorgaben(volumen: 300), rechne: hier))!;
        expect(l.single.passt, isTrue, reason: t);
        expect(l.single.z.volumen, lessThanOrEqualTo(300.1), reason: t);
      }
      final b = suchbasis(neu('x', 'br', drv));
      Future<List<String>> namen(List<Json> ts, int kerne, Suchziel z, Vorgaben g) async => [for (final t in (await sucheTreiber(b, ts, z, g, rechne: hier, kerne: kerne))!) '${ts[t.treiber]['label']} ${t.punkte}'];
      const g = Vorgaben(volumen: 150, f3: 45);
      final x = await namen(liste, 1, Suchziel.laut, g);
      expect(x, await namen(liste.reversed.toList(), 3, Suchziel.laut, g));
      expect(x.first, startsWith('Gross'));
      expect((await namen(liste, 1, Suchziel.tief, const Vorgaben(volumen: 20))).first, startsWith('Klein'), reason: 'in 20 Litern spielt der kleine am tiefsten');
    });

    test('angepasste Masse sind besser als ein grobes Raster, unerfuellbare Vorgaben werden gemeldet', () async {
      final d = neu('x', 'br', drv), b = suchbasis(d), t = (await sucheTreiber(b, [liste.first], Suchziel.tief, const Vorgaben(volumen: 120, pegel: 118), rechne: hier))!.single;
      expect(t.z.maxSpl, greaterThanOrEqualTo(117.99));
      final r = await ausfuehren('varianten', {
        'entwurf': d, 'raster': {'br.vb': [60, 80, 100, 110], 'br.d': [10, 14, 18, 22], 'br.lp': [5, 15, 30, 45, 60]}, 'speichern': false, 'anzahl': 1, //
        'regeln': ['luftvolumen_l<=120', 'max_spl_db>=118', 'welligkeit_db<=4', 'v_max_ms<=20'],
      });
      expect(t.z.f3, lessThanOrEqualTo(r['beste'][0]['kennzahlen']['f3_hz']));
      expect((await sucheTreiber(b, liste, Suchziel.tief, const Vorgaben(volumen: 20, pegel: 140), rechne: hier))!.any((t) => t.passt), isFalse);
      var anteil = 0.0;
      expect(await sucheTreiber(b, liste, Suchziel.tief, const Vorgaben(), rechne: hier, fortschritt: (x) => anteil = x, abbruch: () => anteil > 0), isNull);
    });

    test('Befehl treiber_finden', () async {
      await expectLater(ausfuehren('treiber_finden', {}), fehler('typ oder entwurf'));
      await expectLater(ausfuehren('treiber_finden', {'typ': 'br', 'zoll': 77}), fehler('Kein rechenbarer Treiber'));
      await expectLater(ausfuehren('treiber_finden', {'typ': 'br', 'volumen_max': 0}), fehler('volumen_max'));
      final r = await ausfuehren('treiber_finden', {'entwurf': neu('x', 'br', drv), 'typ': 'closed', 'treiber': ['Beyma 15LEX1600ND'], 'volumen_max': 100, 'treiber_je_box': 2});
      expect(r['bester_entwurf'], allOf(containsPair('type', 'closed'), containsPair('name', 'Beyma 15LEX1600ND closed')));
      expect(r['bester_entwurf']['drv']['n'], 2);
      final e = await ausfuehren('rechnen', {'entwurf': r['bester_entwurf'], 'speichern': false});
      for (final k in ['f3_hz', 'max_spl_db', 'luftvolumen_l']) expect(e['kennzahlen'][k], r['beste'][0]['kennzahlen'][k], reason: k);
    });
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('Zufallsplan: in jedem Fach genau ein Wert', () {
    final p = zufallsplan({'br.vb': [0, 100], 'br.np': [1, 4]}, 50, 3);
    expect({for (final x in p['br.vb']!) (x as num) ~/ 2}, hasLength(50));
    expect(p['br.np']!.every((x) => x is int && x >= 1 && x <= 4), isTrue);
    expect(zufallsplan({'br.vb': [0, 100]}, 50, 3)['br.vb'], p['br.vb']);
  });

  test('Eingaben werden streng geprueft', () async {
    final d = neu('x', 'br', drv);
    await expectLater(ausfuehren('gibtsnicht', {}), fehler('gibt es nicht'));
    await expectLater(ausfuehren('simulate', {}), fehler('design fehlt'));
    await expectLater(ausfuehren('simulate', {'design': d, 'qautsch': 1}), fehler('unbekannte'));
    await expectLater(ausfuehren('simulate', {'design': d, 'points': 2.5}), fehler('points'));
    await expectLater(ausfuehren('simulate', {'design': d, 'from': double.nan}), fehler('from'));
    await expectLater(ausfuehren('import_hornresp', {'file': '\x00'}), fehler('nicht lesbar'));
  });

  test('varianten: eine Million geht, eine mehr nicht', () async {
    // wenige Frequenzen, damit der Test kurz bleibt
    Future viele(int n) => ausfuehren('variants', {'design': neu('x', 'closed', drv), 'grid': {'closed.vb': [20, 200]}, 'random': n, 'points': 10, 'save': false});
    expect((await viele(1000000))['calculated'], 1000000);
    await expectLater(viele(1000001), fehler('höchstens 1000000'));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('Kommandozeile', () async {
    final o = StringBuffer(), e = StringBuffer(), d = jsonEncode(neu('x', 'br', drv));
    expect(await kommandozeile(['simulate', d, '--at', '40', '100', '--no-save', '--json'], aus: o, err: e), 0);
    expect((jsonDecode('$o')['table'] as List).map((x) => x['f_hz']), [40, 100]);
    expect(await kommandozeile(['simulate', d, '--points', 'x', '--json'], aus: o, err: e), 2);
    expect(jsonDecode('$e')['error'], contains('is not a whole number'));
  });

  test('Sprache: Englisch als Standard, Deutsch mit --lang, Namen immer gleich', () async {
    Future<(int, String, String)> ohd(List<String> a) async {
      final o = StringBuffer(), e = StringBuffer();
      return (await kommandozeile(a, aus: o, err: e), '$o', '$e');
    }

    final en = await ohd(['simulate', '--help', '--lang', 'en']), de = await ohd(['simulate', '--help', '--lang=de']);
    expect(en.$2, allOf(startsWith('Usage: ohd simulate DESIGN'), contains('Lower frequency in Hz')));
    expect(de.$2, allOf(startsWith('Aufruf: ohd simulate DESIGN'), contains('Untere Frequenz in Hz')));
    final namen = RegExp(r'--[a-z][a-z-]*');
    expect([for (final x in namen.allMatches(en.$2)) x[0]], [for (final x in namen.allMatches(de.$2)) x[0]]);
    expect((await ohd(['--lang', 'xx', 'types'])).$3, contains('Language "xx" does not exist'));
    expect((await ohd(['simulate', 'x', '--lang'])).$1, 2);
    expect(nimmSprache(['types'], umgebung: {'OHD_LANG': 'de'}), ['types']);
    expect(ausgabesprache, 'de');
    nimmSprache(['--lang', 'en', 'types'], umgebung: {'OHD_LANG': 'de'});
    expect(ausgabesprache, 'en');
  });

  test('Ausgabe ist ganz englisch, auch aus mehreren Kernen', () async {
    setzeAusgabesprache('en');
    final d = neu('v', 'br', drv), umlaut = RegExp('[äöüÄÖÜß]');
    final r = await ausfuehren('variants', {'design': d, 'grid': {'br.vb': [for (var i = 1; i <= 150; i++) i], 'br.fb': [30, 90]}, 'save': false});
    expect(r['not_buildable_example'], contains('outside'));
    for (final t in typen.keys) expect(jsonEncode(await ausfuehren('types', {'type': t})), isNot(contains(umlaut)), reason: t);
    for (final b in ['commands', 'design_format']) expect(jsonEncode(await ausfuehren(b, {})), isNot(contains(umlaut)), reason: b);
  });

  test('Projektdatei behaelt ihre Feldnamen', () async {
    final o = Directory.systemTemp.createTempSync('ohd_'), p = File('${o.path}/x.projekt.json')
      ..writeAsStringSync(jsonEncode({'projekt': 'x', 'format': 1, 'treiber': {'tt': {'db': 'B&C 12NDL88', 'anzahl': 1}}}));
    setzeAusgabesprache('en');
    final a = {'project': p.path, 'design': neu('x', 'br', drv)};
    final v = await ausfuehren('save_to_project', a);
    expect(v['written'], isFalse);
    expect(v['metrics'], contains('air_volume_l'));
    await ausfuehren('save_to_project', {...a, 'write': true});
    final e = jsonDecode(p.readAsStringSync())['ergebnisse']['x'] as Map;
    expect(e['kennzahlen'], allOf(contains('luftvolumen_l'), contains('bezugspegel_db'), isNot(contains('air_volume_l'))));
    expect(File('${o.path}/${e['datei']}').readAsLinesSync().first, startsWith('Frequenz_Hz,Pegel_dB_1m'));
    expect((await ausfuehren('load_project', {'project': p.path, 'save': false}))['design']['type'], 'br');
    o.deleteSync(recursive: true);
  });

  test('Sprachtexte sind aktuell und vollstaendig', () {
    final soll = sprachen.erzeuge(), ist = File(sprachen.ziel).readAsStringSync().replaceAll('\r\n', '\n');
    expect(ist == soll, isTrue, reason: 'In core ausfuehren: dart run werkzeug/sprachen_erzeugen.dart');
    expect([for (final t in sprachen.kerntexte()) if (!sprachtexte['en']!.containsKey(t)) t], isEmpty, reason: 'Fehlt in app/assets/sprachen/en.json');
  });

  test('Meldungen mit Umlauten, Namen bleiben', () {
    expect(deutscheMeldung('Groesse nach aussen zuerst, aes_w und kasten.aussen_mm pruefen'), 'Größe nach außen zuerst, aes_w und kasten.aussen_mm prüfen');
  });

  test('MCP: Anmelden, Liste, Aufruf, Fehler', () async {
    final ein = StreamController<List<int>>(), datei = File('${Directory.systemTemp.createTempSync('ohd_').path}/aus.txt'), aus = datei.openWrite();
    final fertig = mcpServer(ein.stream, aus);
    for (final (i, (n, p)) in [('initialize', {'protocolVersion': '2025-06-18'}), ('tools/list', {}), ('tools/call', {'name': 'simulate', 'arguments': {}}), ('nix', {})].indexed) {
      ein.add(utf8.encode('${jsonEncode({'jsonrpc': '2.0', 'id': i, 'method': n, 'params': p})}\n'));
    }
    ein.add(utf8.encode('{"jsonrpc":"2.0","method":"notifications/initialized"}\nkaputt\n'));
    await ein.close();
    await fertig;
    await aus.close();
    final a = {for (final z in datei.readAsLinesSync()) jsonDecode(z)['id']: jsonDecode(z)};
    expect(a[0]['result']['protocolVersion'], '2025-06-18');
    expect(a[1]['result']['tools'], hasLength(23));
    expect(a[2]['result']['isError'], isTrue);
    expect(a[3]['error']['code'], -32601);
    expect(a[null]['error']['code'], -32700);
    datei.parent.deleteSync(recursive: true);
  });

  test('Bild ist ein vollstaendiges PNG', () {
    final d = neu('Ä', 'br', drv), b = zeichne([('Ä', kurven(d, logRaster(15, 400, 100)))]);
    expect(b.sublist(1, 4), ascii.encode('PNG'));
    expect(b.sublist(b.length - 8, b.length - 4), ascii.encode('IEND'));
  });
}
