/// Linke Spalte der Entwurfsseite: Regler, alle Werte, Filter.
library;

import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'modell.dart';
import 'treibervergleich.dart';
import 'zustand.dart';

String _bereich(String name, double lo, double hi) => tr('{0} geht von {1} bis {2}.', [name, knapp(lo, 3), fmt(hi, 0)]);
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
  return _zahl(c, v, w.einheit, w.stellen, tr(w.name), (x) => setzeFeld(a, w, x),
      kurz: w.kurz,
      id: w.pfad,
      unter: !herkunft
          ? null
          : Taste(
              tipp: tr('Herkunft ändern'),
              name: tr('{0}, Herkunft: {1}, ändern', [tr(w.name), tr(herkunftNamen[src ?? 'd']!)]),
              onTap: () => a.aendere(tr('Herkunft geändert'), (d) => d['src'][w.pfad] = herkunftFolge[(herkunftFolge.indexOf(src ?? 'd') + 1) % herkunftFolge.length], taste: 'src${w.pfad}'),
              bau: (_, _) => Text(tr(herkunftNamen[src ?? 'd']!),
                  style: schrift(12, switch (src) { 's' => F.gelb, 'g' => F.gruen, 'e' => F.link, _ => F.t3 }).copyWith(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted)),
            ));
}

