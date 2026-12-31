/// Linke Spalte der Entwurfsseite: Regler, alle Werte, Filter.
library;

import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'modell.dart';
import 'zustand.dart';

String _bereich(String name, double lo, double hi) => '$name geht von ${knapp(lo, 3)} bis ${fmt(hi, 0)}.';
String? _pruefBereich(double v, double lo, double hi, String name) => v < lo || v > hi ? _bereich(name, lo, hi) : null;

/// Zeile: Kuerzel, Name, Feld.
class Zeile extends StatelessWidget {
  final String kurz, name;
  final Widget feld;
  final Widget? unter;
  final bool letzte;
  const Zeile(this.name, this.feld, {super.key, this.kurz = '', this.unter, this.letzte = false});
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: F.zart))),
        child: Row(children: [
          if (kurz.isNotEmpty) SizedBox(width: 42, child: Text(kurz, style: schrift(14, F.t1, fett))),
          if (kurz.isNotEmpty) const SizedBox(width: 4),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: schrift(13, F.t2, FontWeight.w400, 1.3)), ?unter])),
          const SizedBox(width: 8),
          feld,
        ]),
      );
}

double _feldbreite(BuildContext c, String einheit) => (schmal(c) ? 112 : 122) + (einheit.length > 5 ? 18 : 0);

Widget _zahl(BuildContext c, double v, String einheit, int nk, String name, String? Function(double) onWert, {String kurz = '', Widget? unter, String? id}) =>
    Zeile(name, Zahlenfeld(v, einheit, key: id == null ? null : ValueKey(id), name: name, nachkomma: nk, breite: _feldbreite(c, einheit), onWert: onWert), kurz: kurz, unter: unter);

/// Eingabe aus der Tabelle [werte].
Widget wertzeile(BuildContext c, App a, Wert w) {
  final d = a.entwurf, v = hole(d, w.pfad), src = (d['src'] as Map)[w.pfad] as String?;
  final herkunft = w.pfad.startsWith('drv.') && !(v == 0 && RegExp(r'leb|ke|rss|ams|dt$').hasMatch(w.pfad));
  return _zahl(c, v, w.einheit, w.stellen, w.name, (x) => setzeFeld(a, w, x),
      kurz: w.kurz,
      id: w.pfad,
      unter: !herkunft
          ? null
          : Taste(
              tipp: 'Herkunft ändern',
              name: '${w.name}, Herkunft: ${herkunftNamen[src ?? 'd']}, ändern',
              onTap: () => a.aendere('Herkunft geändert', (d) => d['src'][w.pfad] = herkunftFolge[(herkunftFolge.indexOf(src ?? 'd') + 1) % herkunftFolge.length], taste: 'src${w.pfad}'),
              bau: (_, _) => Text(herkunftNamen[src ?? 'd']!,
                  style: schrift(12, switch (src) { 's' => F.gelb, 'g' => F.gruen, 'e' => F.link, _ => F.t3 }).copyWith(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted)),
            ));
}

String? setzeFeld(App a, Wert w, double v) {
  final f = _pruefBereich(v, w.min, w.max, w.name);
  if (f != null) return f;
  final p = w.pfad, k = p.split('.').last, x = ganz.contains(k) || k == 'np' ? v.roundToDouble() : v, d = a.entwurf, b = block(d), n = segmente(d).length;
  if (k == 'tap' && x >= n) return 'Nach dem Treiber muss noch ein Abschnitt kommen. Möglich ist hier höchstens ${n - 1}.';
  if (p == 'th.tap1' && x >= hole(d, 'th.tap2')) return 'Vorn muss vor hinten liegen.';
  if (p == 'th.tap2' && (x <= hole(d, 'th.tap1') || x > n)) return 'Möglich ist hier ${fmt(hole(d, 'th.tap1') + 1, 0)} bis $n.';
  if (p == 'ch.ap' && x > 0 && !(zahl(b, 'vtc') > 0)) return 'Dieser Kanal braucht eine Vorkammer. Trag zuerst Vtc ein.';
  return a.aendere('${w.kurz.isEmpty ? w.name : w.kurz} ${knapp(x, 4)} ${w.einheit}'.trim(), (d) {
    if (p == 'ch.vtc' && x == 0) d['ch']['ap'] = 0;
    if (k == 'fr' && x > 0 && block(d).containsKey('fill')) block(d)['fill'] = 0;
    setzeWert(d, p, x);
    if (p.startsWith('drv.')) d['src'][p] = 'e';
  });
}

