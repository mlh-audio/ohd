/// Werkzeuge: Optimieren, Auslegen, Groesse, Flaechenverlauf, Vorkammer, Schaltbild (3D-Bild vorhanden, nicht im Menue).
library;

import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'bild.dart';
import 'diagramm.dart';
import 'dialoge.dart';
import 'eingaben.dart';
import 'modell.dart';
import 'optimieren.dart';
import 'treibersuche.dart';
import 'treibervergleich.dart';
import 'vorgaben.dart';
import 'zustand.dart';

List<Widget> werkzeugmenue(BuildContext c, App a, VoidCallback zu) {
  final d = a.entwurf;
  return [
    for (final (n, w) in [
      (tr('Optimieren'), const OptimierDialog()),
      (tr('Passende Treiber finden'), const TreibersucheDialog()),
      if (auslegbar.containsKey(d['type'])) (tr('Auf den Treiber auslegen'), const AuslegDialog()),
      (tr('Größe ändern'), const GroesseDialog()),
      if (segmente(d).isNotEmpty) (tr('Flächenverlauf und Maße'), const VerlaufDialog()),
      (tr('Volumen vor der Membran'), const KegelDialog()),
      // DreiDDialog ist fertig, steht aber nicht im Menue. Zurueck kommt es mit: ('3D-Bild', const DreiDDialog()),
      (tr('Schaltbild'), const SchaltbildDialog()),
    ])
      Menuepunkt(n, onTap: () {
        zu();
        zeigeDialog(c, w);
      }),
    Menuepunkt(tr('Treiber vergleichen'), onTap: () {
      zu();
      zeigeTreibervergleich(c);
    }),
  ];
}

/// Zahlenfelder eines Dialogs: Schluessel -> Startwert.
mixin _Felder<W extends StatefulWidget> on State<W> {
  Map<String, String> anfang(Json d);
  late final f = {for (final e in anfang(App.lese(context).entwurf).entries) e.key: TextEditingController(text: e.value)};
  String? fehler;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    f; // jetzt anlegen, beim Abbau gibt es die App nicht mehr
  }

  @override
  void dispose() {
    for (final x in f.values) x.dispose();
    super.dispose();
  }

  double? w(String k) => lies(f[k]!.text);
  Widget feld(String name, String k, String einheit, {VoidCallback? fertig}) => Beschriftet(name, Zahlkasten(f[k]!, einheit, name: name, onChanged: (_) => setState(() => fehler = null), onFertig: fertig));
}

/// Neue Masse in den Entwurf legen.
void _nimmMasse(Json d, Json neu) {
  d[d['type']] = neu[d['type']];
  auffuellen(d);
}

Map<String, String> get _auslegung => {
  'closed': tr('Volumen für Qtc 0,71 (nach Small)'),
  'br': tr('Volumen und Abstimmung nach Margolis und Small'),
  'horn': tr('Exponentialhorn nach Keele, Rückkammer gleicht den Hals aus (Leach)'),
  'tl': tr('Viertelwelle auf Fs, Fläche 1,25 Sd'),
  'od': tr('Horn mit Treiber seitlich, Viertelwelle auf die Zielfrequenz'),
  'th': tr('Tapped Horn, Viertelwelle auf die Zielfrequenz'),
};

/// Kurve nach [tun] neben der jetzigen, damit man vor dem Uebernehmen sieht, was passiert.
List<Widget> _vorschau(App a, void Function(Json) tun) {
  final neu = a.probe(tun);
  if (neu == null) return const [];
  final z = a.rechner.kennzahlen(neu).z, v = a.ergebnis.z;
  String f3(double? x) => x == null ? '–' : fmt(x, 0);
  return [
    const SizedBox(height: 14),
    Text(tr('Danach (blau) und jetzt (grau)'), style: schrift(13, F.t2)),
    const SizedBox(height: 6),
    Kurvenvergleich(a.entwurf, neu, laut: false),
    const SizedBox(height: 8),
    Raster([
      Wertfeld(tr('Unten bis (−3 dB)'), tr('{0} statt {1}', [f3(z.f3), f3(v.f3)]), 'Hz'),
      Wertfeld(tr('Pegel im Mittel'), tr('{0} statt {1}', [fmt(z.bezug, 1), fmt(v.bezug, 1)]), 'dB'),
      Wertfeld(tr('Luftvolumen'), tr('{0} statt {1}', [fmt(z.volumen, 0), fmt(v.volumen, 0)]), 'L'),
    ], spalten: 3, abstand: 8),
  ];
}

