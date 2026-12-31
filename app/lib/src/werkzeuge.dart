/// Werkzeuge: Optimieren, Auslegen, Groesse, Flaechenverlauf, Vorkammer, Schaltbild (3D-Bild vorhanden, nicht im Menue).
library;

import 'dart:async';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'bild.dart';
import 'diagramm.dart';
import 'dialoge.dart';
import 'eingaben.dart';
import 'modell.dart';
import 'zustand.dart';

List<Widget> werkzeugmenue(BuildContext c, App a, VoidCallback zu) {
  final d = a.entwurf;
  return [
    for (final (n, w) in [
      ('Optimieren', const OptimierDialog()),
      if (auslegbar.containsKey(d['type'])) ('Auf den Treiber auslegen', const AuslegDialog()),
      ('Größe ändern', const GroesseDialog()),
      if (segmente(d).isNotEmpty) ('Flächenverlauf und Maße', const VerlaufDialog()),
      ('Volumen vor der Membran', const KegelDialog()),
      // DreiDDialog ist fertig, steht aber nicht im Menue. Zurueck kommt es mit: ('3D-Bild', const DreiDDialog()),
      ('Schaltbild', const SchaltbildDialog()),
    ])
      Menuepunkt(n, onTap: () {
        zu();
        zeigeDialog(c, w);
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

const _auslegung = {
  'closed': 'Volumen für Qtc 0,71 (nach Small)',
  'br': 'Volumen und Abstimmung nach Margolis und Small',
  'horn': 'Exponentialhorn nach Keele, Rückkammer gleicht den Hals aus (Leach)',
  'tl': 'Viertelwelle auf Fs, Fläche 1,25 Sd',
  'od': 'Horn mit Treiber seitlich, Viertelwelle auf die Zielfrequenz',
  'th': 'Tapped Horn, Viertelwelle auf die Zielfrequenz',
};

class AuslegDialog extends StatefulWidget {
  const AuslegDialog({super.key});
  @override
  State<AuslegDialog> createState() => _AuslegDialogState();
}

class _AuslegDialogState extends State<AuslegDialog> with _Felder {
  static const _mitF = {'horn', 'od', 'th'};
  @override
  Map<String, String> anfang(Json d) => {'f': fmt(m.max(30, thieleSmall(d['drv'], c: hole(d, 'env.c'), rho: hole(d, 'env.rho')).fs.round()), 0)};
  void _ok() {
    final a = App.lese(context), v = _mitF.contains(a.entwurf['type']) ? w('f') : 40.0;
    if (v == null || v < 10 || v > 500) return setState(() => fehler = 'Die Frequenz geht von 10 bis 500 Hz.');
    final x = a.aendere('Auf den Treiber ausgelegt', (d) => _nimmMasse(d, auslegen(rein(d), v)));
    if (x != null) return setState(() => fehler = x);
    Navigator.of(context).pop();
    a.sage('Maße als Startpunkt gesetzt', rueckgaengig: true);
  }

  @override
  Widget build(BuildContext context) {
    final d = App.von(context).entwurf, t = d['type'];
    return Dialograhmen('Auf den Treiber auslegen',
        text: '${_auslegung[t]}. Das ist ein Startpunkt nach Lehrbuch, danach feinstellen oder optimieren. Die jetzigen Maße werden ersetzt, Rückgängig holt sie zurück.',
        fehler: fehler,
        kinder: [const SizedBox(height: 12), if (_mitF.contains(t)) Align(alignment: Alignment.centerLeft, child: SizedBox(width: 200, child: feld('Untere Grenzfrequenz', 'f', 'Hz', fertig: _ok))) else kennwertfelder(d)],
        knoepfe: [abbrechen(context), Knopf('Auslegen', art: Art.haupt, onTap: _ok)]);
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
    if (v == null || v < 20 || v > 500) return setState(() => fehler = 'Möglich sind 20 bis 500 %.');
    final x = a.aendere('Größe auf ${knapp(v)} %', (d) => _nimmMasse(d, skaliere(rein(d), v / 100)));
    if (x != null) return setState(() => fehler = x);
    Navigator.of(context).pop();
    a.sage('Größe geändert', rueckgaengig: true);
  }

  @override
  Widget build(BuildContext context) => Dialograhmen('Größe ändern',
      text: 'Zieht alle Maße der Box gemeinsam größer oder kleiner. Flächen und Volumen gehen mit, der Treiber bleibt.',
      fehler: fehler,
      kinder: [const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: SizedBox(width: 200, child: feld('Längen auf', 'k', '%', fertig: _ok))), const Hinweis('Mit 200 % rutscht die Abstimmung etwa eine Oktave tiefer, das Volumen wird achtmal so groß.')],
      knoepfe: [abbrechen(context), Knopf('Ändern', art: Art.haupt, onTap: _ok)]);
}

class VerlaufDialog extends StatefulWidget {
  const VerlaufDialog({super.key});
  @override
  State<VerlaufDialog> createState() => _VerlaufDialogState();
}

/// Masstabelle mit Tabulatoren: Flaeche an jeder Stelle, Hoehe bei fester Breite [breite], Durchmesser bei rundem Querschnitt.
String masstabelle(Json rein, double breite, double schritt) {
  final b = rein[rein['type']] as Map, o = StringBuffer();
  for (final (n, li) in [if (b['segs2'] != null) ...[('Horn vorn', 'segs'), ('Horn hinten', 'segs2')] else ('', 'segs')]) {
    final v = verlauf(rein, liste: li, jeAbschnitt: 60), L = v.last.$1;
    if (n.isNotEmpty) o.writeln(n);
    o.writeln('Weg cm\tFläche cm²\tHöhe cm\tDurchmesser cm');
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
    return Dialograhmen('Flächenverlauf und Maße',
        breit: true,
        text: 'Für den Bau: Fläche an jeder Stelle, dazu die Höhe bei fester innerer Breite und der Durchmesser bei rundem Querschnitt.',
        fehler: gut ? null : 'Breite über null und Schrittweite ab 0,5 cm eingeben.',
        kinder: [
          const SizedBox(height: 12),
          Raster([feld('Innere Breite', 'b', 'cm'), feld('Schrittweite', 's', 'cm')]),
          const SizedBox(height: 12),
          Container(height: 170, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: Wegbild([verlauf(d), if (d[d['type']]['segs2'] != null) verlauf(d, liste: 'segs2')])),
          const SizedBox(height: 10),
          Container(height: 200, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: _Tabelle(_t.text)),
        ],
        knoepfe: [Knopf('Tabelle kopieren', symbol: 'copy', art: Art.haupt, onTap: gut ? () => kopiere(a, _t.text) : null)]);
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
    return Dialograhmen('Volumen vor der Membran', text: 'Der Konus bildet vorn einen Hohlraum. Beim Horn wirkt er als Vorkammer und dämpft die Höhen.', fehler: fehler, kinder: [
      const SizedBox(height: 12),
      Raster([feld('Durchmesser außen', 'a', 'cm'), feld('Durchmesser Staubkappe', 'b', 'cm'), feld('Tiefe des Konus', 'h', 'cm'), feld('Dicke der Schallwand davor', 'p', 'cm')], mindestens: 200),
      const SizedBox(height: 12),
      Wertfeld('Volumen vor der Membran', fmt(v, 2), 'L', gross: true),
    ], knoepfe: [
      abbrechen(context, geht ? 'Abbrechen' : 'Fertig'),
      if (geht)
        Knopf('Als Vorkammer eintragen', art: Art.haupt, onTap: v == null || v <= 0 ? null : () {
          final x = a.aendere('Vorkammer ${fmt(v, 2)} L', (d) => d[t]['vtc'] = (v * 100).round() / 100);
          if (x != null) return setState(() => fehler = x);
          Navigator.of(context).pop();
          a.sage('Als Vorkammer eingetragen', rueckgaengig: true);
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
    return Dialograhmen('3D-Bild', breit: true, text: 'Maßstäblich, alle Wege gerade gezogen: vorn nach rechts, hinten nach links. Ziehen oder Pfeiltasten drehen das Bild.', kinder: [
      const SizedBox(height: 12),
      Segment(const [(false, 'Rund'), (true, 'Eckig')], _eckig, (v) => setState(() => _eckig = v)),
      const SizedBox(height: 12),
      Container(height: m.min(420, MediaQuery.sizeOf(context).height * .52), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)), child: DreiD(a.rechner.entwurf(a.entwurf), eckig: _eckig)),
      Hinweis('Blau sind Kanäle und Hörner, grau Kammern, weiß die Membran. Kammern ohne Tiefe sind als Würfel gezeichnet. Berechnetes Luftvolumen: ${fmt(a.ergebnis.z.volumen, 1)} L.'),
    ]);
  }
}

class SchaltbildDialog extends StatelessWidget {
  const SchaltbildDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context);
    return Dialograhmen('Schaltbild', breit: true, text: 'So hängen Treiber, Kammern, Kanäle und Öffnungen in der Rechnung zusammen. Gleiche Buchstaben sind derselbe Punkt. Portlängen enthalten die Endkorrektur.', kinder: [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
        child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Schaltbildfeld(a.rechner.entwurf(a.entwurf))),
      ),
    ]);
  }
}

// ---- Optimierer: zufaellige Schritte an den Reglern, jede Variante wird echt durchgerechnet
enum Ziel {
  tief('Tiefer', 'Möglichst tiefe untere Grenze, ohne deutlich unruhiger zu werden'),
  glatt('Gleichmäßiger', 'Weniger Welligkeit von 60 bis 150 Hz, Tiefgang bleibt'),
  laut('Lauter', 'Mehr Maximalpegel von 45 bis 120 Hz');

  final String titel, text;
  const Ziel(this.titel, this.text);
}

final class Suche {
  static const schritte = 600;
  static final _raster = logRaster(16, 300, 80);
  final Json start;
  final Ziel ziel;
  final double vmax;
  final m.Random zufall;
  late final List<Regler> _r = regler[start['type']]!;
  late final Kennzahlen _z0 = _kz(start);
  late Json beste = kopie(start) as Json;
  late double _wert = _punkte(_z0);
  int n = 0;
  Suche(this.start, this.ziel, this.vmax, [m.Random? zufall]) : zufall = zufall ?? m.Random();

  static Kennzahlen _kz(Json d) => kennwerte(rein(d), _raster).z;
  double _punkte(Kennzahlen z) {
    if (z.volumen > vmax * 1.0001 || z.f3 == null) return -1e6 - z.volumen;
    final leise = 3 * m.max(0.0, _z0.bezug - z.bezug - 3);
    return switch (ziel) {
      Ziel.tief => -z.f3! - leise - 2 * m.max(0.0, z.welligkeit - m.max(_z0.welligkeit, 4)),
      Ziel.glatt => -z.welligkeit - leise - .5 * m.max(0.0, z.f3! - (_z0.f3 ?? 60) * 1.03),
      Ziel.laut => z.maxSpl - .3 * m.max(0.0, z.welligkeit - m.max(_z0.welligkeit, 6)),
    };
  }

  /// Eine Variante rechnen.
  void schritt() {
    n++;
    final d = kopie(beste) as Json, weite = .35 * m.pow(.06, n / schritte);
    for (final s in _r) {
      if (_r.length > 1 && zufall.nextDouble() >= .6) continue;
      s.setze(d, s.raste(s.wert(d) + (zufall.nextDouble() * 2 - 1) * weite * (s.max - s.min)).clamp(s.min, s.max));
    }
    try {
      final p = _punkte(_kz(d));
      if (p > _wert) {
        _wert = p;
        beste = d;
      }
    } on Fehler {
      // Masse, die es nicht gibt: Variante auslassen
    }
  }

  List<Regler> get geaendert => [for (final s in _r) if ((s.wert(beste) - s.wert(start)).abs() > 1e-6) s];
}

class OptimierDialog extends StatefulWidget {
  const OptimierDialog({super.key});
  @override
  State<OptimierDialog> createState() => _OptimierDialogState();
}

class _OptimierDialogState extends State<OptimierDialog> with _Felder {
  Ziel _ziel = Ziel.tief;
  Suche? _suche;
  bool _laeuft = false;
  @override
  Map<String, String> anfang(Json d) => {'v': fmt((App.lese(context).ergebnis.z.volumen * 1.1).ceil(), 0)};

  Future<void> _los() async {
    final v = w('v');
    if (v == null || v <= 0) return setState(() => fehler = 'Bitte ein Volumen in Litern eingeben.');
    final s = Suche(App.lese(context).entwurf, _ziel, v), zeit = Stopwatch();
    setState(() {
      _suche = s;
      _laeuft = true;
      fehler = null;
    });
    try {
      while (s.n < Suche.schritte) {
        // In Haeppchen, damit das Fenster bedienbar bleibt
        zeit
          ..reset()
          ..start();
        while (zeit.elapsedMilliseconds < 20 && s.n < Suche.schritte) s.schritt();
        await Future<void>.delayed(const Duration(milliseconds: 1));
        if (!mounted || _suche != s) return;
        setState(() {});
      }
    } catch (e) {
      if (mounted) setState(() => fehler = fehlertext(e));
    }
    if (mounted) setState(() => _laeuft = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), s = _suche, fertig = s != null && !_laeuft && fehler == null, neu = fertig ? s.geaendert : const <Regler>[];
    return Dialograhmen('Optimieren', text: 'Probiert die Regler durch und rechnet jede Variante. Der Treiber bleibt gleich.', fehler: fehler, kinder: [
      for (final z in Ziel.values)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wahlfeld(z.titel, z.text, gewaehlt: z == _ziel, autofokus: z == _ziel, onTap: () => setState(() {
                _ziel = z;
                _suche = null;
                _laeuft = false;
              })),
        ),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: SizedBox(width: 220, child: feld('Luftvolumen höchstens', 'v', 'L', fertig: _laeuft ? null : _los))),
      if (_laeuft) ...[
        const SizedBox(height: 14),
        Semantics(label: 'Fortschritt', child: ClipRRect(borderRadius: rund(4), child: LinearProgressIndicator(value: s!.n / Suche.schritte, minHeight: 8, color: F.blau, backgroundColor: F.tief))),
      ],
      if (fertig && neu.isEmpty) const Hinweis('Nichts Besseres gefunden. Mit mehr Volumen oder einem anderen Ziel geht vielleicht noch etwas.', rand: EdgeInsets.only(top: 14)),
      if (neu.isNotEmpty) ..._ergebnis(a, s!, neu),
    ], knoepfe: [
      abbrechen(context),
      Knopf(fertig ? 'Nochmal suchen' : _laeuft ? 'Sucht …' : 'Suchen', art: neu.isEmpty ? Art.haupt : Art.normal, onTap: _laeuft ? null : _los),
      if (neu.isNotEmpty)
        Knopf('Übernehmen', art: Art.haupt, onTap: () {
          final x = a.aendere('Optimiert: ${_ziel.titel}', (d) => _nimmMasse(d, kopie(s!.beste) as Json));
          if (x != null) return setState(() => fehler = x);
          Navigator.of(context).pop();
          a.sage('Vorschlag übernommen', rueckgaengig: true);
        }),
    ]);
  }

  List<Widget> _ergebnis(App a, Suche s, List<Regler> neu) {
    final x = a.rechner.kennzahlen(s.start), y = a.rechner.kennzahlen(s.beste), k = _ziel == Ziel.laut ? 'max' : 'spl', r = bereiche[1];
    Widget zeile(String n, String u, String v, {bool kopf = false}) => Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: F.zart))),
          child: Row(children: [Expanded(flex: 2, child: Text(n, style: schrift(14, F.t2))), Expanded(child: Text(u, textAlign: TextAlign.right, style: schrift(kopf ? 12.5 : 14, kopf ? F.t2 : F.t1))), Expanded(child: Text(v, textAlign: TextAlign.right, style: schrift(kopf ? 12.5 : 14, kopf ? F.t2 : F.t1, kopf ? FontWeight.w400 : fett)))]),
        );
    String w(num? v, String e, int n) => v == null ? '–' : '${fmt(v, n)} $e';
    return [
      const SizedBox(height: 14),
      Container(
        height: 190,
        decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
        child: Kurvenbild([Linie(a.rechner.linien(s.start, r, k).first.$2, const Color(0xFF949499), breite: 1.6), Linie(a.rechner.linien(s.beste, r, k).first.$2, F.blau)], k, r, still: true),
      ),
      const SizedBox(height: 6),
      zeile('', 'Vorher (grau)', 'Vorschlag (blau)', kopf: true),
      zeile('Unten bis', w(x.z.f3, 'Hz', 0), w(y.z.f3, 'Hz', 0)),
      zeile('Welligkeit', w(x.z.welligkeit, 'dB', 1), w(y.z.welligkeit, 'dB', 1)),
      zeile('Maximal bei 50 Hz', w(x.max50, 'dB', 0), w(y.max50, 'dB', 0)),
      zeile('Luftvolumen', w(x.z.volumen, 'L', 0), w(y.z.volumen, 'L', 0)),
      for (final q in neu) zeile(q.name, '${knapp(q.wert(s.start))} ${q.einheit}', '${knapp(q.wert(s.beste))} ${q.einheit}'),
    ];
  }
}