/// Auswahlzeile fuer [pfad].
Widget wahlzeile(BuildContext c, App a, String name, String pfad, List<(Object, String)> liste) {
  var w = lese(a.entwurf, pfad) as Object;
  if (w is num) w = glatt(w);
  return Zeile(
    name,
    Auswahl<Object>(w, liste, (v, t) {
      a.versuche('${name.split(' (').first}: $t', (d) {
        setzeWert(d, pfad, v);
        final q = RegExp(r'^env\.filter\.(hp|lp)\.art$').firstMatch(pfad)?[1];
        if (q == null) return;
        // Steilheit auf die naechste legen, die es bei dieser Art gibt
        final p = d['env']['filter'][q], l = filterArten[v]!.$2, n = p['n'] as num;
        if (!l.contains(n)) p['n'] = l.reduce((x, y) => (y - n).abs() < (x - n).abs() ? y : x);
      });
    }, name: name, breite: schmal(c) ? 138 : 160),
  );
}

// ---- Treiber
class Treiberkopf extends StatelessWidget {
  final String name, text;
  const Treiberkopf(this.name, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: const Zeichen('drv', farbe: F.blau, groesse: 20)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: schrift(14, F.t1, fett, 1.3)), Text(text, style: schrift(12.5, F.t3))])),
      ]);
}

Widget _treiberkopf(Json d) {
  final v = d['drv'], n = v['n'] as num;
  return Treiberkopf('${v['label']}', '${n > 1 ? '$n Stück, ${v['wiring']}' : '1 Stück'}, ${fmt(v['pe'], 0)} W');
}

Widget kennwertfelder(Json d) {
  final t = thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho'));
  return Raster([Wertfeld('Fs', fmt(t.fs, 0), 'Hz'), Wertfeld('Qts', fmt(t.qts, 2), ''), Wertfeld('Vas', fmt(t.vas, 0), 'L'), Wertfeld('Xmax', fmt(hole(d, 'drv.xmax'), 1), 'mm')], spalten: 4, abstand: 6);
}

Widget _wechseln(App a) => Knopf('Wechseln', symbol: 'swap', klein: true, name: 'Treiber wechseln', onTap: () => oeffneTreiberseite(a));
void oeffneTreiberseite(App a) => a.stelle(() {
      a.seite = 'drv';
      if (a.leer) return;
      final n = '${a.entwurf['drv']['label']}';
      final t = a.treiber.where((t) => n.endsWith(t.name)).firstOrNull;
      if (t != null) a.treiberwahl = t.id;
    });

// ---- Regler
class ReglerSpalte extends StatelessWidget {
  const ReglerSpalte({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.entwurf, t = d['type'] as String, l = regler[t]!;
    return _Spalte([
      Karte('Maße', [
        for (final (i, s) in l.indexed) _Reglerzeile(a, d, s, erste: i == 0, key: ValueKey(s.id)),
        Hinweis(erklaerung[t]!, rand: const EdgeInsets.only(top: 10, bottom: 12)),
      ]),
      Karte('Treiber', [const SizedBox(height: 12), _treiberkopf(d), const SizedBox(height: 12), kennwertfelder(d), const SizedBox(height: 12)], aktion: _wechseln(a)),
    ]);
  }
}

class _Reglerzeile extends StatelessWidget {
  final App a;
  final Json d;
  final Regler s;
  final bool erste;
  const _Reglerzeile(this.a, this.d, this.s, {super.key, required this.erste});
  String _text(double v) => '${s.name} ${knapp(v)} ${s.einheit}';
  @override
  Widget build(BuildContext context) {
    final v = s.wert(d);
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: F.zart))),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(s.name, style: schrift(14, F.t1, mittel))),
          Zahlenfeld(v, s.einheit, name: s.name, nachkomma: 1, breite: 58.0 + 40 + (s.einheit.length > 2 ? 6 : 0), onWert: (x) => _pruefBereich(x, s.min / 4, s.max * 4, s.name) ?? a.aendere(_text(x), (d) => s.setze(d, x))),
        ]),
        const SizedBox(height: 2),
        Schieber(v, min: s.min, max: s.max, schritt: s.schritt, name: s.name, einheit: s.einheit, onWert: (x) => a.versuche(_text(x), (d) => s.setze(d, x), taste: s.id)),
      ]),
    );
  }
}

class _Spalte extends StatelessWidget {
  final List<Widget> kinder;
  const _Spalte(this.kinder);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, k) in kinder.indexed) ...[if (i > 0) const SizedBox(height: 12), k]]);
}

// ---- Alle Werte
const _rk = [('Rückkammer', ['vrc', 'lrc']), ('Dämmung der Rückkammer', ['fr', 'tal', 'fill'])];
const _port = ('Port', ['np', 'd', 'lp', 'ek', 'ql']);