class AuslegDialog extends StatefulWidget {
  const AuslegDialog({super.key});
  @override
  State<AuslegDialog> createState() => _AuslegDialogState();
}

class _AuslegDialogState extends State<AuslegDialog> with _Felder {
  static const _mitF = {'horn', 'od', 'th'};
  @override
  Map<String, String> anfang(Json d) => {'f': fmt(m.max(30, thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho')).fs.round()), 0)};
  double? _f(Json d) => _mitF.contains(d['type']) ? w('f') : 40.0;
  void _ok() {
    final a = App.lese(context), v = _f(a.entwurf);
    if (v == null || v < 10 || v > 500) return setState(() => fehler = tr('Die Frequenz geht von 10 bis 500 Hz.'));
    final x = a.aendere(tr('Auf den Treiber ausgelegt'), (d) => _nimmMasse(d, auslegen(rein(d), v)));
    if (x != null) return setState(() => fehler = x);
    Navigator.of(context).pop();
    a.sage(tr('Maße als Startpunkt gesetzt'), rueckgaengig: true);
  }

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.entwurf, t = d['type'], v = _f(d);
    return Dialograhmen(tr('Auf den Treiber auslegen'),
        text: tr('{0}. Das ist ein Startpunkt nach Lehrbuch, danach feinstellen oder optimieren. Die jetzigen Maße werden ersetzt, Rückgängig holt sie zurück.', [_auslegung[t]]),
        fehler: fehler,
        kinder: [const SizedBox(height: 12), if (_mitF.contains(t)) Align(alignment: Alignment.centerLeft, child: SizedBox(width: 200, child: feld(tr('Untere Grenzfrequenz'), 'f', 'Hz', fertig: _ok))) else kennwertfelder(d), if (v != null && v >= 10 && v <= 500) ..._vorschau(a, (d) => _nimmMasse(d, auslegen(rein(d), v)))],
        knoepfe: [abbrechen(context), Knopf(tr('Auslegen'), art: Art.haupt, onTap: _ok)]);
  }
}

class GroesseDialog extends StatefulWidget {
  const GroesseDialog({super.key});
  @override
  State<GroesseDialog> createState() => _GroesseDialogState();
}

class _GroesseDialogState extends State<GroesseDialog> with _Felder {
  @override
  Map<String, String> anfang(Json d) => {'k': '100'};
  void _ok() {
    final a = App.lese(context), v = w('k');
    if (v == null || v < 20 || v > 500) return setState(() => fehler = tr('Möglich sind 20 bis 500 %.'));
    final x = a.aendere(tr('Größe auf {0} %', [knapp(v)]), (d) => _nimmMasse(d, skaliere(rein(d), v / 100)));
    if (x != null) return setState(() => fehler = x);
    Navigator.of(context).pop();
    a.sage(tr('Größe geändert'), rueckgaengig: true);
  }

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), v = w('k');
    return Dialograhmen(tr('Größe ändern'),
      text: tr('Zieht alle Maße der Box gemeinsam größer oder kleiner. Flächen und Volumen gehen mit, der Treiber bleibt.'),
      fehler: fehler,
      kinder: [const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: SizedBox(width: 200, child: feld(tr('Längen auf'), 'k', '%', fertig: _ok))), Hinweis(tr('Mit 200 % rutscht die Abstimmung etwa eine Oktave tiefer, das Volumen wird achtmal so groß.')), if (v != null && v >= 20 && v <= 500) ..._vorschau(a, (d) => _nimmMasse(d, skaliere(rein(d), v / 100)))],
      knoepfe: [abbrechen(context), Knopf(tr('Ändern'), art: Art.haupt, onTap: _ok)]);
  }
}

class VerlaufDialog extends StatefulWidget {
  const VerlaufDialog({super.key});
  @override
  State<VerlaufDialog> createState() => _VerlaufDialogState();
}

