import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_horn_designer/main.dart';
import 'package:open_horn_designer/src/ansichten.dart';
import 'package:open_horn_designer/src/bausteine.dart';
import 'package:open_horn_designer/src/beschriftung.dart';
import 'package:open_horn_designer/src/bild.dart';
import 'package:open_horn_designer/src/diagramm.dart';
import 'package:open_horn_designer/src/dialoge.dart';
import 'package:open_horn_designer/src/eingaben.dart';
import 'package:open_horn_designer/src/modell.dart';
import 'package:open_horn_designer/src/optimieren.dart';
import 'package:open_horn_designer/src/seiten.dart';
import 'package:open_horn_designer/src/treibersuche.dart';
import 'package:open_horn_designer/src/treibervergleich.dart';
import 'package:open_horn_designer/src/vorgaben.dart';
import 'package:open_horn_designer/src/werkzeuge.dart';
import 'package:open_horn_designer/src/zustand.dart';

final db = ausDatenbank(Treiberdb(jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())));

/// Startet die App in einem Fenster. Zu enge Stellen (Ueberlauf) lassen den Test scheitern.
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

Finder feld(String name) => find.byWidgetPredicate((w) => w is Zahlenfeld && w.name == name);
Future<void> tippe(WidgetTester t, String name, String text) async {
  final f = find.descendant(of: feld(name), matching: find.byType(TextField));
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pump();
}

Future<void> druecke(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  await t.pump();
}