/// Jede Funktion bekommt ihr eigenes Feld.
const _karten = <String, List<(String, List<String>)>>{
  'closed': [('Gehäuse', ['vb', 'lrc']), ('Dämmung', ['fr', 'tal', 'fill'])],
  'br': [('Gehäuse', ['vb']), ('Dämmung', ['fill']), _port],
  'bp': [('Kammern', ['vr', 'vf']), ('Dämmung der hinteren Kammer', ['fr', 'fill']), _port],
  'tl': [],
  'th': [('Sitz des Treibers', ['tap1', 'tap2'])],
  'pm': [('Gehäuse', ['vb']), ('Dämmung', ['fill']), ('Passivmembran', ['np', 'sp', 'mmp', 'mz', 'cmp', 'rmp'])],
  'horn': [..._rk, ('Port der Rückkammer', ['pa', 'pl', 'pq']), ('Vorkammer', ['vtc', 'atc']), ('Mündung', ['zu'])],
  'od': [('Sitz des Treibers', ['tap']), ..._rk, ('Mündung', ['zu'])],
  'ch': [('Sitz des Treibers', ['tap']), ('Vorkammer', ['vtc', 'atc', 'ap', 'lp']), ('Kammer hinten', ['vrc'])],
  'ph': [('Hinterer Weg', ['art', 's6', 'l5', 's8', 'l6', 's9', 'l7'])],
  'pf': [('Kammer hinten', ['vc']), ('Kurzer Weg', ['ls', 'ss']), ('Langer Weg', ['ll', 'sl']), ('Mündung', ['sm', 'le'])],
};
List<(String, List<String>)> _familienkarten(String t) {
  final k = [for (final w in werte[t]!) w.pfad.split('.').last];
  return [
    ('Kammern', [for (final x in k) if (x.startsWith('v')) x]),
    for (final x in k) if (x.startsWith('a')) ('Kanal ${x.substring(1)}', [x, 'l${x.substring(1)}']),
    ('Undichtigkeit', const ['ql']),
  ];
}