String? setzeFeld(App a, Wert w, double v) {
  final f = _pruefBereich(v, w.min, w.max, tr(w.name));
  if (f != null) return f;
  final p = w.pfad, k = p.split('.').last, x = ganz.contains(k) || k == 'np' ? v.roundToDouble() : v, d = a.entwurf, b = block(d), n = segmente(d).length;
  if (k == 'tap' && x >= n) return tr('Nach dem Treiber muss noch ein Abschnitt kommen. Möglich ist hier höchstens {0}.', [n - 1]);
  if (p == 'th.tap1' && x >= hole(d, 'th.tap2')) return tr('Vorn muss vor hinten liegen.');
  if (p == 'th.tap2' && (x <= hole(d, 'th.tap1') || x > n)) return tr('Möglich ist hier {0} bis {1}.', [fmt(hole(d, 'th.tap1') + 1, 0), n]);
  if (p == 'ch.ap' && x > 0 && !(zahl(b, 'vtc') > 0)) return tr('Dieser Kanal braucht eine Vorkammer. Trag zuerst Vtc ein.');
  return a.aendere('${w.kurz.isEmpty ? tr(w.name) : w.kurz} ${knapp(x, 4)} ${w.einheit}'.trim(), (d) {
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

bool _hatPort(String t) => t == 'br' || t == 'bp';

/// Runder oder eckiger Port. Beim Wechsel bleibt die Flaeche, also auch die Abstimmung.
Widget _portform(BuildContext c, App a) {
  final eckig = portEckig(block(a.entwurf));
  return Zeile(
    tr('Form des Ports'),
    Auswahl<Object>(eckig ? 1 : 0, [(0, tr('rund')), (1, tr('eckig (Schlitz)'))], (v, t) {
      if ((v == 1) == eckig) return;
      a.versuche('${tr('Form des Ports')}: $t', (d) => setzePortform(block(d), v == 1));
    }, name: tr('Form des Ports'), breite: schmal(c) ? 138 : 160),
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
  return Treiberkopf('${v['label']}', '${n > 1 ? tr('{0} Stück, {1}', [n, tr('${v['wiring']}')]) : tr('1 Stück')}, ${fmt(v['pe'], 0)} W');
}

Widget kennwertfelder(Json d) {
  final t = thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho'));
  return Raster([Wertfeld('Fs', fmt(t.fs, 0), 'Hz'), Wertfeld('Qts', fmt(t.qts, 2), ''), Wertfeld('Vas', fmt(t.vas, 0), 'L'), Wertfeld('Xmax', fmt(hole(d, 'drv.xmax'), 1), 'mm')], spalten: 4, abstand: 6);
}

/// Gibt es Favoriten, stehen sie gleich zur Wahl, darunter der Weg zur ganzen Liste.
Widget _wechseln(App a) => Builder(
      builder: (c) => Knopf(tr('Wechseln'), symbol: schmal(c) ? null : 'swap', klein: true, pfeil: a.favoritenliste.isNotEmpty && !schmal(c), name: tr('Treiber wechseln'), onTap: () {
        final l = a.favoritenliste, jetzt = a.entwurf['drv']['label'];
        if (l.isEmpty) return oeffneTreiberseite(a);
        zeigeMenue(c, (zu) => [
              for (final t in l)
                Menuepunkt(treiberzeile(t), symbol: 'stern', voll: F.gelb, gewaehlt: t.drv['label'] == jetzt, onTap: () {
                  zu();
                  a.setzeTreiber(t);
                }),
              const Divider(height: 9, color: F.linie),
              Menuepunkt(tr('Alle Treiber ansehen'), symbol: 'drv', onTap: () {
                zu();
                oeffneTreiberseite(a);
              }),
            ], mindestens: 260);
      }),
    );
/// Weitere Treiber im selben Gehaeuse ansehen. Die Stueckzahl in der Box steht bei "Alle Werte".
Widget _vergleichen(App a) => Builder(
      builder: (c) => Knopf(tr('Vergleichen'), symbol: schmal(c) ? null : 'plus', klein: true, name: tr('Treiber zum Vergleich hinzufügen'), tipp: tr('Treiber zum Vergleich hinzufügen'), onTap: () => zeigeMenue(c, (zu) => vergleichsmenue(a, zu, () => oeffneTreiberseite(a)), mindestens: 260)),
    );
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
    final a = App.von(context), d = a.entwurf, t = d['type'] as String, l = reglerFuer(d);
    return _Spalte([
      Karte(tr('Maße'), [
        if (_hatPort(t)) _portform(context, a),
        for (final (i, s) in l.indexed) _Reglerzeile(a, d, s, erste: i == 0, key: ValueKey(s.id)),
        Hinweis(tr(erklaerung[t]!), rand: const EdgeInsets.only(top: 10, bottom: 12)),
      ]),
      Karte(tr('Treiber'), [const SizedBox(height: 12), _treiberkopf(d), const SizedBox(height: 12), kennwertfelder(d), const SizedBox(height: 12), Vergleichsliste(a)], aktion: Row(mainAxisSize: MainAxisSize.min, children: [_wechseln(a), const SizedBox(width: 6), _vergleichen(a)])),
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
const _port = ('Port', ['np', 'd', 'pb', 'ph', 'lp', 'ek', 'ql']);

/// Jede Funktion bekommt ihr eigenes Feld. Titel deutsch, uebersetzt beim Anzeigen.
const wertekarten = <String, List<(String, List<String>)>>{
  'closed': [('Gehäuse', ['vb', 'lrc']), ('Dämmung', ['fr', 'tal', 'fill'])],
  'br': [('Gehäuse', ['vb']), ('Dämmung', ['fill']), _port],
  'bp': [('Kammern', ['vr', 'vf']), ('Dämmung der hinteren Kammer', ['fr', 'fill']), _port],
  'tl': [],
  'th': [('Sitz des Treibers', ['tap1', 'tap2'])],
  'pm': [('Gehäuse', ['vb']), ('Dämmung', ['fill']), ('Passivmembran', ['np', 'sp', 'mmp', 'mz', 'cmp', 'rmp'])],
  'horn': [..._rk, ('Port der Rückkammer', ['pa', 'pl', 'pq']), ('Vorkammer', ['vtc', 'atc']), ('Mündung', ['zu'])],
  'od': [('Sitz des Treibers', ['tap']), ..._rk, ('Mündung', ['zu'])],
  'ch': [('Sitz des Treibers', ['tap']), ('Vorkammer', ['vtc', 'atc', 'ap', 'lp']), ('Kammer hinten', ['vrc'])],
  'ph': [('Hinterer Weg', ['art', 's6', 'l5', 's8', 'l6', 's9', 'l7']), ('Dämmung des hinteren Wegs', ['fr5', 'fr6', 'fr7'])],
  'pf': [('Kammer vor der Membran', ['vc']), ('Kurzer Weg', ['ls', 'ss']), ('Langer Weg', ['ll', 'sl']), ('Mündung', ['sm', 'le'])],
};
List<(String, List<String>)> _familienkarten(String t) {
  final k = [for (final w in werte[t]!) w.pfad.split('.').last];
  return [
    (tr('Kammern'), [for (final x in k) if (x.startsWith('v')) x]),
    for (final x in k) if (x.startsWith('a')) (tr('Kanal {0}', [x.substring(1)]), [x, 'l${x.substring(1)}']),
    (tr('Undichtigkeit'), const ['ql']),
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
    final versteckt = !_hatPort(t) ? const <String>{} : portEckig(b) ? const {'d'} : const {'pb', 'ph'};

    Widget karte(String titel, List<String> l) {
      final fb = l.contains('d') ? abstimmung(rein(d)) : null;
      return Karte(titel, [
        if (l.contains('art')) wahl(tr('Paraflex-Art'), 'ph.art', const [(1, 'PH1'), (2, 'PH2'), (3, 'PH3'), (4, 'PH4')]),
        if (l.contains('d')) _portform(context, a),
        for (final k in l)
          if (rest.remove(k) && !versteckt.contains(k)) wertzeile(context, a, werte[t]!.firstWhere((w) => w.pfad == '$t.$k')),
        if (l.contains('art'))
          for (final (k, n) in [('f6', tr('Form der Abschnitte 5 und 6')), ('f7', tr('Form von Abschnitt 7'))])
            wahl(n, 'ph.$k', [for (final (i, f) in phFormen.indexed) (i, tr(formNamen[f]!))]),
        if (l.contains('zu')) wahl(tr('Ende des Horns'), '$t.zu', [(0, tr('offen')), (1, tr('geschlossen'))]),
        if (l.contains('fill'))
          if (zahl(b, 'fr') > 0)
            Hinweis(zahl(b, 'tal') > 0 ? tr('Der Dämmstoff liegt als Schicht an der Rückwand der Kammer.') + (zahl(b, 'lrc') > 0 ? '' : ' ${tr('Ohne Tiefe ist die Kammer als Würfel angenommen.')}') : tr('Die Kammer ist ganz mit diesem Dämmstoff gefüllt.'))
          else if (zahl(b, 'lrc') > 0)
            Hinweis(tr('Bei einer Kammer mit Tiefe zählt nur der Strömungswiderstand.'))
          else
            wahl(tr('Dämmung, grob geschätzt'), '$t.fill', [for (final e in daemmStufen.entries) (e.key, tr(e.value))]),
        if (fb != null) _zahl(context, fb, 'Hz', 1, tr('Abstimmung, stellt die Portlänge'), (v) => _stimme(a, v), kurz: 'fb', id: 'fb'),
      ]);
    }

    final karten = [for (final (n, l) in wertekarten[t]?.map((k) => (tr(k.$1), k.$2)) ?? _familienkarten(t)) if (l.isNotEmpty) karte(n, l)];
    final namen = a.rechner.kurven(d, (20, 1000)).mehr!.namen;
    final genau = ['leb', 'ke', 'rss'].any((k) => zahl(drv, k) > 0);
    return _Spalte([
      if (b['segs'] != null) Abschnitte(a, 'segs'),
      if (b['segs2'] != null) Abschnitte(a, 'segs2'),
      ...karten,
      Karte(tr('Treiber'), [const SizedBox(height: 12), _treiberkopf(d), const SizedBox(height: 6), ...alle('drv'), const SizedBox(height: 12), kennwertfelder(d), const SizedBox(height: 14), Vergleichsliste(a)], aktion: Row(mainAxisSize: MainAxisSize.min, children: [_wechseln(a), const SizedBox(width: 6), _vergleichen(a)])),
      Karte(tr('Mehrere Treiber'), [
        _zahl(context, hole(d, 'drv.n'), '', 0, tr('Anzahl Treiber'), (v) => _pruefBereich(v, 1, 16, tr('Anzahl')) ?? a.aendere(tr('Anzahl Treiber: {0}', [v.round()]), (d) => d['drv']['n'] = v.round()), kurz: 'n', id: 'drv.n'),
        wahl(tr('Verschaltung'), 'drv.wiring', [('parallel', tr('parallel')), ('seriell', tr('seriell'))]),
        wahl(tr('Isobarisch, zwei Treiber hintereinander'), 'drv.iso', [(0, tr('nein')), (1, tr('ja, parallel')), (2, tr('ja, in Reihe'))]),
      ]),
      Karte(tr('Genauere Schwingspule'), [
        ...alle('drv2'),
        wahl(tr('Spule mit Verlusten'), 'drv.vl', [(0, tr('nein')), (1, tr('ja, wie Hornresp'))]),
        if (zahl(drv, 'vl') > 0 && genau) Hinweis(tr('Die Verluste wirken nur bei der einfachen Spule. Setz dafür Leb, Ke und Rss auf 0.'), rand: EdgeInsets.only(top: 10)),
        Hinweis(tr('Alles 0 rechnet mit der einfachen Spule. Manche Hersteller nennen diese Werte im Datenblatt (Leb, Le, Ke, Rss).')),
      ]),
      Karte(tr('Aufstellung'), [
        wahl(tr('Abstrahlung in'), 'env.ang', [(4, tr('freien Raum')), (2, tr('Halbraum (Boden)')), (1, tr('Viertelraum (Wand)')), (.5, tr('Achtelraum (Ecke)'))]),
        ort('boxen'),
        if (zahl(env, 'boxen') > 1) Hinweis(tr('Impedanz, Strom und Leistung gelten für alle {0} Boxen parallel. Kabelwiderstand und Weiche hat jede Box selbst.', [fmt(env['boxen'], 0)])),
      ]),
      if (namen.length > 1)
        Karte(tr('Lage der Öffnungen'), [
          if (namen.contains('Membran')) ort('weg'),
          ort('abst'),
          if (zahl(env, 'abst') > 0) Hinweis(tr('Mit Abstand zeigt der Pegel den Mittelwert über alle Richtungen, wie „Path“ in Hornresp.')),
        ]),
      Karte(tr('Raum'), [...alle('raum'), Hinweis(tr('Grobe Schätzung. Unter der tiefsten Raummode steigt der Pegel, bei dichten Wänden mit bis zu 12 dB je Oktave. Faustregel: 172 geteilt durch die längste Raumseite in Metern.'))]),
      Karte(tr('Luft'), [...alle('luft'), Hinweis(tr('Hornresp rechnet ab Werk mit 344 m/s. Eingelesene Hornresp-Dateien bekommen diesen Wert.'))]),
      Karte(tr('Endstufe'), [
        ...alle('env'),
        _zahl(context, zahl(env, 'u') * zahl(env, 'u') / 8, 'W', 2, tr('Entspricht an 8 Ω'), (v) {
          final u = (m.sqrt(v * 8) * 1000).roundToDouble() / 1000;
          return _pruefBereich(v, .0001, 20000, tr('Leistung')) ?? a.aendere(tr('Spannung {0} V', [fmt(u, 2)]), (d) => d['env']['u'] = u);
        }, kurz: 'P', id: 'watt'),
      ]),
      Karte(tr('Grenzen der Endstufe'), alle('amp')),
      Karte(tr('Wärmegrenze des Treibers'), [
        wahl(tr('Rechenweise'), 'env.wirk', [(0, tr('vorsichtig')), (1, tr('wie Hornresp'))]),
        ...alle('warm'),
        Hinweis(tr('Vorsichtig heißt: höchstens die Spannung, die an Re die Belastbarkeit Pe ergibt. „Wie Hornresp“ rechnet mit der wirklich aufgenommenen Leistung und zeigt oft mehr Pegel. Ohne eigene Angabe rechnet die Leistungskompression mit 200 K.')),
      ]),
    ]);
  }

  static String? _stimme(App a, double v) {
    if (!(v > 0)) return tr('Die Abstimmung muss über 0 Hz liegen.');
    final l = portlaenge(rein(a.entwurf), v);
    if (!(l >= .5)) return tr('So hoch geht es mit diesem Port nicht. Nimm einen größeren Port.');
    if (l > 300) return tr('Dafür müsste der Port über 3 m lang sein. Nimm einen kleineren Port.');
    return a.aendere(tr('Abstimmung {0} Hz', [fmt(v, 1)]), (d) => block(d)['lp'] = (l * 10).round() / 10);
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
      'th' => tr('Der Treiber sitzt vorn nach Abschnitt {0}, hinten nach Abschnitt {1}.', [b['tap1'], b['tap2']]),
      'od' => tr('Der Treiber sitzt nach Abschnitt {0}, der Anfang ist geschlossen.', [b['tap']]),
      'ch' when zahl(b, 'tap') > 0 => tr('Der Treiber sitzt nach Abschnitt {0}, der Anfang ist geschlossen.', [b['tap']]),
      'ph' => switch (art) {
          1 => tr('Der Treiber sitzt zwischen dem Horn nach Abschnitt 1 und der Kammer (Abschnitt 5). Abschnitt 6 und 7 führen von dort hinter Abschnitt 3 ins Horn.'),
          2 => tr('Der Treiber sitzt zwischen dem Horn nach Abschnitt 3 und der Kammer (Abschnitt 5). Abschnitt 6 und 7 führen von dort hinter Abschnitt 1 ins Horn.'),
          3 => tr('Der Treiber sitzt zwischen der Kammer (Abschnitt 5) und Abschnitt 7, der hinter Abschnitt 1 ins Horn führt. Abschnitt 6 führt von der Kammer hinter Abschnitt 3 ins Horn.'),
          _ => tr('Der Treiber sitzt zwischen dem Horn nach Abschnitt 3 und Abschnitt 7, der zur Kammer (Abschnitt 5) führt. Abschnitt 6 führt von der Kammer hinter Abschnitt 1 ins Horn.'),
        },
      _ => '',
    };
  }

  String? _fl(double v) => _pruefBereich(v, 5, 30000, tr('Fläche'));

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
      zwei ? tr('Horn hinten') : switch (t) { 'tl' => tr('Kanal'), 'ch' => tr('Horn vorn'), _ => tr('Horn') },
      [
        const SizedBox(height: 8),
        reihe([(20, kopf(tr('Anfang'), 'cm²')), (20, kopf(tr('Ende'), 'cm²')), (18, kopf(tr('Länge'), 'cm')), (32, kopf(tr('Form'))), if (!fest) (0, const SizedBox())]),
        for (final (i, s) in l.indexed)
          reihe([
            (
              20,
              i == 0
                  ? feld(zahl(b, an), 1, tr('Anfangsfläche'), (v) => _fl(v) ?? a.aendere(tr('Anfang {0} cm²', [knapp(v)]), (d) => block(d)[an] = glatt(v)))
                  : feld(anfang[i], 1, tr('Anfangsfläche Abschnitt {0}', [i + 1]), (v) {
                      final vor = zahl(l[i - 1], 's'), weg = (v - vor).abs() < .05;
                      return _fl(v) ?? a.aendere(weg ? tr('Abschnitt {0} ohne Flächensprung', [i + 1]) : tr('Flächensprung vor Abschnitt {0}: {1} cm²', [i + 1, knapp(v)]), (d) => weg ? (seg(d, i) as Map).remove('von') : seg(d, i)['von'] = glatt(v));
                    }, leer: zahl(l[i - 1], 's'), rand: s['von'] != null ? F.gelb : F.zart, tf: s['von'] != null ? null : F.t3),
            ),
            (20, feld(zahl(s, 's'), 1, tr('Endfläche Abschnitt {0}', [i + 1]), (v) => _fl(v) ?? a.aendere(tr('Fläche Abschnitt {0}: {1} cm²', [i + 1, knapp(v)]), (d) => seg(d, i)['s'] = glatt(v)))),
            (18, feld(zahl(s, 'l'), 1, tr('Länge Abschnitt {0}', [i + 1]), (v) => _pruefBereich(v, .5, 1000, tr('Länge')) ?? a.aendere(tr('Länge Abschnitt {0}: {1} cm', [i + 1, knapp(v)]), (d) => seg(d, i)['l'] = glatt(v)))),
            (
              32,
              Auswahl<Object>(s['form'], [for (final e in formNamen.entries) (e.key, tr(e.value))], (v, n) => a.versuche(tr('Form Abschnitt {0}: {1}', [i + 1, n]), (d) => seg(d, i)['form'] = v), name: tr('Form Abschnitt {0}', [i + 1]), eng: true)
            ),
            if (!fest)
              (
                0,
                Taste(
                  name: tr('Abschnitt {0} löschen', [i + 1]),
                  tipp: tr('Abschnitt löschen'),
                  onTap: l.length <= kleinste ? null : () => a.versuche(tr('Abschnitt {0} gelöscht', [i + 1]), (d) => _loesche(d, i)),
                  bau: (_, ueber) => SizedBox(height: 28, child: Center(child: Zeichen('x', groesse: 15, farbe: l.length <= kleinste ? F.stark : ueber ? F.t1 : F.t2))),
                )
              ),
          ]),
        if (!zwei && _sitz(d).isNotEmpty) Hinweis(_sitz(d), rand: const EdgeInsets.only(top: 8)),
        Hinweis(zwei ? '' : tr('Ein anderer Wert unter „Anfang“ ergibt einen Flächensprung.'), rand: EdgeInsets.symmetric(vertical: zwei ? 0 : 8)),
        Aufklapp(a, 'gf$liste', tr('Grenzfrequenz und Öffnungswinkel'), [
          reihe([(9, kopf(tr('Nr.'))), (45, kopf(tr('Grenzfrequenz'), tr('stellt die Länge'))), (23, kopf('T', tr('Hyperbel'))), (23, kopf(tr('Winkel'), tr('halb')))]),
          for (final (i, s) in l.indexed)
            reihe([
              (9, Text('${i + 1}', style: schrift(13, F.t2))),
              (
                45,
                switch (grenzF(anfang[i], s, c)) {
                  final f? => feld(f, 1, tr('Grenzfrequenz Abschnitt {0}', [i + 1]), (v) {
                      final x = v > 0 ? grenzL(anfang[i], s, v, c) : null;
                      if (x == null || x < .5 || x > 1000) return tr('Damit würde der Abschnitt kürzer als 0,5 cm oder länger als 10 m.');
                      return a.aendere(tr('Grenzfrequenz Abschnitt {0}: {1} Hz', [i + 1, fmt(v, 1)]), (d) => seg(d, i)['l'] = glatt((x * 10).round() / 10));
                    }, einheit: 'Hz'),
                  null => Text(tr('nur Expo, Hyperbel'), style: schrift(12.5, F.t3)),
                }
              ),
              (
                23,
                s['form'] == 'hyp'
                    ? feld(zahl(s, 't', .6), 2, tr('Formwert T Abschnitt {0}', [i + 1]), (v) => _pruefBereich(v, 0, 100, tr('Formwert T')) ?? a.aendere(tr('Formwert T Abschnitt {0}: {1}', [i + 1, knapp(v, 2)]), (d) => seg(d, i)['t'] = glatt(v)))
                    : Text('–', textAlign: TextAlign.right, style: schrift(13, F.t3))
              ),
              (23, Text('${fmt(m.atan((m.sqrt(zahl(s, 's') / m.pi) - m.sqrt(anfang[i] / m.pi)) / zahl(s, 'l')) * 180 / m.pi, 1)}°', textAlign: TextAlign.right, style: schrift(13, F.t3))),
            ]),
          Hinweis(tr('T = 1 ist Expo, T = 0 eine Kettenlinie, etwa 0,6 bis 0,8 hält den unteren Bereich länger voll. Mit T und Hyperbel bildest du auch Kugelwellen- und Le-Cléac’h-Hörner nach, wenn du die Flächen der Wellenfront einträgst.')),
        ]),
        Aufklapp(a, 'fr$liste', tr('Dämmstoff im Kanal'), aktiv: l.any((s) => zahl(s, 'fr') > 0), [
          reihe([(12, kopf(tr('Nr.'))), (52, kopf(tr('Widerstand'), 'Pa s/m²')), (36, kopf(tr('Gefüllt')))]),
          for (final (i, s) in l.indexed)
            reihe([
              (12, Text('${i + 1}', style: schrift(13, F.t2))),
              (
                52,
                feld(zahl(s, 'fr'), 0, tr('Strömungswiderstand Abschnitt {0}', [i + 1]), (v) => _pruefBereich(v, 0, 200000, tr('Strömungswiderstand')) ?? a.aendere(tr('Dämmstoff Abschnitt {0}: {1} Pa s/m²', [i + 1, fmt(v, 0)]), (d) {
                      seg(d, i)['fr'] = glatt(v);
                      seg(d, i)['fa'] ??= 100;
                    }))
              ),
              (
                36,
                feld(zahl(s, 'fa', 100), 1, tr('Gefüllter Anteil Abschnitt {0}', [i + 1]), (v) => _pruefBereich(v, -100, 100, tr('Anteil')) ?? a.aendere(tr('Gefüllt Abschnitt {0}: {1} %', [i + 1, knapp(v)]), (d) => seg(d, i)['fa'] = glatt(v)), einheit: '%', frei: zahl(s, 'fr') > 0)
              ),
            ]),
          Hinweis(tr('0 heißt leer. Ein negativer Anteil füllt vom Ende her. Den Strömungswiderstand nennt das Datenblatt des Dämmstoffs.')),
        ]),
      ],
      summe: tr('Gesamt {0} cm', [fmt(summeLaenge(d, liste), 0)]),
      aktion: fest
          ? null
          : Knopf(tr('Abschnitt'), symbol: 'plus', klein: true, name: tr('Abschnitt hinzufügen'), onTap: () {
              if (l.length >= 12) return a.sage(tr('Ein Horn hat höchstens 12 Abschnitte.'));
              a.versuche(tr('Abschnitt hinzugefügt'), (d) {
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
        name: auf ? tr('{0}, zuklappen', [titel]) : tr('{0}, aufklappen', [titel]),
        onTap: () => a.stelle(() => a.offen = {...a.offen, id: !auf}),
        bau: (_, ueber) => SizedBox(
          height: 42,
          child: Row(children: [
            RotatedBox(quarterTurns: auf ? 1 : 0, child: const Zeichen('chev', groesse: 15, farbe: F.t2)),
            const SizedBox(width: 7),
            Expanded(child: Text(titel, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(14, ueber ? F.link : F.t1, mittel))),
            if (aktiv) Text(tr('aktiv'), style: schrift(12, F.link)),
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
          if (RegExp(r'\.(hp|lp)\.f$').hasMatch(p) && v > 0 && v < 1) return tr('Die Grenzfrequenz geht ab 1 Hz, 0 schaltet aus.');
          return _pruefBereich(v, lo, hi, n) ?? a.aendere('$n ${knapp(v, 3)} $einheit'.trim(), (d) => setzeWert(d, p, v), taste: 'ff$p');
        }, kurz: kurz, id: p);
    Widget wahl(String n, String p, List<(Object, String)> l) => wahlzeile(context, a, n, p, l);
    Widget schalter(bool an, String was, VoidCallback tun) => Knopf(an ? tr('Eingeschaltet') : tr('Einschalten'), symbol: an ? 'ok' : 'plus', symbolfarbe: an ? F.gruen : null, klein: true, an: an, name: an ? tr('{0} ausschalten', [was]) : tr('{0} einschalten', [was]), onTap: tun);
    Widget pass(String k, String t) {
      final p = f[k], q = 'env.filter.$k';
      return Karte(t, [
        feld(tr('Grenzfrequenz, 0 = aus'), '$q.f', 'Hz', 1, 0, 20000),
        wahl(tr('Art'), '$q.art', [for (final e in filterArten.entries) (e.key, kernwort(e.value.$1))]),
        if (p['art'] == 'q') feld(tr('Güte Q'), '$q.q', '', 2, .1, 20),
        wahl(tr('Steilheit'), '$q.n', [for (final o in filterArten[p['art']]!.$2) (o, tr('{0} dB/Okt.', [o * 6]))]),
      ]);
    }

    Widget band(String titel, VoidCallback weg, List<Widget> kinder) => Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.linie), borderRadius: rund(7)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(height: 42, child: Row(children: [Expanded(child: Text(titel, style: schrift(14, F.t1, fett))), Knopf(tr('Entfernen'), symbol: 'x', klein: true, name: tr('{0} entfernen', [titel]), onTap: weg)])),
            const Divider(height: 1, color: F.linie),
            ...kinder,
          ]),
        );

    return _Spalte([
      Karte(tr('Aktive Filter'), [
        Hinweis(!an ? tr('Ausgeschaltet. Die Einstellungen bleiben erhalten.') : filterWirkt(f) ? tr('Alle Kurven und Kennwerte gelten mit Filter. Beim Maximalpegel zählt die Endstufe, dort ändert ein aktiver Filter nichts.') : tr('Noch ist nichts eingestellt.'), rand: const EdgeInsets.symmetric(vertical: 12)),
      ], aktion: schalter(an, tr('Aktive Filter'), () => a.versuche(an ? tr('Aktive Filter aus') : tr('Aktive Filter ein'), (d) => d['env']['filter']['an'] = an ? 0 : 1))),
      pass('hp', tr('Hochpass')),
      pass('lp', tr('Tiefpass')),
      Karte(tr('Equalizer'), [
        const SizedBox(height: 6),
        if (eq.isEmpty) Hinweis(tr('Bis zu 10 Bänder.'), rand: EdgeInsets.only(top: 4, bottom: 6)),
        for (final (i, _) in eq.indexed)
          band(tr('Band {0}', [i + 1]), () => a.versuche(tr('Equalizer: Band {0} entfernt', [i + 1]), (d) => (d['env']['filter']['eq'] as List).removeAt(i)), [
            wahl(tr('Form'), 'env.filter.eq.$i.art', [('glocke', tr('Glocke')), ('tief', tr('Tiefen')), ('hoch', tr('Höhen'))]),
            feld(tr('Frequenz'), 'env.filter.eq.$i.f', 'Hz', 1, 5, 20000),
            feld(tr('Anhebung'), 'env.filter.eq.$i.g', 'dB', 1, -30, 30),
            feld(tr('Güte Q'), 'env.filter.eq.$i.q', '', 2, .1, 30),
          ]),
        const SizedBox(height: 6),
      ], aktion: eq.length >= 10 ? null : Knopf(tr('Band'), symbol: 'plus', klein: true, name: tr('Band hinzufügen'), onTap: () => a.versuche(tr('Equalizer: Band hinzugefügt'), (d) => (d['env']['filter']['eq'] as List).add(<String, dynamic>{'art': 'glocke', 'f': 80, 'g': 0, 'q': 1})))),
      Karte(tr('Linkwitz-Transformation'), ltAn
          ? [
              feld(tr('Box jetzt, Frequenz'), 'env.filter.lt.f0', 'Hz', 1, 5, 500, 'f0'),
              feld(tr('Box jetzt, Güte'), 'env.filter.lt.q0', '', 2, .1, 5, 'Q0'),
              feld(tr('Ziel, Frequenz'), 'env.filter.lt.fp', 'Hz', 1, 5, 500, 'fp'),
              feld(tr('Ziel, Güte'), 'env.filter.lt.qp', '', 2, .1, 5, 'Qp'),
              Hinweis(tr('Nur für geschlossene Boxen gedacht. Braucht unten viel Hub und Leistung.')),
            ]
          : [Hinweis(tr('Zieht eine geschlossene Box elektrisch tiefer.'))], aktion: schalter(ltAn, tr('Linkwitz-Transformation'), () => a.versuche(ltAn ? tr('Linkwitz-Transformation aus') : tr('Linkwitz-Transformation ein'), (d) {
                final l = d['env']['filter']['lt'] as Json;
                l['an'] = ltAn ? 0 : 1;
                if (ltAn || d['type'] != 'closed') return;
                final t = thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho')), k = m.sqrt(1 + t.vas * hole(d, 'drv.n') / hole(d, 'closed.vb'));
                l['f0'] = double.parse((t.fs * k).toStringAsFixed(1));
                l['q0'] = double.parse((t.qts * k).toStringAsFixed(2));
                l['fp'] = (t.fs * k * .7).round();
                l['qp'] = .71;
              }))),
      Karte(tr('Verstärkung'), [feld(tr('Pegel anheben'), 'env.filter.gain', 'dB', 1, -40, 40)]),
      Karte(tr('Passive Weiche'), [
        const SizedBox(height: 6),
        if (pa.isEmpty) Hinweis(tr('Spulen, Kondensatoren und Widerstände zwischen Endstufe und Box.'), rand: EdgeInsets.only(top: 4, bottom: 6)),
        for (final (i, e) in pa.indexed)
          band(tr('Bauteil {0}', [i + 1]), () => a.versuche(tr('Weiche: Bauteil {0} entfernt', [i + 1]), (d) => (d['env']['passiv'] as List).removeAt(i)), [
            wahl(tr('Lage'), 'env.passiv.$i.wo', [('s', tr('in Reihe zur Box')), ('p', tr('parallel zur Box'))]),
            feld(tr('Spule, 0 = keine'), 'env.passiv.$i.l', 'mH', 3, 0, 1000, 'L'),
            feld(tr('Kondensator, 0 = keiner'), 'env.passiv.$i.c', 'µF', 2, 0, 100000, 'C'),
            feld(tr('Widerstand, 0 = keiner'), 'env.passiv.$i.r', 'Ω', 2, 0, 100000, 'R'),
            if (['r', 'l', 'c'].where((k) => zahl(e, k) > 0).length > 1) wahl(tr('Untereinander'), 'env.passiv.$i.innen', [('r', tr('in Reihe')), ('p', tr('parallel'))]),
          ]),
        if (pa.isNotEmpty) Hinweis(tr('Reihenfolge von der Endstufe zur Box. Die Impedanzkurve zeigt Weiche und Box zusammen.'), rand: EdgeInsets.only(top: 4, bottom: 6)),
        const SizedBox(height: 6),
      ], aktion: pa.length >= 8 ? null : Knopf(tr('Bauteil'), symbol: 'plus', klein: true, name: tr('Bauteil hinzufügen'), onTap: () => a.versuche(tr('Weiche: Bauteil hinzugefügt'), (d) => (d['env']['passiv'] as List).add(<String, dynamic>{'wo': 's', 'innen': 'r', 'l': 0, 'c': 0, 'r': 0})))),
    ]);
  }
}
