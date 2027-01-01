import 'dart:convert';
import 'dart:io';

import 'package:horn_kern/horn_kern.dart';
import 'package:test/test.dart';

const drv = <String, dynamic>{'re': 5.5, 'le': 1.6, 'bl': 25.7, 'mmd': 159.9, 'cms': .08611, 'rms': 6.83, 'sd': 880, 'xmax': 14.5, 'pe': 1600};

void main() {
  test('Regeln: einzelner Treiber vor Hersteller und Bereich', () {
    var a = const Treiberauswahl().mitBereich('PA', false);
    expect(a.nimmt('X 1', 'X', ['PA']), isFalse);
    expect(a.nimmt('X 2', 'X', ['HiFi']), isTrue);
    expect(a.nimmt('Y 1', 'Y', []), isTrue);
    a = a.mitTreiber('X 1', 'X', ['PA'], true);
    expect(a.nimmt('X 1', 'X', ['PA']), isTrue);
    expect(a.mitTreiber('X 1', 'X', ['PA'], false).einzeln, isEmpty, reason: 'gleich der Regel, braucht keinen Eintrag');
    a = a.mitHersteller('X', false);
    expect(a.nimmt('X 1', 'X', ['PA']), isFalse, reason: 'der ganze Hersteller ist aus');
    expect(a.nimmt('X 2', 'X', ['HiFi']), isFalse);
    expect(jsonEncode(Treiberauswahl.ausJson(jsonDecode(jsonEncode(a.toJson()))).toJson()), jsonEncode(a.toJson()));
    expect(() => Treiberauswahl.ausJson({'format': 'x'}), throwsA(isA<Fehler>()));
  });

  test('Mehrere Bereiche: dabei, solange einer an ist', () {
    const b = ['PA', 'Instrumente'];
    final a = const Treiberauswahl().mitBereich('PA', false);
    expect(a.nimmt('X 1', 'X', b), isTrue);
    expect(a.mitBereich('Instrumente', false).nimmt('X 1', 'X', b), isFalse);
    expect(a.nurBereich('HiFi').nimmt('X 1', 'X', b), isFalse);
    expect(a.nurBereich('PA').nimmt('X 1', 'X', b), isTrue);
    expect(a.nurBereich(null).allesAn, isTrue);
    expect(Datenblatt('Konus', {'Hersteller': 'X', 'Modell': '1', 'Bereich': 'PA, Instrumente'}).bereiche, b);
    expect(Datenblatt('Konus', {'Hersteller': 'X', 'Modell': '1'}).bereiche, isEmpty);
  });

  test('Favoriten behalten Reihenfolge und Werte', () {
    const e = <String, dynamic>{'name': 'A', 'zoll': 12, 're': 5.5, 'le': 1, 'bl': 18, 'mmd': 70, 'cms': .15, 'rms': 4, 'sd': 530, 'xmax': 8, 'pe': 400};
    var f = const Favoriten().mit('X 1').mit('eigen:A', e).mit('Y 2');
    f = f.ersetzt('eigen:A', 'eigen:B', {...e, 'name': 'B', 'bl': 20}).ersetzt('eigen:Z', 'eigen:Q', e);
    expect(f.liste.keys, ['X 1', 'eigen:B', 'Y 2']);
    expect(jsonEncode(Favoriten.ausJson(jsonDecode(jsonEncode(f.toJson()))).toJson()), jsonEncode(f.toJson()));
    expect(f.eigene.single.drv()['bl'], 20);
    expect(f.ohne('X 1').hat('X 1'), isFalse);
    expect(() => Favoriten.ausJson({'format': Favoriten.format, 'treiber': [{'name': 'ohne Werte'}]}), throwsA(isA<Fehler>()));
  });

  group('Befehle', () {
    late Directory o;
    // Eigener Datenordner und kleine Datenbank: 3 PA von zwei Marken (einer auch fuer Instrumente), 1 HiFi
    setUp(() {
      o = Directory.systemTemp.createTempSync('ohd_');
      Map t(String h, String m, String? b, num fs) => {
            'Hersteller': h, 'Modell': m, 'Bereich': ?b, 'Größe (Zoll)': 12, 'AES-Leistung (W)': 400, 'Re (Ohm)': 5.5, 'Bl (Tm)': 18, 'Sd (cm²)': 530, 'Mms (g)': 80, 'Cms (mm/N)': 4e6 / (39.48 * fs * fs * 80) / 4, //
            'Rms (kg/s)': 4, 'fs (Hz)': fs, 'Xmax (mm)': 7, 'Quelle': 'Test',
          };
      File('${o.path}/treiberdatenbank.json').writeAsStringSync(jsonEncode({'daten': {'Konus': [t('Laut', 'A12', 'PA', 45), t('Laut', 'B12', 'PA, Instrumente', 50), t('Bühne', 'C12', 'PA', 48), t('Heim', 'D12', 'HiFi', 25)]}}));
    });
    tearDown(() => o.deleteSync(recursive: true));

    Map<String, String> umgebung() => {'OHD_DATA': o.path, 'OHD_DRIVERS': o.path};
    Future<Map> ohd(List<String> a, [int code = 0]) async {
      final p = await Process.run(Platform.resolvedExecutable, ['bin/ohd.dart', ...a, '--json'], environment: umgebung(), stdoutEncoding: utf8, stderrEncoding: utf8);
      expect(p.exitCode, code, reason: '${p.stdout}${p.stderr}');
      return jsonDecode(code == 0 ? p.stdout : p.stderr) as Map;
    }

    List<String> namen(Map r, [String k = 'drivers']) => [for (final t in r[k] as List) t['driver'] as String]..sort();

    test('Kommandozeile: dauerhaft abschalten, einmal anders suchen', () async {
      final d = jsonEncode(neu('x', 'closed', drv));
      expect(await ohd(['driver-selection']), allOf(containsPair('in_search', 4), containsPair('in_search_pa', 3), isNot(contains('file'))));
      expect(File('${o.path}/treiberauswahl.json').existsSync(), isFalse, reason: 'nur zeigen schreibt nichts');

      expect((await ohd(['driver-selection', '--use', 'hifi']))['in_search'], 1);
      final s = await ohd(['search-drivers']);
      expect(namen(s), ['Heim D12']);
      expect(s['note'], contains('3 matching drivers are turned off'));
      final v = await ohd(['variants', d, '--inch', '12', '--no-save']);
      expect(namen(v, 'best'), ['Heim D12']);
      expect(v['drivers_turned_off'], 3);
      expect(namen(await ohd(['variants', d, '--use', 'pa', '--no-save']), 'best'), ['Bühne C12', 'Laut A12', 'Laut B12']);
      expect(namen(await ohd(['search-drivers', '--use', 'instruments'])), ['Laut B12']);
      expect(namen(await ohd(['search-drivers', '--use', 'all'])), hasLength(4));
      expect(namen(await ohd(['variants', d, '--drivers', 'Laut A12', '--no-save']), 'best'), ['Laut A12'], reason: 'mit Namen genannt gilt immer');
      expect((await ohd(['variants', d, '--manufacturer', 'Laut', '--no-save'], 2))['error'], contains('turned off'));

      expect(await ohd(['driver-selection', '--on', 'laut a12', '--off', 'heim']), allOf(containsPair('drivers_on', ['Laut A12']), containsPair('manufacturers_off', ['Heim']), containsPair('in_search', 1)));
      expect((await ohd(['show-driver', 'Laut A12']))['in_search'], isTrue);
      await ohd(['driver-selection', '--off', 'gibtsnicht'], 2);
      expect((await ohd(['driver-selection', '--reset', '--off', 'Laut B12']))['in_search'], 3);
      expect(await ohd(['driver-selection', '--reset', '--off', 'pa', 'car']), allOf(containsPair('in_search', 2), containsPair('car', 'off'), containsPair('in_search_instruments', 1)));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('Favoriten: merken, nur darin suchen, eigene Treiber der App', () async {
      final d = jsonEncode(neu('x', 'closed', drv)), datei = File('${o.path}/favoriten.json');
      expect((await ohd(['favorite-drivers']))['count'], 0);
      expect(datei.existsSync(), isFalse, reason: 'nur zeigen schreibt nichts');
      expect((await ohd(['find-drivers', '--type', 'closed', '--favorites'], 2))['error'], contains('no favorites yet'));
      expect(namen(await ohd(['favorite-drivers', '--add', 'heim', 'laut a12']), 'favorites'), ['Heim D12', 'Laut A12']);
      await ohd(['favorite-drivers', '--add', 'laut b12', 'gibtsnicht'], 2);
      expect((await ohd(['favorite-drivers']))['count'], 2, reason: 'ganz oder gar nicht');

      // Die App legt eigene Treiber mit ihren Werten dazu
      final f = Favoriten.ausJson(jsonDecode(datei.readAsStringSync()));
      datei.writeAsStringSync(jsonEncode(f.mit('eigen:Regal', {'name': 'Regal', 'zoll': 12, 're': 5.5, 'le': 1, 'bl': 18, 'mmd': 70, 'cms': .15, 'rms': 4, 'sd': 530, 'xmax': 8, 'pe': 400}).toJson()));
      await ohd(['driver-selection', '--use', 'hifi']);
      expect(namen(await ohd(['search-drivers', '--favorites'])), ['Heim D12', 'Laut A12', 'Regal'], reason: 'auch abgeschaltete');
      expect(namen(await ohd(['search-drivers', '--favorites', '--use', 'pa'])), ['Laut A12']);
      expect(namen(await ohd(['variants', d, '--favorites', '--no-save']), 'best'), ['Heim D12', 'Laut A12', 'Regal']);
      final t = await ohd(['find-drivers', '--type', 'closed', '--favorites', '--volume-max', '80', '--goal', 'low']);
      expect(namen(t, 'best'), ['Heim D12', 'Laut A12', 'Regal']);
      expect(t['drivers_calculated'], 3);
      await ohd(['find-drivers', '--type', 'closed', '--favorites', '--drivers', 'Laut A12'], 2);
      expect(await ohd(['show-driver', 'Regal']), allOf(containsPair('favorite', true), containsPair('own', true), containsPair('source', 'own values')));
      expect((await ohd(['show-driver', 'Laut B12']))['favorite'], isFalse);
      expect((await ohd(['new-design', 'closed', 'Regal', 'r']))['design']['drv']['bl'], 18);
      expect(namen(await ohd(['favorite-drivers', '--add', 'Regal', '--remove', 'heim']), 'favorites'), ['Laut A12', 'Regal']);
      expect(namen(await ohd(['search-drivers', '--favorites'])), ['Laut A12', 'Regal'], reason: 'die Werte des eigenen Treibers bleiben');

      datei.writeAsStringSync('kaputt');
      await ohd(['favorite-drivers', '--add', 'heim'], 2);
      expect(datei.readAsStringSync(), 'kaputt', reason: 'eine unlesbare Liste wird nicht überschrieben');
      expect((await ohd(['variants', d, '--drivers', 'Laut A12', '--no-save']))['calculated'], 1);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('MCP: gleiche Schalter', () async {
      final p = await Process.start(Platform.resolvedExecutable, ['bin/ohd.dart', 'mcp'], environment: umgebung());
      final zeilen = p.stdout.transform(utf8.decoder).transform(const LineSplitter()).asBroadcastStream();
      Future<Map> ruf(String n, Map a) async {
        final z = zeilen.first;
        p.stdin.writeln(jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'tools/call', 'params': {'name': n, 'arguments': a}}));
        return jsonDecode(jsonDecode(await z)['result']['content'][0]['text']) as Map;
      }

      expect((await ruf('driver_selection', {'use': 'pa', 'off': ['Laut B12']}))['in_search'], 2);
      expect(namen(await ruf('search_drivers', {})), ['Bühne C12', 'Laut A12']);
      expect(namen(await ruf('search_drivers', {'use': 'hifi'})), ['Heim D12']);
      expect((await ruf('favorite_drivers', {'add': ['Laut B12']}))['count'], 1);
      expect(namen(await ruf('search_drivers', {'favorites': true})), ['Laut B12']);
      await p.stdin.close();
      expect(await p.exitCode, 0);
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