class AlleWerte extends StatelessWidget {
  const AlleWerte({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.entwurf, t = d['type'] as String, b = block(d), drv = d['drv'] as Json, env = d['env'] as Json;
    List<Widget> alle(String k) => [for (final w in werte[k]!) wertzeile(context, a, w)];
    Widget wahl(String n, String p, List<(Object, String)> l) => wahlzeile(context, a, n, p, l);
    Widget ort(String k) => wertzeile(context, a, werte['ort']!.firstWhere((w) => w.pfad == 'env.$k'));
    final rest = {for (final w in werte[t]!) w.pfad.split('.').last};

    Widget karte(String titel, List<String> l) {
      final fb = l.contains('d') ? abstimmung(rein(d)) : null;
      return Karte(titel, [
        if (l.contains('art')) wahl('Paraflex-Art', 'ph.art', const [(1, 'PH1'), (2, 'PH2'), (3, 'PH3'), (4, 'PH4')]),
        for (final k in l)
          if (rest.remove(k)) wertzeile(context, a, werte[t]!.firstWhere((w) => w.pfad == '$t.$k')),
        if (l.contains('zu')) wahl('Ende des Horns', '$t.zu', const [(0, 'offen'), (1, 'geschlossen')]),
        if (l.contains('fill'))
          if (zahl(b, 'fr') > 0)
            Hinweis(zahl(b, 'tal') > 0 ? 'Der Dämmstoff liegt als Schicht an der Rückwand der Kammer.${zahl(b, 'lrc') > 0 ? '' : ' Ohne Tiefe ist die Kammer als Würfel angenommen.'}' : 'Die Kammer ist ganz mit diesem Dämmstoff gefüllt.')
          else if (zahl(b, 'lrc') > 0)
            const Hinweis('Bei einer Kammer mit Tiefe zählt nur der Strömungswiderstand.')
          else
            wahl('Dämmung, grob geschätzt', '$t.fill', [for (final e in daemmStufen.entries) (e.key, e.value)]),
        if (fb != null) _zahl(context, fb, 'Hz', 1, 'Abstimmung, stellt die Portlänge', (v) => _stimme(a, v), kurz: 'fb', id: 'fb'),
      ]);
    }

    final karten = [for (final (n, l) in _karten[t] ?? _familienkarten(t)) if (l.isNotEmpty) karte(n, l)];
    final namen = a.rechner.kurven(d, (20, 1000)).mehr!.namen;
    final genau = ['leb', 'ke', 'rss'].any((k) => zahl(drv, k) > 0);
    return _Spalte([
      if (b['segs'] != null) Abschnitte(a, 'segs'),
      if (b['segs2'] != null) Abschnitte(a, 'segs2'),
      ...karten,
      Karte('Treiber', [const SizedBox(height: 12), _treiberkopf(d), const SizedBox(height: 6), ...alle('drv'), const SizedBox(height: 12), kennwertfelder(d), const SizedBox(height: 14)], aktion: _wechseln(a)),
      Karte('Mehrere Treiber', [
        _zahl(context, hole(d, 'drv.n'), '', 0, 'Anzahl Treiber', (v) => _pruefBereich(v, 1, 16, 'Anzahl') ?? a.aendere('Anzahl Treiber: ${v.round()}', (d) => d['drv']['n'] = v.round()), kurz: 'n', id: 'drv.n'),
        wahl('Verschaltung', 'drv.wiring', const [('parallel', 'parallel'), ('seriell', 'seriell')]),
        wahl('Isobarisch, zwei Treiber hintereinander', 'drv.iso', const [(0, 'nein'), (1, 'ja, parallel'), (2, 'ja, in Reihe')]),
      ]),
      Karte('Genauere Schwingspule', [
        ...alle('drv2'),
        wahl('Spule mit Verlusten', 'drv.vl', const [(0, 'nein'), (1, 'ja, wie Hornresp')]),
        if (zahl(drv, 'vl') > 0 && genau) const Hinweis('Die Verluste wirken nur bei der einfachen Spule. Setz dafür Leb, Ke und Rss auf 0.', rand: EdgeInsets.only(top: 10)),
        const Hinweis('Alles 0 rechnet mit der einfachen Spule. Manche Hersteller nennen diese Werte im Datenblatt (Leb, Le, Ke, Rss).'),
      ]),
      Karte('Aufstellung', [
        wahl('Abstrahlung in', 'env.ang', const [(4, 'freien Raum'), (2, 'Halbraum (Boden)'), (1, 'Viertelraum (Wand)'), (.5, 'Achtelraum (Ecke)')]),
        ort('boxen'),
        if (zahl(env, 'boxen') > 1) Hinweis('Impedanz, Strom und Leistung gelten für alle ${fmt(env['boxen'], 0)} Boxen parallel. Kabelwiderstand und Weiche hat jede Box selbst.'),
      ]),
      if (namen.length > 1)
        Karte('Lage der Öffnungen', [
          if (namen.contains('Membran')) ort('weg'),
          ort('abst'),
          if (zahl(env, 'abst') > 0) const Hinweis('Mit Abstand zeigt der Pegel den Mittelwert über alle Richtungen, wie „Path“ in Hornresp.'),
        ]),
      Karte('Raum', [...alle('raum'), const Hinweis('Grobe Schätzung. Unter der tiefsten Raummode steigt der Pegel, bei dichten Wänden mit bis zu 12 dB je Oktave. Faustregel: 172 geteilt durch die längste Raumseite in Metern.')]),
      Karte('Luft', [...alle('luft'), const Hinweis('Hornresp rechnet ab Werk mit 344 m/s. Eingelesene Hornresp-Dateien bekommen diesen Wert.')]),
      Karte('Endstufe', [
        ...alle('env'),
        _zahl(context, zahl(env, 'u') * zahl(env, 'u') / 8, 'W', 2, 'Entspricht an 8 Ω', (v) {
          final u = (m.sqrt(v * 8) * 1000).roundToDouble() / 1000;
          return _pruefBereich(v, .0001, 20000, 'Leistung') ?? a.aendere('Spannung ${fmt(u, 2)} V', (d) => d['env']['u'] = u);
        }, kurz: 'P', id: 'watt'),
      ]),
      Karte('Grenzen der Endstufe', alle('amp')),
      Karte('Wärmegrenze des Treibers', [
        wahl('Rechenweise', 'env.wirk', const [(0, 'vorsichtig'), (1, 'wie Hornresp')]),
        ...alle('warm'),
        const Hinweis('Vorsichtig heißt: höchstens die Spannung, die an Re die Belastbarkeit Pe ergibt. „Wie Hornresp“ rechnet mit der wirklich aufgenommenen Leistung und zeigt oft mehr Pegel. Ohne eigene Angabe rechnet die Leistungskompression mit 200 K.'),
      ]),
    ]);
  }

  static String? _stimme(App a, double v) {
    if (!(v > 0)) return 'Die Abstimmung muss über 0 Hz liegen.';
    final l = portlaenge(rein(a.entwurf), v);
    if (!(l >= .5)) return 'So hoch geht es mit diesem Port nicht. Nimm einen größeren Durchmesser.';
    if (l > 300) return 'Dafür müsste der Port über 3 m lang sein. Nimm einen kleineren Durchmesser.';
    return a.aendere('Abstimmung ${fmt(v, 1)} Hz', (d) => block(d)['lp'] = (l * 10).round() / 10);
  }
}

/// Tabelle der Hornabschnitte. [liste] segs oder segs2.
class Abschnitte extends StatelessWidget {
  final App a;
  final String liste;
  const Abschnitte(this.a, this.liste, {super.key});

  static String _sitz(Json d) {
    final b = block(d), art = zahl(b, 'art').round();
    return switch (d['type']) {
      'th' => 'Der Treiber sitzt vorn nach Abschnitt ${b['tap1']}, hinten nach Abschnitt ${b['tap2']}.',
      'od' => 'Der Treiber sitzt nach Abschnitt ${b['tap']}, der Anfang ist geschlossen.',
      'ch' when zahl(b, 'tap') > 0 => 'Der Treiber sitzt nach Abschnitt ${b['tap']}, der Anfang ist geschlossen.',
      'ph' => art.isOdd ? 'Der Treiber sitzt nach Abschnitt 1, der hintere Weg kommt nach Abschnitt 3 dazu.' : 'Der Treiber sitzt nach Abschnitt 3, der hintere Weg kommt nach Abschnitt 1 dazu.',
      _ => '',
    };
  }