/// Masstabelle mit Tabulatoren: Flaeche an jeder Stelle, Hoehe bei fester Breite [breite], Durchmesser bei rundem Querschnitt.
String masstabelle(Json rein, double breite, double schritt) {
  final b = rein[rein['type']] as Map, o = StringBuffer();
  for (final (n, li) in [if (b['segs2'] != null) ...[(tr('Horn vorn'), 'segs'), (tr('Horn hinten'), 'segs2')] else ('', 'segs')]) {
    final v = verlauf(rein, liste: li, jeAbschnitt: 60), L = v.last.$1;
    if (n.isNotEmpty) o.writeln(n);
    o.writeln(tr('Weg cm\tFläche cm²\tHöhe cm\tDurchmesser cm'));
    var x = 0.0;
    final stellen = <double>{for (var i = 0; i <= m.min(2000, (L / schritt + 1e-9).floor()); i++) double.parse((i * schritt).toStringAsFixed(3))};
    for (final s in b[li] as List) stellen.add(double.parse((x += s['l'] as num).toStringAsFixed(3)));
    void zeile(double x, double A) => o.writeln([fmt(x, 1), fmt(A, 1), fmt(A / breite, 2), fmt(m.sqrt(4 * A / m.pi), 2)].join('\t'));
    for (final x in stellen.toList()..sort()) {
      final k = v.indexWhere((p) => p.$1 >= x - 1e-6);
      if (k < 0) continue;
      final p = v[k], q = v[m.max(0, k - 1)];
      zeile(x, p.$1 == q.$1 ? q.$2 : q.$2 + (p.$2 - q.$2) * (x - q.$1) / (p.$1 - q.$1));
      // Flaechensprung: beide Werte an derselben Stelle
      if (k + 1 < v.length && v[k + 1].$1 == p.$1 && (v[k + 1].$2 - p.$2).abs() > .01 && (p.$1 - x).abs() < 1e-6) zeile(x, v[k + 1].$2);
    }
    o.writeln();
  }
  return o.toString().trim();
}

class _VerlaufDialogState extends State<VerlaufDialog> with _Felder {
  final _t = TextEditingController();
  @override
  Map<String, String> anfang(Json d) => {'b': '40', 's': '5'};
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.rechner.entwurf(a.entwurf), b = w('b'), s = w('s'), gut = b != null && b > 0 && s != null && s >= .5;
    if (gut) _t.text = masstabelle(d, b, s);
    return Dialograhmen(tr('Flächenverlauf und Maße'),
        breit: true,
        text: tr('Für den Bau: Fläche an jeder Stelle, dazu die Höhe bei fester innerer Breite und der Durchmesser bei rundem Querschnitt.'),
        fehler: gut ? null : tr('Breite über null und Schrittweite ab 0,5 cm eingeben.'),
        kinder: [
          const SizedBox(height: 12),
          Raster([feld(tr('Innere Breite'), 'b', 'cm'), feld(tr('Schrittweite'), 's', 'cm')]),
          const SizedBox(height: 12),
          Container(height: 170, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: Wegbild([verlauf(d), if (d[d['type']]['segs2'] != null) verlauf(d, liste: 'segs2')])),
          const SizedBox(height: 10),
          Container(height: 200, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: _Tabelle(_t.text)),
        ],
        knoepfe: [Knopf(tr('Tabelle kopieren'), symbol: 'copy', art: Art.haupt, onTap: gut ? () => kopiere(a, _t.text) : null)]);
  }
}

class _Tabelle extends StatelessWidget {
  final String text;
  const _Tabelle(this.text);
  @override
  Widget build(BuildContext context) {
    final z = text.split('\n');
    return ListView.builder(
      itemCount: z.length,
      itemExtent: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      itemBuilder: (_, i) {
        final s = z[i].split('\t'), kopf = double.tryParse(s[0].replaceFirst(',', '.')) == null;
        return Row(children: [for (final x in s) Expanded(child: Text(x, textAlign: s.length > 1 ? TextAlign.right : TextAlign.left, style: schrift(13, kopf ? F.t2 : F.t1, kopf ? mittel : FontWeight.w400)))]);
      },
    );
  }
}

