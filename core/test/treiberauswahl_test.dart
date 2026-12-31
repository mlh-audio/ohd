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

    Map<String, String> umgebung() => {'OHD_DATEN': o.path, 'OHD_TREIBER': o.path};
    Future<Map> ohd(List<String> a, [int code = 0]) async {
      final p = await Process.run(Platform.resolvedExecutable, ['bin/ohd.dart', ...a, '--json'], environment: umgebung(), stdoutEncoding: utf8, stderrEncoding: utf8);
      expect(p.exitCode, code, reason: '${p.stdout}${p.stderr}');
      return jsonDecode(code == 0 ? p.stdout : p.stderr) as Map;
    }

    List<String> namen(Map r, [String k = 'treiber']) => [for (final t in r[k] as List) t['treiber'] as String]..sort();

    test('Kommandozeile: dauerhaft abschalten, einmal anders suchen', () async {
      final d = jsonEncode(neu('x', 'closed', drv));
      expect(await ohd(['treiberauswahl']), allOf(containsPair('in_der_suche', 4), containsPair('davon_pa', 3), isNot(contains('datei'))));
      expect(File('${o.path}/treiberauswahl.json').existsSync(), isFalse, reason: 'nur zeigen schreibt nichts');

      expect((await ohd(['treiberauswahl', '--bereich', 'hifi']))['in_der_suche'], 1);
      final s = await ohd(['treiber-suchen']);
      expect(namen(s), ['Heim D12']);
      expect(s['hinweis'], contains('3 passende Treiber sind abgeschaltet'));
      final v = await ohd(['varianten', d, '--zoll', '12', '--no-speichern']);
      expect(namen(v, 'beste'), ['Heim D12']);
      expect(v['treiber_abgeschaltet'], 3);
      expect(namen(await ohd(['varianten', d, '--bereich', 'pa', '--no-speichern']), 'beste'), ['Bühne C12', 'Laut A12', 'Laut B12']);
      expect(namen(await ohd(['treiber-suchen', '--bereich', 'instrumente'])), ['Laut B12']);
      expect(namen(await ohd(['treiber-suchen', '--bereich', 'alle'])), hasLength(4));
      expect(namen(await ohd(['varianten', d, '--treiber', 'Laut A12', '--no-speichern']), 'beste'), ['Laut A12'], reason: 'mit Namen genannt gilt immer');
      expect((await ohd(['varianten', d, '--hersteller', 'Laut', '--no-speichern'], 2))['fehler'], contains('abgeschaltet'));

      expect(await ohd(['treiberauswahl', '--an', 'laut a12', '--aus', 'heim']), allOf(containsPair('treiber_an', ['Laut A12']), containsPair('hersteller_aus', ['Heim']), containsPair('in_der_suche', 1)));
      expect((await ohd(['treiber-zeigen', 'Laut A12']))['in_der_suche'], isTrue);
      await ohd(['treiberauswahl', '--aus', 'gibtsnicht'], 2);
      expect((await ohd(['treiberauswahl', '--zuruecksetzen', '--aus', 'Laut B12']))['in_der_suche'], 3);
      expect(await ohd(['treiberauswahl', '--zuruecksetzen', '--aus', 'pa', 'car']), allOf(containsPair('in_der_suche', 2), containsPair('car', 'aus'), containsPair('davon_instrumente', 1)));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('MCP: gleiche Schalter', () async {
      final p = await Process.start(Platform.resolvedExecutable, ['bin/ohd.dart', 'mcp'], environment: umgebung());
      final zeilen = p.stdout.transform(utf8.decoder).transform(const LineSplitter()).asBroadcastStream();
      Future<Map> ruf(String n, Map a) async {
        final z = zeilen.first;
        p.stdin.writeln(jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'tools/call', 'params': {'name': n, 'arguments': a}}));
        return jsonDecode(jsonDecode(await z)['result']['content'][0]['text']) as Map;
      }

      expect((await ruf('treiberauswahl', {'bereich': 'pa', 'aus': ['Laut B12']}))['in_der_suche'], 2);
      expect(namen(await ruf('treiber_suchen', {})), ['Bühne C12', 'Laut A12']);
      expect(namen(await ruf('treiber_suchen', {'bereich': 'hifi'})), ['Heim D12']);
      await p.stdin.close();
      expect(await p.exitCode, 0);
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