  String? _fl(double v) => _pruefBereich(v, 5, 30000, 'Fläche');

  @override
  Widget build(BuildContext context) {
    final d = a.entwurf, t = d['type'] as String, b = block(d), zwei = liste == 'segs2', an = zwei ? 'a5' : 'a0', l = segmente(d, liste), fest = t == 'ph', c = hole(d, 'env.c');
    final kleinste = zwei || !(t == 'th' || t == 'od') ? 1 : 2;
    dynamic seg(Json d, int i) => (block(d)[liste] as List)[i];
    Widget kopf(String s, [String e = '']) => Padding(padding: const EdgeInsets.fromLTRB(3, 2, 3, 4), child: Text.rich(TextSpan(text: s, children: [if (e.isNotEmpty) TextSpan(text: '\n$e', style: schrift(12, F.t3, FontWeight.w400, 1.25))]), style: schrift(12, F.t2, mittel, 1.25)));
    Widget reihe(List<(int, Widget)> z, {double hinten = 0}) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          for (final (f, w) in z) f == 0 ? SizedBox(width: 24, child: w) : Expanded(flex: f, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3), child: w)),
        ]);
    final anfang = <double>[];
    var A = zahl(b, an);
    for (final s in l) {
      anfang.add(zahl(s, 'von', A));
      A = zahl(s, 's');
    }
    Widget feld(double v, int nk, String name, String? Function(double) onWert, {String einheit = '', bool frei = true, Color? rand, Color? tf, double? leer}) =>
        Zahlenfeld(v, einheit, key: ValueKey('$t$liste$name'), name: name, nachkomma: nk, eng: true, an: frei, rand: rand, textfarbe: tf, leer: leer, onWert: onWert);

    return Karte(
      zwei ? 'Horn hinten' : switch (t) { 'tl' => 'Kanal', 'ch' => 'Horn vorn', _ => 'Horn' },
      [
        const SizedBox(height: 8),
        reihe([(20, kopf('Anfang', 'cm²')), (20, kopf('Ende', 'cm²')), (18, kopf('Länge', 'cm')), (32, kopf('Form')), if (!fest) (0, const SizedBox())]),
        for (final (i, s) in l.indexed)
          reihe([
            (
              20,
              i == 0
                  ? feld(zahl(b, an), 1, 'Anfangsfläche', (v) => _fl(v) ?? a.aendere('Anfang ${knapp(v)} cm²', (d) => block(d)[an] = glatt(v)))
                  : feld(anfang[i], 1, 'Anfangsfläche Abschnitt ${i + 1}', (v) {
                      final vor = zahl(l[i - 1], 's'), weg = (v - vor).abs() < .05;
                      return _fl(v) ?? a.aendere(weg ? 'Abschnitt ${i + 1} ohne Flächensprung' : 'Flächensprung vor Abschnitt ${i + 1}: ${knapp(v)} cm²', (d) => weg ? (seg(d, i) as Map).remove('von') : seg(d, i)['von'] = glatt(v));
                    }, leer: zahl(l[i - 1], 's'), rand: s['von'] != null ? F.gelb : F.zart, tf: s['von'] != null ? null : F.t3),
            ),
            (20, feld(zahl(s, 's'), 1, 'Endfläche Abschnitt ${i + 1}', (v) => _fl(v) ?? a.aendere('Fläche Abschnitt ${i + 1}: ${knapp(v)} cm²', (d) => seg(d, i)['s'] = glatt(v)))),
            (18, feld(zahl(s, 'l'), 1, 'Länge Abschnitt ${i + 1}', (v) => _pruefBereich(v, .5, 1000, 'Länge') ?? a.aendere('Länge Abschnitt ${i + 1}: ${knapp(v)} cm', (d) => seg(d, i)['l'] = glatt(v)))),
            (
              32,
              Auswahl<Object>(s['form'], [for (final e in formNamen.entries) (e.key, e.value)], (v, n) => a.versuche('Form Abschnitt ${i + 1}: $n', (d) => seg(d, i)['form'] = v), name: 'Form Abschnitt ${i + 1}', eng: true)
            ),
            if (!fest)
              (
                0,
                Taste(
                  name: 'Abschnitt ${i + 1} löschen',
                  tipp: 'Abschnitt löschen',
                  onTap: l.length <= kleinste ? null : () => a.versuche('Abschnitt ${i + 1} gelöscht', (d) => _loesche(d, i)),
                  bau: (_, ueber) => SizedBox(height: 28, child: Center(child: Zeichen('x', groesse: 15, farbe: l.length <= kleinste ? F.stark : ueber ? F.t1 : F.t2))),
                )
              ),
          ]),
        if (!zwei && _sitz(d).isNotEmpty) Hinweis(_sitz(d), rand: const EdgeInsets.only(top: 8)),
        Hinweis(zwei ? '' : 'Ein anderer Wert unter „Anfang“ ergibt einen Flächensprung.', rand: EdgeInsets.symmetric(vertical: zwei ? 0 : 8)),
        Aufklapp(a, 'gf$liste', 'Grenzfrequenz und Öffnungswinkel', [
          reihe([(9, kopf('Nr.')), (45, kopf('Grenzfrequenz', 'stellt die Länge')), (23, kopf('T', 'Hyperbel')), (23, kopf('Winkel', 'halb'))]),
          for (final (i, s) in l.indexed)
            reihe([
              (9, Text('${i + 1}', style: schrift(13, F.t2))),
              (
                45,
                switch (grenzF(anfang[i], s, c)) {
                  final f? => feld(f, 1, 'Grenzfrequenz Abschnitt ${i + 1}', (v) {
                      final x = v > 0 ? grenzL(anfang[i], s, v, c) : null;
                      if (x == null || x < .5 || x > 1000) return 'Damit würde der Abschnitt kürzer als 0,5 cm oder länger als 10 m.';
                      return a.aendere('Grenzfrequenz Abschnitt ${i + 1}: ${fmt(v, 1)} Hz', (d) => seg(d, i)['l'] = glatt((x * 10).round() / 10));
                    }, einheit: 'Hz'),
                  null => Text('nur Expo, Hyperbel', style: schrift(12.5, F.t3)),
                }
              ),
              (
                23,
                s['form'] == 'hyp'
                    ? feld(zahl(s, 't', .6), 2, 'Formwert T Abschnitt ${i + 1}', (v) => _pruefBereich(v, 0, 100, 'Formwert T') ?? a.aendere('Formwert T Abschnitt ${i + 1}: ${knapp(v, 2)}', (d) => seg(d, i)['t'] = glatt(v)))
                    : Text('–', textAlign: TextAlign.right, style: schrift(13, F.t3))
              ),
              (23, Text('${fmt(m.atan((m.sqrt(zahl(s, 's') / m.pi) - m.sqrt(anfang[i] / m.pi)) / zahl(s, 'l')) * 180 / m.pi, 1)}°', textAlign: TextAlign.right, style: schrift(13, F.t3))),
            ]),
          const Hinweis('T = 1 ist Expo, T = 0 eine Kettenlinie, etwa 0,6 bis 0,8 hält den unteren Bereich länger voll. Mit T und Hyperbel bildest du auch Kugelwellen- und Le-Cléac’h-Hörner nach, wenn du die Flächen der Wellenfront einträgst.'),
        ]),
        Aufklapp(a, 'fr$liste', 'Dämmstoff im Kanal', aktiv: l.any((s) => zahl(s, 'fr') > 0), [
          reihe([(12, kopf('Nr.')), (52, kopf('Widerstand', 'Pa s/m²')), (36, kopf('Gefüllt'))]),
          for (final (i, s) in l.indexed)
            reihe([
              (12, Text('${i + 1}', style: schrift(13, F.t2))),
              (
                52,
                feld(zahl(s, 'fr'), 0, 'Strömungswiderstand Abschnitt ${i + 1}', (v) => _pruefBereich(v, 0, 200000, 'Strömungswiderstand') ?? a.aendere('Dämmstoff Abschnitt ${i + 1}: ${fmt(v, 0)} Pa s/m²', (d) {
                      seg(d, i)['fr'] = glatt(v);
                      seg(d, i)['fa'] ??= 100;
                    }))
              ),
              (
                36,
                feld(zahl(s, 'fa', 100), 1, 'Gefüllter Anteil Abschnitt ${i + 1}', (v) => _pruefBereich(v, -100, 100, 'Anteil') ?? a.aendere('Gefüllt Abschnitt ${i + 1}: ${knapp(v)} %', (d) => seg(d, i)['fa'] = glatt(v)), einheit: '%', frei: zahl(s, 'fr') > 0)
              ),
            ]),
          const Hinweis('0 heißt leer. Ein negativer Anteil füllt vom Ende her. Den Strömungswiderstand nennt das Datenblatt des Dämmstoffs.'),
        ]),
      ],
      summe: 'Gesamt ${fmt(summeLaenge(d, liste), 0)} cm',
      aktion: fest
          ? null
          : Knopf('Abschnitt', symbol: 'plus', klein: true, name: 'Abschnitt hinzufügen', onTap: () {
              if (l.length >= 12) return a.sage('Ein Horn hat höchstens 12 Abschnitte.');
              a.versuche('Abschnitt hinzugefügt', (d) {
                final x = block(d)[liste] as List, e = x.last;
                x.add(<String, dynamic>{'s': m.min(30000, ((e['s'] as num) * 1.3).round()), 'l': 40, 'form': e['form']});
              });
            }),
    );
  }

  void _loesche(Json d, int i) {
    final b = block(d), l = b[liste] as List;
    l.removeAt(i);
    if (i < l.length && i == 0) (l[0] as Map).remove('von');
    if (liste != 'segs') return;
    if (d['type'] == 'th') {
      b['tap2'] = m.min((b['tap2'] as num).round(), l.length);
      b['tap1'] = m.min((b['tap1'] as num).round(), (b['tap2'] as int) - 1);
    } else if (b['tap'] != null) {
      b['tap'] = m.min((b['tap'] as num).round(), l.length - 1);
    }
  }
}