class KegelDialog extends StatefulWidget {
  const KegelDialog({super.key});
  @override
  State<KegelDialog> createState() => _KegelDialogState();
}

class _KegelDialogState extends State<KegelDialog> with _Felder {
  @override
  Map<String, String> anfang(Json d) {
    final a = m.sqrt(4 * hole(d, 'drv.sd') / m.pi);
    return {'a': fmt(a), 'b': fmt(a * .33), 'h': fmt(a * .22), 'p': '0'};
  }

  double? get _v {
    final a = w('a'), b = w('b'), h = w('h'), p = w('p');
    // Schallwand: Zylinder mit dem aeusseren Durchmesser
    return a != null && b != null && h != null && p != null && a > 0 && b >= 0 && h >= 0 && p >= 0 ? kegelstumpf(a, b, h) + kegelstumpf(a, a, p) : null;
  }

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), t = a.entwurf['type'], geht = t == 'horn' || t == 'ch', v = _v;
    return Dialograhmen(tr('Volumen vor der Membran'), text: tr('Der Konus bildet vorn einen Hohlraum. Beim Horn wirkt er als Vorkammer und dämpft die Höhen.'), fehler: fehler, kinder: [
      const SizedBox(height: 12),
      Raster([feld(tr('Durchmesser außen'), 'a', 'cm'), feld(tr('Durchmesser Staubkappe'), 'b', 'cm'), feld(tr('Tiefe des Konus'), 'h', 'cm'), feld(tr('Dicke der Schallwand davor'), 'p', 'cm')], mindestens: 200),
      const SizedBox(height: 12),
      Wertfeld(tr('Volumen vor der Membran'), fmt(v, 2), 'L', gross: true),
    ], knoepfe: [
      abbrechen(context, geht ? tr('Abbrechen') : tr('Fertig')),
      if (geht)
        Knopf(tr('Als Vorkammer eintragen'), art: Art.haupt, onTap: v == null || v <= 0 ? null : () {
          final x = a.aendere(tr('Vorkammer {0} L', [fmt(v, 2)]), (d) => d[t]['vtc'] = (v * 100).round() / 100);
          if (x != null) return setState(() => fehler = x);
          Navigator.of(context).pop();
          a.sage(tr('Als Vorkammer eingetragen'), rueckgaengig: true);
        }),
    ]);
  }
}

class DreiDDialog extends StatefulWidget {
  const DreiDDialog({super.key});
  @override
  State<DreiDDialog> createState() => _DreiDDialogState();
}

class _DreiDDialogState extends State<DreiDDialog> {
  bool _eckig = false;
  @override
  Widget build(BuildContext context) {
    final a = App.von(context);
    return Dialograhmen(tr('3D-Bild'), breit: true, text: tr('Maßstäblich, alle Wege gerade gezogen: vorn nach rechts, hinten nach links. Ziehen oder Pfeiltasten drehen das Bild.'), kinder: [
      const SizedBox(height: 12),
      Segment([(false, tr('Rund')), (true, tr('Eckig'))], _eckig, (v) => setState(() => _eckig = v)),
      const SizedBox(height: 12),
      Container(height: m.min(420, MediaQuery.sizeOf(context).height * .52), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: DreiD(a.rechner.entwurf(a.entwurf), eckig: _eckig)),
      Hinweis(tr('Blau sind Kanäle und Hörner, grau Kammern, weiß die Membran. Kammern ohne Tiefe sind als Würfel gezeichnet. Berechnetes Luftvolumen: {0} L.', [fmt(a.ergebnis.z.volumen, 1)])),
    ]);
  }
}

class SchaltbildDialog extends StatelessWidget {
  const SchaltbildDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context);
    return Dialograhmen(tr('Schaltbild'), breit: true, text: tr('So hängen Treiber, Kammern, Kanäle und Öffnungen in der Rechnung zusammen. Gleiche Buchstaben sind derselbe Punkt. Portlängen enthalten die Endkorrektur.'), kinder: [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
        child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Schaltbildfeld(a.rechner.entwurf(a.entwurf))),
      ),
    ]);
  }
}
