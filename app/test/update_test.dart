import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:open_horn_designer/main.dart';
import 'package:open_horn_designer/src/bausteine.dart';
import 'package:open_horn_designer/src/modell.dart';
import 'package:open_horn_designer/src/update.dart';
import 'package:open_horn_designer/src/updatedialog.dart';
import 'package:open_horn_designer/src/update_netz.dart';
import 'package:open_horn_designer/src/zustand.dart';

final db = ausDatenbank(Treiberdb(jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())));

const _projekt = 'https://github.com/$projektort';

/// Antwort von GitHub, soweit die App sie braucht.
String antwort(String marke, {String text = '**Search**\n\n- Faster `ohd`, see [manual](https://example.org)\n\n---\n\nPreview. Installing', String projekt = _projekt}) => jsonEncode({
      'tag_name': marke,
      'html_url': '$projekt/releases/tag/$marke',
      'body': text.replaceAll('\n', '\r\n'),
      'assets': [for (final n in ['SHA256SUMS.txt', 'open-horn-designer-setup.exe', 'open-horn-designer.dmg', 'open-horn-designer-x86_64.AppImage', 'ohd-mac.zip']) {'name': n, 'browser_download_url': '$projekt/releases/download/$marke/$n'}],
    });

void main() {
  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final s in ['Regular', 'Medium', 'SemiBold']) l.addFont(File('assets/schrift/Inter-$s.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    await l.load();
  });

  test('Neuer ist nur eine höhere Nummer, auch zweistellig', () {
    for (final (m, neu) in [('v0.2.0', true), ('0.1.1', true), ('v0.10.0', true), ('v1.0', true), ('v0.1.0', false), ('v0.1', false), ('v0.0.9', false), ('v0.2.0-beta', false), ('irgendwas', false)]) {
      expect(neueresRelease(antwort(m), '0.1.0') != null, neu, reason: m);
    }
    expect(neueresRelease(antwort('v0.10.0'), '0.9.0')!.version, '0.10.0');
  });

  test('Unbrauchbare Antworten ergeben keinen Hinweis', () {
    for (final s in [null, '', 'kein JSON', '[]', '{}', '{"message":"Not Found"}', '{"tag_name":7}', '{"tag_name":"v9.0.0"}', antwort('v9.0.0', projekt: 'https://example.org/mlh-audio/open-horn-designer'), antwort('v9.0.0', projekt: 'https://github.com/fremd/anderes')]) {
      expect(neueresRelease(s, '0.1.0'), isNull, reason: s);
    }
  });

  test('Zieht das Projekt auf GitHub um, kommt der Hinweis weiter an', () {
    final r = neueresRelease(antwort('v0.2.0', projekt: 'https://github.com/neues-konto/open-horn-designer'), '0.1.0')!;
    expect('${r.download(TargetPlatform.macOS)}', 'https://github.com/neues-konto/open-horn-designer/releases/download/v0.2.0/open-horn-designer.dmg');
  });

  test('Neuerungen ohne Auszeichnung und ohne den Teil zur Installation', () {
    expect(neueresRelease(antwort('v0.2.0'), '0.1.0')!.neuerungen, [(Zeilenart.titel, 'Search'), (Zeilenart.punkt, 'Faster ohd, see manual')]);
    expect(neueresRelease(antwort('v0.2.0', text: ''), '0.1.0')!.neuerungen, isEmpty);
  });

  test('Download passt zum System, sonst die Seite der Version', () {
    final r = neueresRelease(antwort('v0.2.0'), '0.1.0')!;
    expect('${r.download(TargetPlatform.windows)}', '$_projekt/releases/download/v0.2.0/open-horn-designer-setup.exe');
    expect('${r.download(TargetPlatform.macOS)}', '$_projekt/releases/download/v0.2.0/open-horn-designer.dmg');
    expect('${r.download(TargetPlatform.linux)}', '$_projekt/releases/download/v0.2.0/open-horn-designer-x86_64.AppImage');
    expect('${r.download(TargetPlatform.android)}', '$_projekt/releases/tag/v0.2.0');
  });

  test('Dateinamen für den Download entstehen so auch beim Bauen', () {
    final bau = File('../.github/workflows/bauen.yml').readAsStringSync();
    for (final n in paketnamen.values) expect(bau, contains('pakete/$n'));
  });

  test('Mac-App darf ins Internet', () {
    for (final f in ['DebugProfile', 'Release']) expect(File('macos/Runner/$f.entitlements').readAsStringSync(), contains('com.apple.security.network.client'), reason: f);
  });

  group('Abruf', () {
    Future<Uri> server(void Function(HttpRequest) tun) async {
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => s.close(force: true));
      s.listen(tun);
      return Uri.parse('http://127.0.0.1:${s.port}/latest');
    }

    // Die Testumgebung von Flutter ersetzt HttpClient, hier soll der echte laufen
    Future<String?> hole(Uri u, {Duration frist = const Duration(seconds: 5)}) => HttpOverrides.runWithHttpOverrides(() => holeText(u, frist: frist), _Echt());

    test('liefert den Text und schickt nichts über den Nutzer mit', () async {
      late HttpHeaders kopf;
      final u = await server((r) {
        kopf = r.headers;
        r.response
          ..add(utf8.encode('größer'))
          ..close();
      });
      expect(await hole(u), 'größer');
      expect(kopf.value('user-agent'), 'open-horn-designer');
      expect(kopf.value('cookie'), isNull);
    });
    test('404 ohne veröffentlichtes Release ist kein Fehler', () async {
      expect(await hole(await server((r) => r.response
        ..statusCode = 404
        ..write('{"message":"Not Found"}')
        ..close())), isNull);
    });
    test('kein Internet ist kein Fehler', () async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port = s.port;
      await s.close();
      expect(await hole(Uri.parse('http://127.0.0.1:$port/')), isNull);
    });
    test('eine hängende Verbindung endet nach der Frist', () async {
      expect(await hole(await server((_) {}), frist: const Duration(milliseconds: 200)), isNull);
    });
  });

  test('Abgeschaltet fragt die App nicht, und das bleibt gespeichert', () async {
    var n = 0;
    Future<String?> hole() async {
      n++;
      return antwort('v9.0.0');
    }

    final a = App(db, holeRelease: hole);
    await a.sucheUpdate();
    expect((n, a.update?.version), (1, '9.0.0'));
    a.stelleUpdateHinweis(false);
    expect(a.update, isNull);
    await a.sucheUpdate();
    expect(n, 1);
    final b = App(db, holeRelease: hole);
    expect(b.lade(a.alsText()), isTrue);
    expect(b.updateHinweis, isFalse);
    // Aeltere Staende kennen die Einstellung nicht
    expect(b.lade(jsonEncode((jsonDecode(a.alsText()) as Map)..remove('updateHinweis'))), isTrue);
    expect(b.updateHinweis, isTrue);
    a.dispose();
    b.dispose();
  });

  test('Abschalten während der Abfrage gilt sofort', () async {
    final c = Completer<String?>(), a = App(db, holeRelease: () => c.future), f = a.sucheUpdate();
    a.stelleUpdateHinweis(false);
    c.complete(antwort('v9.0.0'));
    await f;
    expect(a.update, isNull);
    a.dispose();
  });

  Future<App> starte(WidgetTester t, String? text, [Size g = const Size(840, 600)]) async {
    t.view.physicalSize = g;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = App(db, holeRelease: () async => text);
    addTearDown(() async => a.dispose());
    await t.pumpWidget(OpenHornDesigner(a));
    await a.sucheUpdate();
    await t.pump();
    return a;
  }

  testWidgets('Ohne neue Version erscheint nichts', (t) async {
    await starte(t, null);
    expect(find.textContaining('ist da'), findsNothing);
  });

  testWidgets('Hinweis in der Kopfleiste öffnet die Neuerungen', (t) async {
    await starte(t, antwort('v9.0.0'));
    expect(find.byType(UpdateDialog), findsNothing);
    await t.tap(find.text('Version 9.0.0 ist da'));
    await t.pumpAndSettle();
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Faster ohd, see manual'), findsOneWidget);
    expect(find.text('Herunterladen'), findsOneWidget);
  });

  testWidgets('Herunterladen öffnet den Browser, sonst bleibt der Dialog mit Grund', (t) async {
    final a = await starte(t, antwort('v9.0.0')), offen = <Uri>[];
    var geht = false;
    zeigeDialog(t.element(find.text('Open Horn Designer')), UpdateDialog(a.update!, oeffne: (u) async {
      offen.add(u);
      return geht;
    }));
    await t.pumpAndSettle();
    await t.tap(find.text('Herunterladen'));
    await t.pumpAndSettle();
    expect(find.textContaining('Browser ließ sich nicht öffnen'), findsOneWidget);
    geht = true;
    await t.tap(find.text('Herunterladen'));
    await t.pumpAndSettle();
    expect(find.byType(UpdateDialog), findsNothing);
    expect(offen.last, a.update!.download(defaultTargetPlatform));
  });

  testWidgets('In den Einstellungen abschaltbar', (t) async {
    final a = await starte(t, antwort('v9.0.0'));
    a.stelle(() => a.seite = 'set');
    await t.pump();
    await t.tap(find.text('Beim Start nach einer neuen Version sehen'));
    await t.pump();
    expect(a.updateHinweis, isFalse);
    expect(find.text('Version 9.0.0 ist da'), findsNothing);
    await t.tap(find.text('Beim Start nach einer neuen Version sehen'));
    await t.pump();
    await t.pump();
    expect(find.text('Version 9.0.0 ist da'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });
}

final class _Echt extends HttpOverrides {}