class Aufklapp extends StatelessWidget {
  final App a;
  final String id, titel;
  final bool aktiv;
  final List<Widget> kinder;
  const Aufklapp(this.a, this.id, this.titel, this.kinder, {super.key, this.aktiv = false});
  @override
  Widget build(BuildContext context) {
    final auf = a.offen[id] ?? aktiv;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(height: 1, color: F.linie),
      Taste(
        name: '$titel, ${auf ? 'zuklappen' : 'aufklappen'}',
        onTap: () => a.stelle(() => a.offen = {...a.offen, id: !auf}),
        bau: (_, ueber) => SizedBox(
          height: 42,
          child: Row(children: [
            RotatedBox(quarterTurns: auf ? 1 : 0, child: const Zeichen('chev', groesse: 15, farbe: F.t2)),
            const SizedBox(width: 7),
            Expanded(child: Text(titel, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(14, ueber ? F.link : F.t1, mittel))),
            if (aktiv) Text('aktiv', style: schrift(12, F.link)),
          ]),
        ),
      ),
      if (auf) ...kinder,
    ]);
  }
}

// ---- Filter
bool hatWeiche(Json d) => ((d['env']['passiv'] ?? const []) as List).any((p) => zahl(p, 'r') > 0 || zahl(p, 'l') > 0 || zahl(p, 'c') > 0);
bool _ist(Object? x) => x == true || x is num && x != 0;
bool filterAn(Json d) => _ist(d['env']['filter']['an']) && filterWirkt(d['env']['filter']) || hatWeiche(d);

