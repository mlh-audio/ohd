import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:horn_kern/src/io/tabellentexte.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_horn_designer/main.dart';
import 'package:open_horn_designer/src/ansichten.dart';
import 'package:open_horn_designer/src/bausteine.dart';
import 'package:open_horn_designer/src/beschriftung.dart';
import 'package:open_horn_designer/src/dialoge.dart';
import 'package:open_horn_designer/src/eingaben.dart';
import 'package:open_horn_designer/src/feedback.dart';
import 'package:open_horn_designer/src/modell.dart';
import 'package:open_horn_designer/src/optimieren.dart';
import 'package:open_horn_designer/src/treibersuche.dart';
import 'package:open_horn_designer/src/vorgaben.dart';
import 'package:open_horn_designer/src/werkzeuge.dart';
import 'package:open_horn_designer/src/zustand.dart';

final db = ausDatenbank(Treiberdb(jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())));

/// Alle Zeichenketten, die im Quelltext direkt in tr(...), trAlle(...) oder meldung(...) stehen.
Iterable<String> _ausQuelltext(String ordner, String aufruf) sync* {
  final muster = RegExp('\\b(?:$aufruf)\\(\\s*\'((?:[^\'\\\\]|\\\\.)*)\'');
  for (final f in Directory(ordner).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    for (final t in muster.allMatches(f.readAsStringSync())) {
      if (t[1]!.startsWith(r'${')) continue;
      yield t[1]!.replaceAllMapped(RegExp(r'\\(.)'), (x) => switch (x[1]!) { 'n' => '\n', 't' => '\t', final c => c });
    }
  }
}

/// Jeder Text, den die App anzeigen kann.
Set<String> alleTexte() => {
      ..._ausQuelltext('lib', 'tr|trAlle'),
      for (final s in [..._ausQuelltext('../core/lib', 'meldung'), ...tabellentexte()]) deutscheMeldung(s),
      ...bauformen.values, ...erklaerung.values, geplant, ...formNamen.values, ...daemmStufen.values, ...herkunftNamen.values, //
      App.umbenanntVorlage, App.kopieVorlage, 'katalog', 'vergleich',
      for (final (g, _) in gruppen) g,
      'Die wichtigsten', for (final (g, _) in ansichtGruppen) g,
      for (final a in ansichten.values) ...[a.vorlage, a.achsenvorlage],
      for (final l in werte.values) for (final w in l) w.name,
      for (final l in wertekarten.values) for (final (n, _) in l) n,
      for (final l in regler.values) for (final r in l) r.vorlage,
      for (final x in [...vorgabefelder, feldEndstufe, ...einbaufelder]) x.name,
      ...kurzziele.values,
      for (final (n, t) in suchziele.values) ...[n, t],
      for (final (n, _) in filterArten.values) deutscheMeldung(n),
      for (final f in [...drvFelder.values, ...segFelder.values]) if (f.standard == null) deutscheMeldung(f.name),
      for (final t in bauformen.keys) for (final o in netz(rein(neuerEntwurf('x', t, db.first.drv))).teile.whereType<Oeffnung>()) deutscheMeldung(o.name),
      deutscheMeldung('Port der Rueckkammer'),
    };

Future<App> starte(WidgetTester t, [Size g = const Size(1280, 860)]) async {
  t.view.physicalSize = g;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final a = App(db);
  await t.pumpWidget(OpenHornDesigner(a));
  addTearDown(() async => a.dispose());
  await t.pump();
  return a;
}

List<String> _platz(String s) => [for (final t in RegExp(r'\{\d+\}').allMatches(s)) t[0]!]..sort();
String _rand(String s) => '${s.length - s.trimLeft().length}/${s.length - s.trimRight().length}';

