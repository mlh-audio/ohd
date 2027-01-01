import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_horn_designer/main.dart';
import 'package:open_horn_designer/src/bausteine.dart';
import 'package:open_horn_designer/src/feedback.dart';
import 'package:open_horn_designer/src/modell.dart';
import 'package:open_horn_designer/src/zustand.dart';

final db = ausDatenbank(Treiberdb(jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())));

void main() {
  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final s in ['Regular', 'Medium', 'SemiBold']) l.addFont(File('assets/schrift/Inter-$s.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    await l.load();
  });

  test('Angezeigte Version passt zum Paket', () {
    expect(RegExp(r'^version: ([\d.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())![1], version);
  });

  test('GitHub-Formular ist ausgefüllt, und die Felder gibt es dort', () {
    const text = 'Größe & Pegel + 3 dB?\nzweite Zeile #1';
    for (final was in Anliegen.values) {
      final q = githubAdresse(was, text, 'Windows 11').queryParameters;
      final vorlage = File('../.github/ISSUE_TEMPLATE/${q['template']}').readAsStringSync();
      for (final k in q.keys) if (k != 'template' && k != 'title') expect(vorlage, contains('id: $k\n'));
      expect(q[was == Anliegen.fehler ? 'what' : 'idea'], text);
      expect(q['title'], 'Größe & Pegel + 3 dB?');
      expect(q['system'], 'Open Horn Designer $version, Windows 11');
    }
    expect(githubAdresse(Anliegen.fehler, ' ', 'x').queryParameters.keys, ['template', 'system']);
  });

  test('E-Mail trägt Text, Version und System, Leerzeichen sind kein Plus', () {
    final u = mailAdresse('a@b.c', Anliegen.idee, 'eins zwei\ndrei', 'macOS 15');
    expect('$u', startsWith('mailto:a@b.c?subject=Open%20Horn%20Designer'));
    expect('$u', isNot(contains('+')));
    expect('$u', contains('body=eins%20zwei%0D%0Adrei%0D%0A%0D%0AOpen%20Horn%20Designer%20$version%2C%20macOS%2015'));
  });

  Future<List<Uri>> starte(WidgetTester t, {bool geht = true}) async {
    t.view.physicalSize = const Size(840, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = App(db), offen = <Uri>[];
    addTearDown(() async => a.dispose());
    await t.pumpWidget(OpenHornDesigner(a));
    await t.pump();
    zeigeDialog(t.element(find.text('Open Horn Designer')), FeedbackDialog(oeffne: (u) async {
      offen.add(u);
      return geht;
    }));
    await t.pumpAndSettle();
    return offen;
  }

  testWidgets('Knopf in der Seitenleiste öffnet den Dialog', (t) async {
    final a = App(db);
    addTearDown(() async => a.dispose());
    await t.pumpWidget(OpenHornDesigner(a));
    await t.pump();
    await t.tap(find.text('Feedback'));
    await t.pumpAndSettle();
    expect(find.text('Feedback senden'), findsOneWidget);
    expect(find.text('Per E-Mail'), findsOneWidget);
  });

  testWidgets('Idee geht an das Formular für Ideen, danach schließt der Dialog', (t) async {
    final offen = await starte(t);
    await t.tap(find.text('Idee'));
    await t.enterText(find.descendant(of: find.byType(FeedbackDialog), matching: find.byType(TextField)), 'Mehr Hörner');
    await t.tap(find.text('Auf GitHub'));
    await t.pumpAndSettle();
    expect(offen.single.queryParameters, containsPair('idea', 'Mehr Hörner'));
    expect(find.byType(FeedbackDialog), findsNothing);
  });

  testWidgets('Ohne Mailprogramm bleibt der Text stehen', (t) async {
    final offen = await starte(t, geht: false);
    await t.enterText(find.descendant(of: find.byType(FeedbackDialog), matching: find.byType(TextField)), 'Hallo');
    await t.tap(find.text('Per E-Mail'));
    await t.pumpAndSettle();
    expect('${offen.single}', startsWith('mailto:$feedbackMail?'));
    expect(find.textContaining('kein Mailprogramm'), findsOneWidget);
    expect(find.text('Hallo'), findsOneWidget);
  });

  testWidgets('Langer Text geht über die Zwischenablage', (t) async {
    String? ablage;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') ablage = (c.arguments as Map)['text'];
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final offen = await starte(t), text = 'ü' * 1000;
    await t.enterText(find.descendant(of: find.byType(FeedbackDialog), matching: find.byType(TextField)), text);
    await t.tap(find.text('Auf GitHub'));
    await t.pumpAndSettle();
    expect(ablage, text);
    expect('${offen.single}'.length, lessThan(laengsteAdresse));
    expect(offen.single.queryParameters['what'], contains('Zwischenablage'));
    await t.pump(const Duration(seconds: 10));
  });
}