class FilterSpalte extends StatelessWidget {
  const FilterSpalte({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.entwurf, f = d['env']['filter'] as Json, eq = f['eq'] as List, pa = d['env']['passiv'] as List, lt = f['lt'] as Json;
    final an = _ist(f['an']), ltAn = _ist(lt['an']);
    Widget feld(String name, String p, String einheit, int nk, double lo, double hi, [String kurz = '']) => _zahl(context, hole(d, p), einheit, nk, name, (v) {
          final n = name.split(',').first;
          if (RegExp(r'\.(hp|lp)\.f$').hasMatch(p) && v > 0 && v < 1) return 'Die Grenzfrequenz geht ab 1 Hz, 0 schaltet aus.';
          return _pruefBereich(v, lo, hi, n) ?? a.aendere('$n ${knapp(v, 3)} $einheit'.trim(), (d) => setzeWert(d, p, v), taste: 'ff$p');
        }, kurz: kurz, id: p);
    Widget wahl(String n, String p, List<(Object, String)> l) => wahlzeile(context, a, n, p, l);
    Widget schalter(bool an, String was, VoidCallback tun) => Knopf(an ? 'Eingeschaltet' : 'Einschalten', symbol: an ? 'ok' : 'plus', symbolfarbe: an ? F.gruen : null, klein: true, an: an, name: '$was ${an ? 'ausschalten' : 'einschalten'}', onTap: tun);
    Widget pass(String k, String t) {
      final p = f[k], q = 'env.filter.$k';
      return Karte(t, [
        feld('Grenzfrequenz, 0 = aus', '$q.f', 'Hz', 1, 0, 20000),
        wahl('Art', '$q.art', [for (final e in filterArten.entries) (e.key, deutsch(e.value.$1))]),
        if (p['art'] == 'q') feld('Güte Q', '$q.q', '', 2, .1, 20),
        wahl('Steilheit', '$q.n', [for (final o in filterArten[p['art']]!.$2) (o, '${o * 6} dB/Okt.')]),
      ]);
    }

    Widget band(String titel, VoidCallback weg, List<Widget> kinder) => Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.linie), borderRadius: rund(7)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: 42, child: Row(children: [Expanded(child: Text(titel, style: schrift(14, F.t1, fett))), Knopf('Entfernen', symbol: 'x', klein: true, name: '$titel entfernen', onTap: weg)])),
            const Divider(height: 1, color: F.linie),
            ...kinder,
          ]),
        );

    return _Spalte([
      Karte('Aktive Filter', [
        Hinweis(!an ? 'Ausgeschaltet. Die Einstellungen bleiben erhalten.' : filterWirkt(f) ? 'Alle Kurven und Kennwerte gelten mit Filter. Beim Maximalpegel zählt die Endstufe, dort ändert ein aktiver Filter nichts.' : 'Noch ist nichts eingestellt.', rand: const EdgeInsets.symmetric(vertical: 12)),
      ], aktion: schalter(an, 'Aktive Filter', () => a.versuche('Aktive Filter ${an ? 'aus' : 'ein'}', (d) => d['env']['filter']['an'] = an ? 0 : 1))),
      pass('hp', 'Hochpass'),
      pass('lp', 'Tiefpass'),
      Karte('Equalizer', [
        const SizedBox(height: 6),
        if (eq.isEmpty) const Hinweis('Bis zu 10 Bänder.', rand: EdgeInsets.only(top: 4, bottom: 6)),
        for (final (i, _) in eq.indexed)
          band('Band ${i + 1}', () => a.versuche('Equalizer: Band ${i + 1} entfernt', (d) => (d['env']['filter']['eq'] as List).removeAt(i)), [
            wahl('Form', 'env.filter.eq.$i.art', const [('glocke', 'Glocke'), ('tief', 'Tiefen'), ('hoch', 'Höhen')]),
            feld('Frequenz', 'env.filter.eq.$i.f', 'Hz', 1, 5, 20000),
            feld('Anhebung', 'env.filter.eq.$i.g', 'dB', 1, -30, 30),
            feld('Güte Q', 'env.filter.eq.$i.q', '', 2, .1, 30),
          ]),
        const SizedBox(height: 6),
      ], aktion: eq.length >= 10 ? null : Knopf('Band', symbol: 'plus', klein: true, name: 'Band hinzufügen', onTap: () => a.versuche('Equalizer: Band hinzugefügt', (d) => (d['env']['filter']['eq'] as List).add(<String, dynamic>{'art': 'glocke', 'f': 80, 'g': 0, 'q': 1})))),
      Karte('Linkwitz-Transformation', ltAn
          ? [
              feld('Box jetzt, Frequenz', 'env.filter.lt.f0', 'Hz', 1, 5, 500, 'f0'),
              feld('Box jetzt, Güte', 'env.filter.lt.q0', '', 2, .1, 5, 'Q0'),
              feld('Ziel, Frequenz', 'env.filter.lt.fp', 'Hz', 1, 5, 500, 'fp'),
              feld('Ziel, Güte', 'env.filter.lt.qp', '', 2, .1, 5, 'Qp'),
              const Hinweis('Nur für geschlossene Boxen gedacht. Braucht unten viel Hub und Leistung.'),
            ]
          : const [Hinweis('Zieht eine geschlossene Box elektrisch tiefer.')], aktion: schalter(ltAn, 'Linkwitz-Transformation', () => a.versuche('Linkwitz-Transformation ${ltAn ? 'aus' : 'ein'}', (d) {
                final l = d['env']['filter']['lt'] as Json;
                l['an'] = ltAn ? 0 : 1;
                if (ltAn || d['type'] != 'closed') return;
                final t = thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho')), k = m.sqrt(1 + t.vas * hole(d, 'drv.n') / hole(d, 'closed.vb'));
                l['f0'] = double.parse((t.fs * k).toStringAsFixed(1));
                l['q0'] = double.parse((t.qts * k).toStringAsFixed(2));
                l['fp'] = (t.fs * k * .7).round();
                l['qp'] = .71;
              }))),
      Karte('Verstärkung', [feld('Pegel anheben', 'env.filter.gain', 'dB', 1, -40, 40)]),
      Karte('Passive Weiche', [
        const SizedBox(height: 6),
        if (pa.isEmpty) const Hinweis('Spulen, Kondensatoren und Widerstände zwischen Endstufe und Box.', rand: EdgeInsets.only(top: 4, bottom: 6)),
        for (final (i, e) in pa.indexed)
          band('Bauteil ${i + 1}', () => a.versuche('Weiche: Bauteil ${i + 1} entfernt', (d) => (d['env']['passiv'] as List).removeAt(i)), [
            wahl('Lage', 'env.passiv.$i.wo', const [('s', 'in Reihe zur Box'), ('p', 'parallel zur Box')]),
            feld('Spule, 0 = keine', 'env.passiv.$i.l', 'mH', 3, 0, 1000, 'L'),
            feld('Kondensator, 0 = keiner', 'env.passiv.$i.c', 'µF', 2, 0, 100000, 'C'),
            feld('Widerstand, 0 = keiner', 'env.passiv.$i.r', 'Ω', 2, 0, 100000, 'R'),
            if (['r', 'l', 'c'].where((k) => zahl(e, k) > 0).length > 1) wahl('Untereinander', 'env.passiv.$i.innen', const [('r', 'in Reihe'), ('p', 'parallel')]),
          ]),
        if (pa.isNotEmpty) const Hinweis('Reihenfolge von der Endstufe zur Box. Die Impedanzkurve zeigt Weiche und Box zusammen.', rand: EdgeInsets.only(top: 4, bottom: 6)),
        const SizedBox(height: 6),
      ], aktion: pa.length >= 8 ? null : Knopf('Bauteil', symbol: 'plus', klein: true, name: 'Bauteil hinzufügen', onTap: () => a.versuche('Weiche: Bauteil hinzugefügt', (d) => (d['env']['passiv'] as List).add(<String, dynamic>{'wo': 's', 'innen': 'r', 'l': 0, 'c': 0, 'r': 0})))),
    ]);
  }
}