void main() {
  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final s in ['Regular', 'Medium', 'SemiBold']) l.addFont(File('assets/schrift/Inter-$s.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    await l.load();
    final en = File('assets/sprachen/en.json').readAsStringSync();
    sprachen = {'de': deutscheSprache, 'en': Sprache.ausDatei('en', en)};
  });
  tearDown(() => aktiveSprache.value = deutscheSprache);

  for (final (g, sprache) in [for (final s in ['de', 'en']) for (final g in const [Size(840, 600), Size(1080, 760), Size(1280, 860), Size(1700, 1000)]) (g, s)]) {
    testWidgets('Alle Bauformen, Reiter und Seiten passen in ${g.width.round()} x ${g.height.round()}, Sprache $sprache', (t) async {
      aktiveSprache.value = sprachen[sprache]!;
      final a = await starte(t, g);
      for (final k in bauformen.keys) {
        a.wechsleTyp(k);
        expect(a.entwurf['type'], k);
        for (final r in ['slider', 'all', 'filter', 'verlauf']) {
          a.stelle(() => a.reiter = r);
          await t.pump();
          expect(t.takeException(), isNull, reason: '$k $r');
        }
      }
      a.stelle(() => a.offen = {for (final x in ['gfsegs', 'frsegs', 'gfsegs2', 'frsegs2']) x: true});
      a.versuche('x', (d) {
        d['type'] = 'ch';
        (d['ch']['segs'] as List).first['form'] = 'hyp';
        d['env']['filter']['lt']['an'] = 1;
        d['env']['filter']['hp'] = {'f': 30, 'art': 'q', 'n': 4, 'q': .7};
        (d['env']['filter']['eq'] as List).add(<String, dynamic>{'art': 'glocke', 'f': 80, 'g': 3, 'q': 1});
        (d['env']['passiv'] as List).add(<String, dynamic>{'wo': 'p', 'innen': 'r', 'l': 1, 'c': 10, 'r': 8});
      });
      for (final r in ['all', 'filter']) {
        a.stelle(() => a.reiter = r);
        await t.pump();
        expect(t.takeException(), isNull, reason: r);
      }
      for (final s in ['cmp', 'drv', 'set', 'design']) {
        a.stelle(() => a.seite = s);
        await t.pump();
        expect(t.takeException(), isNull, reason: s);
        expect(find.text('Open Horn Designer'), findsOneWidget);
      }
    });
  }

  testWidgets('Jedes Diagramm zeichnet, auch mit Zeiger, bei jeder Bauform', (t) async {
    final a = await starte(t), maus = await t.createGesture(kind: PointerDeviceKind.mouse);
    await maus.addPointer(location: Offset.zero);
    for (final k in ['horn', 'pm', 'ph', 'bp8p']) {
      a.wechsleTyp(k);
      for (final v in ansichten.keys) {
        a.stelle(() {
          a.ansicht = v;
          a.bereich = k == 'pm' ? 4 : 2;
          a.glaettung = 6;
        });
        await t.pump();
        await maus.moveTo(const Offset(800, 500));
        await t.pump();
        await maus.moveTo(const Offset(1230, 480));
        await t.pump();
        expect(t.takeException(), isNull, reason: '$k $v');
      }
    }
    for (final v in ansichten.keys.where((v) => !bilder.contains(v) && !mehrlinig.contains(v))) {
      a.stelle(() {
        a.seite = 'cmp';
        a.vergleichAnsicht = v;
      });
      await t.pump();
      expect(t.takeException(), isNull, reason: 'Vergleich $v');
    }
  });

  testWidgets('Zahl eintippen, unmögliche Werte, Rückgängig und Wiederholen', (t) async {
    final a = await starte(t);
    await tippe(t, 'Mündung', '5000');
    expect((a.entwurf['horn']['segs'] as List).last['s'], 5000);
    expect(find.text('Mündung 5000 cm²', findRichText: true), findsNothing); // steht mit "aktuell" im Verlauf
    expect(a.verlauf.liste.last.text, 'Mündung 5000 cm²');
    await tippe(t, 'Mündung', 'abc');
    expect(a.meldung.value!.text, 'Bitte eine Zahl eingeben.');
    await tippe(t, 'Mündung', '1');
    expect(a.meldung.value!.text, startsWith('Mündung geht von'));
    expect(find.descendant(of: feld('Mündung'), matching: find.text('5000')), findsOneWidget);
    await druecke(t, find.text('Rückgängig').first);
    expect((a.entwurf['horn']['segs'] as List).last['s'], 3600);
    expect(find.descendant(of: feld('Mündung'), matching: find.text('3600')), findsOneWidget);
    await druecke(t, find.text('Wiederholen'));
    expect((a.entwurf['horn']['segs'] as List).last['s'], 5000);
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  for (final g in const [Size(1080, 760), Size(1280, 800), Size(1440, 840), Size(1700, 1000)]) testWidgets('Diagramm und alle Kennzahlen stehen ohne Rollen im Fenster, ${g.width.round()} x ${g.height.round()}', (t) async {
    final a = await starte(t, g);
    for (final zweite in ['', 'x']) for (final k in ['horn', 'br', 'pm']) {
      a.wechsleTyp(k);
      for (final r in ['slider', 'all', 'filter', 'verlauf']) {
        a.stelle(() {
          a.reiter = r;
          a.zweite = zweite;
        });
        await t.pump();
        final bilder = find.byType(Kurvenbild), unten = g.height - 30;
        expect(bilder, findsNWidgets(zweite.isEmpty ? 1 : 2));
        for (final f in [bilder, find.text('Luftvolumen'), if (k == 'br') find.text('Luft im Port'), if (k == 'pm') find.text('Hub Passivmembran')]) {
          expect(t.getRect(f.last).bottom, lessThan(unten), reason: '$k $r $zweite');
        }
        // Ein zweites Diagramm wird in kleinen Fenstern flach, aber lesbar
        expect(t.getSize(bilder.last).height, greaterThan(100), reason: '$k $r $zweite');
      }
    }
  });

  testWidgets('Eckiger Port: umstellen, tippen, zurueck', (t) async {
    final a = await starte(t, const Size(1280, 860));
    a.wechsleTyp('br');
    await t.pump();
    for (final r in ['slider', 'all']) {
      a.stelle(() => a.reiter = r);
      await t.pump();
      final fb = a.ergebnis.z.fb!;
      expect(feld('Port-Durchmesser'), findsOneWidget);
      await druecke(t, find.text('rund'));
      await druecke(t, find.text('eckig (Schlitz)').last);
      expect(feld('Port-Durchmesser'), findsNothing);
      expect(portEckig(a.entwurf['br']), isTrue);
      expect(a.ergebnis.z.fb, closeTo(fb, .3));
      await tippe(t, 'Portbreite', '40');
      await tippe(t, 'Porthöhe', '4');
      expect([a.entwurf['br']['pb'], a.entwurf['br']['ph']], [40, 4]);
      expect(portEckig((jsonDecode(alsDatei(a.entwurf)) as Map)['br']), isTrue);
      await druecke(t, find.text('eckig (Schlitz)'));
      await druecke(t, find.text('rund').last);
      expect(a.entwurf['br']['d'], closeTo(14.3, .01));
      expect((jsonDecode(alsDatei(a.entwurf)) as Map)['br'], isNot(contains('pb')));
      a.entwurf['br']['d'] = 10;
      a.stelle(() {});
      await t.pump();
    }
  });

  testWidgets('Impedanz messen: laden, speichern, in beiden Diagrammen, entfernen', (t) async {
    final a = await starte(t, const Size(1080, 760));
    await druecke(t, find.text('Messung laden'));
    await druecke(t, find.descendant(of: find.byType(MessungDialog), matching: find.text('Impedanz')));
    await t.enterText(find.descendant(of: find.byType(MessungDialog), matching: find.byType(TextField)), '20 8 30\n50 40 0\n200 7 -20');
    await druecke(t, find.text('Laden'));
    expect(a.ansicht, 'z');
    List<Linie> gemessen(int i) => t.widgetList<Kurvenbild>(find.byType(Kurvenbild)).elementAt(i).linien.where((l) => l.gestrichelt).toList();
    expect(gemessen(0).single.p.y, [8, 40, 7]);
    a.stelle(() => a.ansicht = 'zp');
    await t.pump();
    expect(gemessen(0).single.p.y, [30, 0, -20]);
    final wieder = oeffne(alsDatei(a.entwurf)).entwurf;
    expect(wieder['measz'], a.entwurf['measz']);
    // Nur im zweiten Diagramm, auch neben Ansichten mit eigener Legende
    for (final v in ['spl', 'out', 'hall', 'gd', 'v']) {
      a.stelle(() {
        a.ansicht = v;
        a.zweite = 'z';
      });
      await t.pump();
      expect(find.text('Messung (gemessen)'), findsOneWidget, reason: v);
      expect(t.takeException(), isNull, reason: v);
    }
    await druecke(t, find.text('Messung'));
    await druecke(t, find.text('Impedanzmessung entfernen'));
    expect(a.entwurf['measz'], isNull);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Beide Messungen, zwei Diagramme und der eckige Port lassen Platz fuer die Kurven', (t) async {
    final a = await starte(t, const Size(1080, 760));
    a.wechsleTyp('br');
    a.versuche('x', (d) {
      setzePortform(d['br'], true);
      d['meas'] = <String, dynamic>{'name': 'Messung im Freien, 1 m', 'pts': [[20, 80], [50, 90], [200, 95]], 'off': 0};
      d['measz'] = <String, dynamic>{'name': 'Messung mit DATS', 'pts': [[20, 8], [50, 40], [200, 7]]};
    });
    a.stelle(() => a.zweite = 'z');
    await t.pump();
    final bilder = find.byType(Kurvenbild);
    for (var i = 0; i < 2; i++) expect(t.getSize(bilder.at(i)).height, greaterThan(90));
    expect(t.getRect(find.text('Luftvolumen')).bottom, lessThan(730));
    // Mit sechs Treibern im Vergleich bleibt genauso viel Platz
    a.zumVergleich(db.where((x) => x.hersteller == 'Lavoce' && x.zoll == 12).take(6).toList());
    await t.pump();
    for (var i = 0; i < 2; i++) expect(t.getSize(bilder.at(i)).height, greaterThan(90));
    expect(t.getRect(find.text('Luftvolumen')).bottom, lessThan(730));
    // Auch eng und umgekehrt
    for (final g in const [Size(840, 600), Size(1080, 760), Size(1700, 1000)]) {
      t.view.physicalSize = g;
      for (final (v, w) in [('spl', 'z'), ('z', 'spl'), ('gd', 'v'), ('out', 'spl')]) {
        a.stelle(() {
          a.ansicht = v;
          a.zweite = w;
        });
        await t.pump();
        expect(t.takeException(), isNull, reason: '$g $v $w');
      }
    }
    await t.pump(const Duration(seconds: 5));
  });

  test('Richtwerte: Luft im Port und Gruppenlaufzeit', () {
    final [pa, hifi] = grenzlinien('v');
    final [regel, schwelle] = grenzlinien('gd');
    expect([pa.$3(40), hifi.$3(40)], [17, 10]);
    expect(regel.$3(50), 20);
    expect(regel.$3(800), isNull);
    expect(schwelle.$3(100), isNull);
    expect(schwelle.$3(1000), closeTo(2.1, .01));
    expect(grenzlinien('spl'), isEmpty);
  });

  testWidgets('Kennzahlen nennen den Wert vorher, festgehalten geht vor', (t) async {
    final a = await starte(t);
    expect(find.textContaining('vorher'), findsNothing);
    await tippe(t, 'Länge', '300');
    expect(find.text('vorher 41'), findsOneWidget);
    a.zurueck();
    await t.pump();
    expect(find.textContaining('vorher'), findsNothing);
    await druecke(t, find.text('Festhalten'));
    await tippe(t, 'Länge', '260');
    await tippe(t, 'Länge', '300');
    expect(find.text('fest 41'), findsOneWidget);
  });

  testWidgets('Zweites Diagramm ein- und ausblenden, bleibt gespeichert', (t) async {
    final a = await starte(t, const Size(1440, 840));
    await druecke(t, find.text('Zweites Diagramm'));
    expect(find.byType(Kurvenbild), findsNWidgets(2));
    final b = App(db);
    expect(b.lade(a.alsText()), isTrue);
    expect(b.zweite, 'x');
    b.dispose();
    await druecke(t, find.text('Ausblenden'));
    expect(find.byType(Kurvenbild), findsOneWidget);
  });

  testWidgets('Zahl ersetzen ohne Löschen, Strg+Z im Feld gilt dem Entwurf', (t) async {
    final a = await starte(t);
    final f = find.descendant(of: feld('Länge'), matching: find.byType(TextField));
    await t.tap(f);
    await t.pump();
    final regler = t.widget<TextField>(f).controller!;
    expect(regler.selection, const TextSelection(baseOffset: 0, extentOffset: 3));
    await t.enterText(f, '300');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(summeLaenge(a.entwurf), 300);
    expect(regler.selection, const TextSelection(baseOffset: 0, extentOffset: 3));
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pump();
    expect(summeLaenge(a.entwurf), 240);
    expect(regler.text, '240');
  });

  testWidgets('Alle Werte: Springen zu einem Feld', (t) async {
    final a = await starte(t);
    a.stelle(() => a.reiter = 'all');
    await t.pump();
    expect(t.getRect(find.text('Endstufe').first).top, greaterThan(860));
    await druecke(t, find.text('Springen zu'));
    await t.tap(find.descendant(of: find.byType(Menuepunkt), matching: find.text('Endstufe')));
    await t.pumpAndSettle();
    expect(t.getRect(find.text('Endstufe').first).bottom, lessThan(860));
  });

  testWidgets('Treiberseite zeigt die Kurve mit dem gewählten Treiber, Pfeiltasten blättern', (t) async {
    final a = await starte(t, const Size(1440, 840)), vorher = jsonEncode(a.entwurf);
    oeffneTreiberseite(a);
    await t.pump();
    expect(find.byType(Kurvenvergleich), findsOneWidget);
    expect(t.getRect(find.textContaining('Verwenden in')).bottom, lessThan(840));
    await t.tap(find.textContaining('15LEX1600FE', findRichText: true).first);
    await t.pump();
    final alt = a.treiberwahl;
    expect(alt, contains('15LEX1600FE'));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(a.treiberwahl, isNot(alt));
    expect(jsonEncode(a.entwurf), vorher, reason: 'Ansehen ändert nichts');
  });

  for (final sprache in ['de', 'en']) testWidgets('Einbaumaße sind zugeklappt, Lücken heißen nicht angegeben, Sprache $sprache', (t) async {
    aktiveSprache.value = sprachen[sprache]!;
    final a = await starte(t, const Size(1440, 840)), de = sprache == 'de';
    a.stelle(() {
      a.seite = 'drv';
      a.treiberwahl = 'Lavoce SAF184.01';
    });
    await t.pump();
    final titel = find.text(de ? 'Einbaumaße' : 'Mounting dimensions'), luecke = find.text(de ? 'nicht angegeben' : 'not stated');
    expect(find.text(de ? 'Lochkreis' : 'Bolt circle'), findsNothing, reason: 'zugeklappt');
    await druecke(t, titel);
    expect(luecke, findsNothing);
    for (final x in de ? ['Einbaumaße', 'Lochkreis', 'Schraublöcher', 'Tiefe hinter dem Flansch'] : ['Mounting dimensions', 'Bolt circle', 'Screw holes', 'Depth behind flange']) expect(find.text(x), findsOneWidget, reason: x);
    expect(find.textContaining('8 × Ø 8', findRichText: true), findsWidgets);
    expect(find.textContaining(de ? '422,6 mm' : '422.6 mm', findRichText: true), findsWidgets);
    expect(find.text(de ? 'Flanschdicke' : 'Flange thickness'), findsNothing, reason: 'nennt Lavoce nicht');
    a.stelle(() => a.treiberwahl = '18 Sound 18LW2600');
    await t.pump();
    expect(luecke, findsOneWidget, reason: '18 Sound nennt keine Schraublöcher, der Bereich bleibt beim nächsten Treiber offen');
    final m = einbauzeilen(db.firstWhere((x) => x.id == 'Precision Devices PD.1850/2'));
    expect([for (final x in m) x.$2], contains('6 × M8'));
  });

  testWidgets('Entwurf in der Liste umbenennen: erst auswählen, dann in den Namen klicken', (t) async {
    final a = await starte(t), zweiter = a.entwuerfe[1];
    Finder inListe(String n) => find.descendant(of: find.byType(ListView), matching: find.text(n));
    final eingabe = find.descendant(of: find.byType(ListView), matching: find.byType(TextField));
    await druecke(t, inListe('Reflexbox 12 Zoll'));
    expect(a.aktuell, zweiter['id']);
    expect(eingabe, findsNothing);

    await druecke(t, inListe('Reflexbox 12 Zoll'));
    await t.enterText(eingabe, 'Sub Keller');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(a.entwurf['name'], 'Sub Keller');
    expect(eingabe, findsNothing);
    a.zurueck();
    await t.pump();
    expect(a.entwurf['name'], 'Reflexbox 12 Zoll');

    // Esc und ein leeres Feld lassen den Namen, wie er ist
    await druecke(t, inListe('Reflexbox 12 Zoll'));
    await t.enterText(eingabe, 'Nein');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(a.entwurf['name'], 'Reflexbox 12 Zoll');
    await druecke(t, inListe('Reflexbox 12 Zoll'));
    await t.enterText(eingabe, ' ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(a.entwurf['name'], 'Reflexbox 12 Zoll');

    // Klick auf einen anderen Entwurf übernimmt den Namen und wechselt
    await druecke(t, inListe('Reflexbox 12 Zoll'));
    await t.enterText(eingabe, 'Sub Bar');
    await druecke(t, inListe('Basshorn 15 Zoll'));
    await t.pump();
    expect(a.entwurf['name'], 'Basshorn 15 Zoll');
    expect(a.mitId(zweiter['id'])!['name'], 'Sub Bar');
  });

  testWidgets('Schieberegler rechnet mit und ergibt einen Verlaufseintrag', (t) async {
    final a = await starte(t), vorher = a.ergebnis.z.volumen;
    await t.drag(find.byType(Slider).at(1), const Offset(60, 0));
    await t.pump();
    expect(summeLaenge(a.entwurf), greaterThan(260));
    expect(a.ergebnis.z.volumen, greaterThan(vorher));
    expect(a.verlauf.liste.length, 2);
  });

  testWidgets('Pfeiltasten im Zahlenfeld', (t) async {
    final a = await starte(t);
    await t.tap(find.descendant(of: feld('Rückkammer'), matching: find.byType(TextField)));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pump();
    expect(a.entwurf['horn']['vrc'], 61);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await t.pump();
    expect(a.entwurf['horn']['vrc'], 51);
  });

  testWidgets('Alle Werte: Abschnitte, Flächensprung, Herkunft, Abstimmung', (t) async {
    final a = await starte(t);
    a.stelle(() => a.reiter = 'all');
    await t.pump();
    await tippe(t, 'Anfangsfläche Abschnitt 2', '1200');
    expect(a.entwurf['horn']['segs'][1]['von'], 1200);
    await tippe(t, 'Anfangsfläche Abschnitt 2', '');
    expect((a.entwurf['horn']['segs'][1] as Map).containsKey('von'), isFalse);
    await druecke(t, find.text('Abschnitt'));
    expect(segmente(a.entwurf).length, 4);
    await druecke(t, find.bySemanticsLabel('Abschnitt 1 löschen'));
    expect(segmente(a.entwurf).length, 3);
    await tippe(t, 'Antriebskraft', '22,5');
    expect(a.entwurf['drv']['bl'], 22.5);
    expect(a.entwurf['src']['drv.bl'], 'e');
    a.wechsleTyp('br');
    await t.pump();
    await tippe(t, 'Abstimmung, stellt die Portlänge', '40');
    expect(abstimmung(rein(a.entwurf)), closeTo(40, .2));
  });

  testWidgets('Auswahlfeld öffnet ein Menü und setzt den Wert', (t) async {
    final a = await starte(t);
    a.stelle(() => a.reiter = 'all');
    await t.pump();
    await druecke(t, find.bySemanticsLabel('Form Abschnitt 1: Expo'));
    await druecke(t, find.text('Traktrix'));
    expect(segmente(a.entwurf).first['form'], 'tra');
    expect(find.text('Hyperbel'), findsNothing);
  });

  for (final sprache in ['de', 'en']) testWidgets('Alle Dialoge öffnen bei jeder Fensterbreite, Sprache $sprache', (t) async {
    aktiveSprache.value = sprachen[sprache]!;
    for (final g in const [Size(840, 600), Size(1280, 860)]) {
      final a = await starte(t, g), c = t.element(find.text('Open Horn Designer'));
      for (final k in ['horn', 'ch', 'br', 'ph', 'dbr']) {
        a.wechsleTyp(k);
        for (final d in [const NeuDialog(), const BauformDialog(), const UmbenennenDialog(), const OeffnenDialog(), const MessungDialog(), const ExportDialog(), if (auslegbar.containsKey(k)) const AuslegDialog(), const GroesseDialog(), if (segmente(a.entwurf).isNotEmpty) const VerlaufDialog(), const KegelDialog(), const DreiDDialog(), const SchaltbildDialog(), const OptimierDialog(), const TreibersucheDialog(), EigenerTreiberDialog(db.first)]) {
          zeigeDialog(c, d);
          await t.pump();
          await t.pump(const Duration(milliseconds: 300));
          expect(t.takeException(), isNull, reason: '$k ${d.runtimeType}');
          await t.tap(find.text(tr('Schließen')));
          await t.pump();
          await t.pump(const Duration(milliseconds: 300));
          expect(find.text(tr('Schließen')), findsNothing, reason: '${d.runtimeType}');
        }
      }
    }
  });

  testWidgets('Hornresp-Datei öffnen und jede Exportart', (t) async {
    final a = await starte(t);
    await druecke(t, find.text('Öffnen'));
    await t.pump(const Duration(milliseconds: 300));
    await druecke(t, find.text('Beispiel einsetzen'));
    await druecke(t, find.text('Öffnen').last);
    await t.pump(const Duration(milliseconds: 300));
    expect(a.entwurf['name'], 'Beispielhorn');
    expect(a.entwuerfe.length, 4);
    for (final (k, _, _, _) in exportArten) expect(exportText(a.entwurf, k).text.length, greaterThan(300), reason: k);
    expect(rein(oeffne(exportText(a.entwurf, 'json').text).entwurf), rein(a.entwurf));
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Eigener Treiber über Thiele-Small, verwenden, löschen', (t) async {
    final a = await starte(t);
    a.stelle(() => a.seite = 'drv');
    await t.pump();
    await druecke(t, find.text('Eigener Treiber'));
    await t.pump(const Duration(milliseconds: 300));
    await druecke(t, find.text('Thiele-Small'));
    await t.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is Zahlkasten && w.name == 'Fs'), matching: find.byType(TextField)), '35');
    await druecke(t, find.text('Speichern'));
    await t.pump(const Duration(milliseconds: 300));
    expect(a.eigeneTreiber.length, 1);
    expect(thieleSmall(a.treiber.first.drv).fs, closeTo(35, .01));
    await druecke(t, find.textContaining('Verwenden in'));
    expect(a.entwurf['drv']['label'], 'Mein Treiber');
    expect(a.seite, 'design');
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Automatische Suche: Bereich, Hersteller und einzelnen Treiber schalten', (t) async {
    for (final g in const [Size(1280, 860), Size(860, 700)]) {
      final a = await starte(t, g), hifi = db.where((x) => x.bereiche.contains('HiFi')).length, ohnePa = db.where((x) => x.bereiche.any((b) => b != 'PA')).length;
      a.stelle(() => a.seite = 'drv');
      await t.pump();
      Finder taste(String name) => find.byWidgetPredicate((w) => w is Taste && w.name == name);
      await druecke(t, taste('PA für die automatische Suche'));
      expect(a.datenbank.where(a.inSuche).length, ohnePa);
      expect(find.text('$ohnePa von ${db.length} an'), findsOneWidget);
      final wahl = a.treiber.firstWhere((x) => x.id == a.treiberwahl);
      expect(wahl.bereiche, ['PA']);
      await druecke(t, taste('${wahl.id} für die automatische Suche'));
      expect(a.datenbank.where(a.inSuche).length, ohnePa + 1);
      expect(a.treiberwahl, wahl.id);
      await druecke(t, taste('${wahl.hersteller} mitsuchen'));
      expect(a.inSuche(wahl), isFalse);
      await druecke(t, find.text('Alle einschalten'));
      expect(a.datenbank.every(a.inSuche), isTrue);
      await druecke(t, find.text('HiFi').first);
      expect(find.textContaining('$hifi von ${a.treiber.length} Treibern.'), findsOneWidget);
    }
  });

  for (final sprache in ['de', 'en']) testWidgets('Favoriten: Stern, Filter, schneller Wechsel, nur darin suchen, Sprache $sprache', (t) async {
    aktiveSprache.value = sprachen[sprache]!;
    for (final g in const [Size(1280, 860), Size(860, 700)]) {
      final a = await starte(t, g);
      Finder stern(TreiberEintrag x) => find.byWidgetPredicate((w) => w is Taste && w.name == tr('{0} als Favorit', [x.name])).first;
      a.stelle(() => a.seite = 'drv');
      await t.pump();
      expect(t.takeException(), isNull);
      await druecke(t, find.text(tr('Favoriten ({0})', [0])));
      expect(find.text(tr('Noch keine Favoriten. Klick auf den Stern vor einem Treiber, dann steht er hier.')), findsOneWidget);
      await druecke(t, find.text(tr('Favoriten ({0})', [0])));
      final x = a.treiber.firstWhere((x) => x.id == a.treiberwahl), y = db.firstWhere((y) => y.hersteller == 'Lavoce' && y.zoll == 15);
      await druecke(t, stern(x));
      expect(a.treiberwahl, x.id);
      a.stelle(() => a.suche = y.name);
      await t.pump();
      await druecke(t, stern(y));
      a.stelle(() {
        a.suche = '';
        a.nurFavoriten = true;
      });
      await t.pump();
      expect(a.favoritenliste.map((f) => f.id), [x.id, y.id]);
      expect(find.textContaining(tr('{0} von {1} Treibern. Fs, Qts und Vas sind aus den Grundwerten gerechnet. Pfeiltasten blättern.', [2, a.treiber.length])), findsOneWidget);

      // Im Entwurf stehen sie gleich unter "Wechseln"
      a.stelle(() => a.seite = 'design');
      await t.pump();
      await druecke(t, find.byWidgetPredicate((w) => w is Taste && w.name == tr('Treiber wechseln')).first);
      await druecke(t, find.textContaining('${y.name}, '));
      expect(a.entwurf['drv']['label'], y.drv['label']);
      a.meldungWeg();
      await t.pump(const Duration(seconds: 5));

      // Nur Favoriten: auch abgeschaltete rechnen mit
      a.waehleFuerSuche(const Treiberauswahl(bereicheAus: {...bereichsnamen}));
      final s = Suchstand.neu(a)..nurFavoriten = true;
      expect(s.auswahl(a).map((f) => f.id).toSet(), {x.id, y.id});
      s.zoll = 15;
      expect(s.auswahl(a).single.id, y.id);
      a.stelle(() => a.seite = 'drv');
      await t.pump();
      await druecke(t, find.text(tr('Passende Treiber finden')));
      await t.pump(const Duration(milliseconds: 300));
      await druecke(t, find.text(tr('Nur Favoriten ({0})', [2])));
      expect(find.text(tr('{0} Favoriten rechnen mit, auch abgeschaltete und eigene.', [2])), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text(tr('Schließen')).first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      final b = App(db)..lade(a.alsText());
      expect(b.nurFavoriten, isTrue);
      b.dispose();
    }
  });

  testWidgets('Favoriten: eigener Treiber und gemeinsame Datei', (t) async {
    var datei = const Favoriten().mit('von ohd');
    var kaputt = false;
    final a = App(db, sichereFavoriten: (tun) async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      if (kaputt) throw StateError('voll');
      return datei = tun(datei);
    });
    addTearDown(a.dispose);
    a.eigeneTreiber.add(db.first.alsEigener('Meiner'));
    a.schalteFavorit(a.treiber.first);
    a.schalteFavorit(db[1]);
    a.schalteFavorit(db[2]);
    a.schalteFavorit(db[1]);
    expect(a.favoritenliste.map((x) => x.id), ['eigen:Meiner', db[2].id]);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    expect(datei.liste.keys, ['von ohd', 'eigen:Meiner', db[2].id], reason: 'was ohd inzwischen eintrug, bleibt');
    expect(datei.eigene.single.drv()['bl'], db.first.drv['bl']);
    a.loescheEigenen(a.treiber.first);
    await t.pump(const Duration(milliseconds: 100));
    expect(datei.liste.keys, ['von ohd', db[2].id]);
    a.meldungWeg();
    kaputt = true;
    a.schalteFavorit(db[3]);
    await t.pump(const Duration(milliseconds: 100));
    expect(a.meldung.value!.text, 'Die Favoriten ließen sich nicht speichern.');
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  for (final sprache in ['de', 'en']) testWidgets('Treiber vergleichen: alle im eigenen Entwurf, Maße bleiben, Sprache $sprache', (t) async {
    aktiveSprache.value = sprachen[sprache]!;
    for (final g in const [Size(1280, 860), Size(840, 600)]) {
      final a = await starte(t, g), zwoelf = [for (final x in db) if (x.hersteller == 'Lavoce' && x.zoll == 12) x].take(6).toList();
      a.waehle(a.entwuerfe[1]['id']);
      final vorher = jsonEncode(a.entwurf);
      a.stelle(() => a.seite = 'drv');
      await t.pump();
      await druecke(t, find.text(tr('Treiber vergleichen ({0})', [0])));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(tr('Noch kein Treiber im Vergleich. „Treiber dazunehmen“ zeigt deine Favoriten und den Weg zur ganzen Liste.')), findsOneWidget);
      await t.tap(find.text(tr('Schließen')).first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));

      // Von der Treiberseite
      a.stelle(() => a.treiberwahl = zwoelf[0].id);
      await t.pump();
      await druecke(t, find.text(tr('Zum Vergleich')));
      expect(a.treibervergleich, [zwoelf[0].id]);
      await druecke(t, find.text(tr('Im Vergleich')));
      expect(a.treibervergleich, isEmpty);

      // Im Entwurf neben "Wechseln": Favoriten dazu, die Kurven stehen im Diagramm
      for (final x in zwoelf) a.schalteFavorit(x);
      a.stelle(() => a.seite = 'design');
      await t.pump();
      final dazu = find.byWidgetPredicate((w) => w is Taste && w.name == tr('Treiber zum Vergleich hinzufügen'));
      await druecke(t, dazu);
      await druecke(t, find.textContaining('${zwoelf[0].name}, '));
      expect(a.treibervergleich, [zwoelf[0].id]);
      await druecke(t, dazu);
      await druecke(t, find.text(tr('Alle {0} dazunehmen', [5])));
      expect(a.treibervergleich, hasLength(6));
      for (final v in ansichten.keys) {
        a.stelle(() => a.ansicht = v);
        await t.pump();
        expect(t.takeException(), isNull, reason: v);
      }
      a.stelle(() => a.ansicht = 'spl');
      await t.pump();
      expect(t.widgetList<Kurvenbild>(find.byType(Kurvenbild)).first.linien.where((l) => !l.geist), hasLength(7));
      await druecke(t, find.text(tr('Zahlen vergleichen')));
      await t.pump(const Duration(milliseconds: 300));
      final bild = t.widget<Kurvenbild>(find.descendant(of: find.byType(TreibervergleichDialog), matching: find.byType(Kurvenbild)));
      expect(bild.linien, hasLength(7));
      // Zahlen wie nach dem Einsetzen
      final e = a.rechner.kennzahlen(a.probeMit(zwoelf[1])!);
      expect(find.text('${fmt(e.z.bezug, 1)} dB'), findsWidgets);
      for (final v in hauptansichten) {
        await druecke(t, find.descendant(of: find.byType(TreibervergleichDialog), matching: find.text(ansichten[v]!.name)).first);
        expect(a.treiberansicht, v);
      }
      await druecke(t, find.byWidgetPredicate((w) => w is Taste && w.name == tr('{0} aus dem Vergleich nehmen', [zwoelf[0].name])).last);
      expect(a.treibervergleich, hasLength(5));
      await druecke(t, find.text(tr('Treiber dazunehmen')));
      await druecke(t, find.textContaining('${zwoelf[0].name}, '));
      expect(a.treibervergleich.last, zwoelf[0].id);
      expect(jsonEncode(a.entwurf), vorher, reason: 'Vergleichen ändert nichts');
      await druecke(t, find.byWidgetPredicate((w) => w is Taste && w.name == tr('{0} verwenden', [zwoelf[1].name])));
      await t.pump(const Duration(milliseconds: 300));
      expect(a.entwurf['drv']['label'], zwoelf[1].drv['label']);
      expect(a.entwurf['br'], jsonDecode(vorher)['br']);
      expect(a.ergebnis.z.bezug, closeTo(e.z.bezug, 1e-9));
      expect(t.takeException(), isNull);
      a.meldungWeg();
      await t.pump(const Duration(seconds: 5));
    }
  });

  for (final sprache in ['de', 'en']) testWidgets('Passende Treiber finden: nur eingeschaltete rechnen, Fund wird ein Entwurf, Sprache $sprache', (t) async {
    aktiveSprache.value = sprachen[sprache]!;
    for (final g in const [Size(1280, 860), Size(840, 600)]) {
      final a = await starte(t, g);
      a.stelle(() => a.seite = 'drv');
      // Wenige Treiber, damit der Test kurz bleibt
      a.waehleFuerSuche(Treiberauswahl(herstellerAus: {for (final x in db) if (x.hersteller != 'Lavoce') x.hersteller}));
      await t.pump();
      Future<void> warte([bool Function()? bis]) async {
        for (var i = 0; i < 600 && !(bis?.call() ?? false); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await t.pump();
          if (bis == null && i > 5) return;
        }
      }

      Future<void> oeffne() async {
        await druecke(t, find.text(tr('Passende Treiber finden')));
        await t.pump(const Duration(milliseconds: 300));
      }

      Future<void> setze(String name, String wert) async {
        final f = find.descendant(of: find.byWidgetPredicate((w) => w is Zahlkasten && w.name == tr(name)), matching: find.byType(TextField));
        await t.ensureVisible(f);
        await t.enterText(f, wert);
        await t.pump();
      }

      await oeffne();
      final s = a.suchstand!
        ..typ = 'br'
        ..zoll = 12;
      await setze('Luftvolumen höchstens', 'x');
      await druecke(t, find.text(tr('Suchen')));
      expect(find.textContaining('5000'), findsOneWidget, reason: 'unlesbare Zahl wird gemeldet');
      await setze('Luftvolumen höchstens', '80');
      expect(s.auswahl(a).every((x) => x.hersteller == 'Lavoce' && x.zoll == 12), isTrue);
      await druecke(t, find.text(tr('Suchen')));
      expect(find.text(tr('Suche anhalten')), findsOneWidget);
      await druecke(t, find.text(tr('Suche anhalten')));
      await warte();
      expect(s.treffer, isNull, reason: 'angehalten heißt ohne Ergebnis');
      await druecke(t, find.text(tr('Suchen')));
      await warte(() => s.treffer != null);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(s.treffer, hasLength(10));
      for (final x in s.treffer!) {
        expect(x.fund.verstoss, 0);
        expect(x.fund.leistung.volumen, lessThanOrEqualTo(80.01));
        expect(x.fund.leistung.impedanz, greaterThanOrEqualTo(vierOhm - .01));
      }
      final zweiter = s.treiber[s.treffer![1].treiber];
      await druecke(t, find.byWidgetPredicate((w) => w is Taste && w.name == tr('Platz {0}: {1}', [2, zweiter.name])));
      expect(s.wahl, 1);

      // Schliessen kostet nichts, das Ergebnis steht beim naechsten Oeffnen noch da
      await t.tap(find.text(tr('Schließen')).first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
      await oeffne();
      final n = a.entwuerfe.length;
      await druecke(t, find.text(tr('Als neuen Entwurf anlegen')));
      await t.pump(const Duration(milliseconds: 300));
      expect(a.entwuerfe, hasLength(n + 1));
      expect(a.seite, 'design');
      expect(a.entwurf['type'], 'br');
      expect(a.entwurf['drv']['label'], zweiter.drv['label']);
      expect(a.entwurf['drv']['xmax'], zweiter.drv['xmax'], reason: 'im Entwurf gilt das Datenblatt');
      expect(a.ergebnis.z.volumen, closeTo(s.treffer![1].fund.leistung.volumen, .01));
      expect(t.takeException(), isNull);
      a.meldungWeg();
      await t.pump(const Duration(seconds: 5));
    }
  });

  testWidgets('Passende Treiber finden ohne Entwurf und mit unerfüllbaren Vorgaben', (t) async {
    final a = await starte(t);
    while (!a.leer) a.loesche();
    a.meldungWeg();
    a.eigeneTreiber.add(db.first.alsEigener('Meiner'));
    a.waehleFuerSuche(const Treiberauswahl(bereicheAus: {...bereichsnamen}));
    a.stelle(() => a.seite = 'drv');
    await t.pump();
    await druecke(t, find.text('Passende Treiber finden'));
    await t.pump(const Duration(milliseconds: 300));
    final s = a.suchstand!;
    await druecke(t, find.text('Eigene Treiber mitsuchen'));
    await druecke(t, find.text('Suchen'));
    expect(find.textContaining('Kein Treiber ist dafür eingeschaltet'), findsOneWidget);
    await druecke(t, find.text('Eigene Treiber mitsuchen'));
    await t.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is Zahlkasten && w.name == 'Pegel überall mindestens'), matching: find.byType(TextField)), '150');
    await druecke(t, find.text('Suchen'));
    for (var i = 0; i < 600 && s.treffer == null; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.textContaining('Kein Treiber schafft alle Vorgaben'), findsOneWidget);
    await druecke(t, find.text('Als neuen Entwurf anlegen'));
    await t.pump(const Duration(milliseconds: 300));
    expect(a.entwurf['name'], 'Bassreflex Meiner');
    expect(t.takeException(), isNull);
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Passende Treiber finden mit festen Maßen', (t) async {
    for (final g in const [Size(1280, 860), Size(840, 600)]) {
      final a = await starte(t, g);
      a.wechsleTyp('br');
      a.setzeTreiber(db.firstWhere((x) => x.hersteller == 'Lavoce' && x.zoll == 12));
      a.stelle(() => a.seite = 'drv');
      a.waehleFuerSuche(Treiberauswahl(herstellerAus: {for (final x in db) if (x.hersteller != 'Lavoce') x.hersteller}));
      await t.pump();
      await druecke(t, find.text('Passende Treiber finden'));
      await t.pump(const Duration(milliseconds: 300));
      final s = a.suchstand!, haken = find.text('Maße festhalten, für fertige Pläne');
      Finder feld(String n) => find.byWidgetPredicate((w) => w is Zahlkasten && w.name == n);
      expect(feld('Einbautiefe höchstens'), findsNothing);
      await druecke(t, haken);
      expect(s.zoll, 12);
      expect(feld('Luftvolumen höchstens'), findsNothing);
      expect(find.text('Bauform'), findsNothing);
      expect(s.felder['w'], isNotEmpty);
      final alle = s.auswahl(a);
      await t.ensureVisible(feld('Einbautiefe höchstens'));
      await t.enterText(find.descendant(of: feld('Einbautiefe höchstens'), matching: find.byType(TextField)), '140');
      await t.pump();
      expect(s.auswahl(a), hasLength(lessThan(alle.length)));
      expect(s.auswahl(a).every((x) => (x.tiefe ?? 0) <= 140), isTrue);
      await druecke(t, find.text('Suchen'));
      for (var i = 0; i < 600 && s.treffer == null; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      expect(t.takeException(), isNull);
      expect(s.treffer, isNotEmpty);
      expect(s.jetzt, isNotNull);
      final vorher = kopie(a.entwurf['br']);
      await druecke(t, find.text('Als neuen Entwurf anlegen'));
      await t.pump(const Duration(milliseconds: 300));
      expect(a.entwurf['br'], vorher, reason: 'kein Maß darf sich ändern');
      expect(a.entwurf['drv']['label'], s.treiber[s.treffer!.first.treiber].drv['label']);
      a.meldungWeg();
      await t.pump(const Duration(seconds: 5));
      // Ausschalten bringt die normalen Vorgaben zurueck
      a.stelle(() => a.seite = 'drv');
      await t.pump();
      await druecke(t, find.text('Passende Treiber finden'));
      await t.pump(const Duration(milliseconds: 300));
      await druecke(t, haken);
      expect(s.felder['w'], '6');
      expect(feld('Luftvolumen höchstens'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text('Schließen').first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 300));
    }
  });

  test('Zustand sichern und laden', () {
    final a = App(db)..wechsleTyp('br');
    a.setzeTreiber(db[5]);
    a.meldungWeg();
    final s = a.alsText(), b = App(db);
    expect(b.lade(s), isTrue);
    expect(b.alsText(), s);
    b.zurueck();
    expect(b.entwurf['type'], 'br');
    expect(b.entwurf['drv']['label'], isNot(a.entwurf['drv']['label']));
    for (final kaputt in ['', '{}', '[]', s.substring(0, 500), s.replaceFirst('"entwuerfe":[', '"entwuerfe":[{"name":"x"},')]) {
      final c = App(db), vor = c.alsText();
      expect(c.lade(kaputt), isFalse);
      expect(c.alsText(), vor);
    }
  });

  testWidgets('Rechtsklick löscht Entwürfe bis zum letzten, Rückgängig holt sie zurück', (t) async {
    final a = await starte(t), vorher = [for (final d in a.entwuerfe) d['name']];
    expect(a.aendere('Rückkammer', (d) => d['horn']['vrc'] = 70), isNull);
    expect(a.kannZurueck, isTrue);
    Future<void> loesche(String name) async {
      await t.tap(find.text(name).first, buttons: kSecondaryButton);
      await t.pump();
      expect(find.text('Duplizieren'), findsOneWidget);
      await t.tap(find.text('Löschen'));
      await t.pump();
      await t.pump();
      expect(t.takeException(), isNull);
    }

    await loesche('Reflexbox 12 Zoll');
    expect(a.entwurf['name'], 'Basshorn 15 Zoll', reason: 'der offene Entwurf bleibt offen');
    await t.tap(find.text('Rückgängig').last);
    await t.pump();
    expect([for (final d in a.entwuerfe) d['name']], vorher);
    a.waehle(a.entwuerfe.first['id']);
    await t.pump();
    for (final n in vorher) await loesche('$n');
    expect(a.leer, isTrue);
    expect(find.text('Kein Entwurf vorhanden'), findsOneWidget);
    for (final g in const [Size(840, 600), Size(1280, 860)]) {
      t.view.physicalSize = g;
      for (final s in ['design', 'cmp', 'drv', 'set']) {
        a.stelle(() => a.seite = s);
        await t.pump();
        expect(t.takeException(), isNull, reason: '$s $g');
      }
    }
    // Leerer Stand ueberlebt den Neustart, danach geht es normal weiter
    final b = App(db);
    expect(b.lade(a.alsText()), isTrue);
    expect(b.leer, isTrue);
    b.neu('br');
    expect(b.entwurf['name'], 'Bassreflex');
    b.dispose();
    a.stelle(() => a.seite = 'design');
    await t.pump();
    for (var i = 0; i < 3; i++) a.zurueck();
    await t.pump();
    expect([for (final d in a.entwuerfe) d['name']], unorderedEquals(vorher));
    a.waehle(a.entwuerfe.firstWhere((d) => d['type'] == 'horn')['id']);
    expect(a.kannZurueck, isTrue, reason: 'der Verlauf kommt mit zurück');
    a.meldungWeg();
    await t.pump();
  });

  test('Automatischer Name folgt der Bauform, ein eigener bleibt', () {
    final a = App(db)..neu('closed');
    expect(a.entwurf['name'], 'Geschlossen');
    a.wechsleTyp('br');
    expect(a.entwurf['name'], 'Bassreflex');
    a.zurueck();
    expect(a.entwurf['name'], 'Geschlossen');
    a.versuche(App.umbenannt('Bassreflex'), (d) => d['name'] = 'Bassreflex');
    a.wechsleTyp('horn');
    expect(a.entwurf['name'], 'Bassreflex');
    a.waehle(a.entwuerfe.first['id']);
    a.wechsleTyp('br');
    expect(a.entwurf['name'], 'Basshorn 15 Zoll');
    // Alter Stand mit unpassendem Namen wird beim Laden berichtigt
    final b = App(db)..neu('closed');
    b.versuche('alt', (d) => d['type'] = 'ph');
    expect(b.entwurf['name'], 'Geschlossen');
    final c = App(db);
    expect(c.lade(b.alsText()), isTrue);
    expect(c.entwurf['name'], bauformen['ph']);
    for (final x in [a, b, c]) x.dispose();
  });

  testWidgets('Optimieren: Vorschläge halten die Vorgaben ein und lassen sich übernehmen', (t) async {
    final a = await starte(t);
    Future<void> setze(String name, String wert) async {
      final f = find.descendant(of: find.byWidgetPredicate((w) => w is Zahlkasten && w.name == name), matching: find.byType(TextField));
      await t.ensureVisible(f);
      await t.enterText(f, wert);
      await t.pump();
    }

    Future<Suchergebnis> suche() async {
      await druecke(t, find.text('Suchen'));
      final s = t.state<OptimierDialogState>(find.byType(OptimierDialog));
      for (var i = 0; i < 1200 && s.ergebnis == null; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      await t.pump();
      return s.ergebnis!;
    }

    final d = jsonEncode(a.entwurf['drv']), filter = jsonEncode(a.entwurf['env']);
    await druecke(t, find.text('Werkzeuge'));
    await druecke(t, find.text('Optimieren'));
    await t.pump(const Duration(milliseconds: 300));
    await setze('Luftvolumen höchstens', 'x');
    await druecke(t, find.text('Suchen'));
    expect(find.textContaining('5000'), findsOneWidget);
    await setze('Luftvolumen höchstens', '250');
    final e = await suche();
    expect(e.vorschlaege, isNotEmpty);
    expect(t.takeException(), isNull);
    await druecke(t, find.byWidgetPredicate((w) => w is Taste && (w.name ?? '').startsWith('Vorschlag 2: ')));

    // Zu viel verlangt: die App sagt, was fehlt und was helfen wuerde
    await setze('Pegel überall mindestens', '145');
    final x = await suche();
    expect(x.vorschlaege, isEmpty);
    expect(find.text('Alle Vorgaben zusammen gehen nicht.'), findsOneWidget);
    expect(find.textContaining('statt 145 dB'), findsOneWidget);

    await setze('Pegel überall mindestens', '');
    final y = await suche();
    await druecke(t, find.text('Übernehmen'));
    await t.pump(const Duration(milliseconds: 300));
    expect(a.ergebnis.z.volumen, closeTo(y.vorschlaege.first.leistung.volumen, .1));
    expect(a.ergebnis.z.volumen, lessThanOrEqualTo(250.01));
    expect(jsonEncode(a.entwurf['drv']), d);
    expect(jsonEncode(a.entwurf['env']), filter, reason: 'Endstufe, Raum und Filter bleiben');
    expect(t.takeException(), isNull);
    a.meldungWeg();
    await t.pump(const Duration(seconds: 5));
  });

  test('Schaltbild und 3D-Bild zeigen jede Bauform vollständig', () {
    for (final t in bauformen.keys) {
      final r = rein(neuerEntwurf('x', t, db.first.drv)), n = netz(r), b = Schaltbild(r), text = b.texte.join('|');
      for (final o in n.teile.whereType<Oeffnung>()) expect(text, contains(kernwort(o.name)), reason: t);
      expect('Kammer'.allMatches(text).length, greaterThanOrEqualTo(n.teile.whereType<Kammer>().length), reason: t);
      for (final (kasten, breite) in b.kaesten) expect(breite, lessThanOrEqualTo(kasten.width - 16), reason: t);
      final (k, _) = koerper(r);
      expect(k.where((x) => x.art == Koerperart.kanal).length, n.teile.whereType<Kanal>().where((x) => x.st.isNotEmpty).length, reason: t);
      expect(k.every((x) => x.profil.every((p) => p.$2 > 0 && p.$2.isFinite)), isTrue, reason: t);
    }
  });

  test('Maßtabelle trifft Anfang, Ende und Flächensprung', () {
    final d = neuerEntwurf('x', 'horn', db.first.drv);
    d['horn']['segs'][1]['von'] = 1200;
    final z = masstabelle(rein(d), 40, 5).split('\n');
    expect(z[1], startsWith('0,0\t450,0\t11,25'));
    expect(z.last, startsWith('240,0\t3600,0\t90,00'));
    expect(z.where((s) => s.startsWith('80,0\t')).map((s) => s.split('\t')[1]), ['900,0', '1200,0']);
  });
}