void main() {
  final dateien = {for (final f in Directory('assets/sprachen').listSync().whereType<File>()) f.uri.pathSegments.last.replaceFirst('.json', ''): (jsonDecode(f.readAsStringSync()) as Map).cast<String, String>()};
  final texte = alleTexte();

  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final s in ['Regular', 'Medium', 'SemiBold']) l.addFont(File('assets/schrift/Inter-$s.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    await l.load();
  });
  setUp(() => sprachen = {'de': deutscheSprache, for (final e in dateien.entries) e.key: Sprache(e.key, e.value)});
  tearDown(() => aktiveSprache.value = deutscheSprache);

  test('Englisch ist vollständig', () {
    final fehlt = [for (final t in texte) if (!dateien['en']!.containsKey(t)) t];
    expect(fehlt, isEmpty, reason: 'Diese Texte fehlen in assets/sprachen/en.json:\n${const JsonEncoder.withIndent('  ').convert({for (final t in fehlt) t: ''})}');
  });

  test('Passende Sprache finden', () {
    sprachen['pt-BR'] = const Sprache('pt-BR', {'@name': 'Português', '@dezimal': ',', 'Typ': 'Tipo'});
    expect(findeSprache('', ['de-AT', 'en-US']).kennung, 'de');
    expect(findeSprache('', ['fi-FI', 'de-DE']).kennung, 'de');
    expect(findeSprache('', ['fi-FI']).kennung, 'en');
    expect(findeSprache('', ['pt-BR']).kennung, 'pt-BR');
    expect(findeSprache('de', ['en-US']).kennung, 'de');
    expect(findeSprache('weg', ['de-DE']).kennung, 'de');
    aktiveSprache.value = sprachen['pt-BR']!;
    expect(tr('Typ'), 'Tipo');
    expect(tr('Größe auf {0} %', [5]), 'Size to 5 %', reason: 'Fehlendes erscheint englisch');
    expect(tr('Treiber|Unbekannt'), 'Treiber');
  });

  testWidgets('Sprachwahl in den Einstellungen wirkt sofort und bleibt', (t) async {
    final a = await starte(t);
    a.stelle(() => a.seite = 'set');
    await t.pump();
    expect(find.text('Einstellungen'), findsWidgets);
    Future<void> waehle(String von, String nach) async {
      await t.tap(find.text(von));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text(nach).last);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }

    await waehle('Wie das System (English)', 'English');
    expect(a.sprache, 'en');
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Einstellungen'), findsNothing);
    expect(a.entwurf['name'], 'Basshorn 15 Zoll', reason: 'eigene Namen bleiben');
    final b = App(db);
    expect(b.lade(a.alsText()), isTrue);
    expect(b.sprache, 'en');
    b.dispose();
    await waehle('English', 'Deutsch');
    expect(a.sprache, 'de');
    expect(find.text('Einstellungen'), findsWidgets);
  });

  test('Zahlen, Tabellen und Meldungen des Rechenkerns folgen der Sprache', () {
    final a = App(db);
    expect(fmt(1.5, 1), '1,5');
    final de = exportText(a.entwurf, 'csv').text.split('\n');
    aktiveSprache.value = sprachen['en']!;
    expect(fmt(1.5, 1), '1.5');
    expect(lies('1,5'), lies('1.5'));
    final en = exportText(a.entwurf, 'csv').text.split('\n');
    expect(en.length, de.length);
    for (final z in en) expect(z.split(',').length, de.first.split(';').length, reason: z);
    expect(en[1], de[1].replaceAll(',', '.').replaceAll(';', ','));
    expect(() => leseHornresp('unsinn'), throwsA(isA<Fehler>().having((e) => fehlertext(e), 'Text', 'This is not a Hornresp export file.')));
    a.dispose();
  });

  test('Automatischer Name wird in jeder Sprache erkannt', () {
    final a = App(db)..neu('closed');
    aktiveSprache.value = sprachen['en']!;
    a.wechsleTyp('br');
    expect(a.entwurf['name'], 'Bass reflex');
    aktiveSprache.value = deutscheSprache;
    a.wechsleTyp('horn');
    expect(a.entwurf['name'], 'Basshorn');
    a.dispose();
  });

  testWidgets('Kein Text ist fest auf Deutsch eingebaut', (t) async {
    // Eine Kunstsprache klammert jeden uebersetzten Text ein. Was ohne Klammern erscheint, laeuft nicht ueber tr().
    aktiveSprache.value = Sprache('de', {'@dezimal': ',', for (final x in texte) x: [for (final teil in x.split('|').first.split('\t')) '⟦$teil⟧'].join('\t')});
    final a = await starte(t, const Size(1700, 1000)), roh = <String, String>{};
    final eigennamen = {
      'Open Horn Designer', 'Open Speaker Tools', '/ Language', 'Deutsch', 'English', 'Xmax', 'Umax', 'Pamp', 'Iamp', 'Thiele-Small', //
      for (final d in a.entwuerfe) '${d['drv']['label']}',
      for (final x in a.treiber) ...['${x.drv['label']}', x.name, x.hersteller],
    };
    void sammle(String wo) {
      void nimm(String? s) {
        if (s == null) return;
        var r = s;
        for (var v = ''; v != r;) {
          v = r;
          r = r.replaceAll(RegExp('⟦[^⟦⟧]*⟧'), '');
        }
        for (final n in eigennamen) r = r.replaceAll(n, '');
        if (RegExp('[A-Za-zÄÖÜäöüß]{4,}').hasMatch(r)) roh.putIfAbsent(r, () => wo);
      }

      expect(t.takeException(), isNull, reason: wo);
      for (final w in t.allWidgets) {
        if (w is RichText) nimm(w.text.toPlainText(includeSemanticsLabels: false));
        if (w is Tooltip) nimm(w.message);
        if (w is Semantics) [w.properties.label, w.properties.value, w.properties.hint].forEach(nimm);
      }
    }

    for (final k in bauformen.keys) {
      a.wechsleTyp(k);
      for (final r in ['slider', 'all', 'filter']) {
        a.stelle(() => a.reiter = r);
        await t.pump();
        sammle('$k $r');
      }
    }
    for (final s in ['cmp', 'drv', 'set', 'design']) {
      a.stelle(() => a.seite = s);
      await t.pump();
      sammle(s);
    }
    final c = t.element(find.text('Open Horn Designer'));
    a.wechsleTyp('horn');
    for (final d in [const NeuDialog(), const BauformDialog(), const UmbenennenDialog(), const OeffnenDialog(), const MessungDialog(), const ExportDialog(), const AuslegDialog(), const GroesseDialog(), const VerlaufDialog(), const KegelDialog(), const DreiDDialog(), const SchaltbildDialog(), const OptimierDialog(), const TreibersucheDialog(), const FeedbackDialog(), EigenerTreiberDialog(db.first)]) {
      zeigeDialog(c, d);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      sammle('${d.runtimeType}');
      Navigator.of(c).pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(roh, isEmpty, reason: roh.entries.map((e) => '${e.value}: ${e.key}').join('\n'));
  });

  for (final MapEntry(key: k, value: datei) in dateien.entries) {
    test('Sprachdatei $k passt zur App', () {
      expect(datei['@name'], isNotEmpty);
      expect(datei['@dezimal'], anyOf('.', ','));
      expect([for (final t in datei.keys) if (!t.startsWith('@') && !texte.contains(t)) t], isEmpty, reason: 'Diese Texte gibt es in der App nicht (mehr)');
      for (final MapEntry(key: t, value: u) in datei.entries) {
        if (t.startsWith('@')) continue;
        expect(u.trim(), isNotEmpty, reason: t);
        expect(_platz(u), _platz(t), reason: 'Platzhalter in "$t"');
        expect(_rand(u), _rand(t), reason: 'Leerzeichen am Rand von "$t"');
      }
    });
  }
}
