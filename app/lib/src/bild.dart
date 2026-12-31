/// Schaltbild und 3D-Bild. Beide lesen dasselbe Netz, mit dem auch gerechnet wird, und zeigen deshalb immer den gerechneten Aufbau.
library;

import 'dart:math' as m;

import 'package:flutter/services.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'modell.dart';

/// Ein Kanal in Laufrichtung: Profil als (Weg 0 bis 1, Flaeche m²).
final class Kanalstueck {
  final double laenge;
  final List<(double, double)> profil;
  final bool daemmstoff, zu;
  final int? ziel;
  Kanalstueck(this.laenge, this.profil, {required this.daemmstoff, required this.zu, this.ziel});
  double get von => profil.first.$2;
  double get bis => profil.last.$2;

  factory Kanalstueck.aus(Kanal k, {required bool dreh, int? ziel}) {
    final p = <(double, double)>[];
    var s = 0.0, L = 0.0;
    for (final e in k.st) L += e.L;
    for (final e in k.st) {
      // Flaeche an der Stelle x (0 bis 1), dieselben Formeln wie im Kern
      double A(double x) {
        if (e.par) return e.a + (e.b - e.a) * x;
        final q = e.m * e.L * x, r = e.m == 0 ? e.a + e.da * e.L * x : e.a * (m.exp(q) + m.exp(-q)) / 2 + e.da / e.m * (m.exp(q) - m.exp(-q)) / 2;
        return r * r;
      }

      final n = k.st.length > 8 || !e.par && e.m == 0 && e.da.abs() < 1e-12 ? 1 : 10;
      for (var i = 0; i <= n; i++) p.add(((s + e.L * i / n) / L, A(i / n)));
      s += e.L;
    }
    return Kanalstueck(L, dreh ? [for (final (u, a) in p.reversed) (1 - u, a)] : p, daemmstoff: k.st.any((e) => e.fr > 0), zu: k.j < 0, ziel: ziel);
  }

  List<String> get text => [
        '${fmt(laenge * 100, 1)} cm',
        (von / bis - 1).abs() < 1e-6 ? '${_cm2(von)} cm²' : tr('{0} auf {1} cm²', [_cm2(von), _cm2(bis)]),
        if (daemmstoff) tr('mit Dämmstoff'),
      ];
}

String _cm2(double a) => fmt(a * 1e4, 0);

final class Reihe {
  final String art; // vorn, hinten, weiter
  final int start;
  final teile = <Kanalstueck>[];
  int? ende;
  Reihe(this.art, this.start);
}

/// Netz in Reihen zerlegt: vorn ab der Membran, hinten ab der Membran, dann die uebrigen Wege.
final class Aufbau {
  final Netz n;
  final reihen = <Reihe>[];
  final _name = <int, String>{};
  Aufbau(this.n) {
    final offen = [for (final e in n.teile) if (e is Kanal && e.st.isNotEmpty) e], gesehen = <int>{};
    Reihe weg(int i, String art) {
      final r = Reihe(art, i);
      name(i);
      gesehen.add(i);
      var hier = i;
      while (true) {
        final an = offen.where((e) => e.i == hier || e.j == hier).toList();
        if (an.isEmpty) return r;
        final e = an.firstWhere((e) => e.j >= 0, orElse: () => an.first);
        offen.remove(e);
        final zu = e.j < 0, vor = e.i == hier, ziel = zu ? null : vor ? e.j : e.i;
        r.teile.add(Kanalstueck.aus(e, dreh: zu ? e.um : !vor, ziel: ziel));
        if (zu) return r;
        name(ziel!);
        if (!gesehen.add(ziel)) {
          r.ende = ziel;
          return r;
        }
        hier = ziel;
      }
    }

    final v = n.treiber.vorn, h = n.treiber.hinten;
    reihen.add(weg(v, 'vorn'));
    if (h >= 0) reihen.add(gesehen.contains(h) ? Reihe('hinten', h) : weg(h, 'hinten'));
    for (var i = 0; offen.isNotEmpty && i < 40; i++) {
      final e = offen.firstWhere((e) => gesehen.contains(e.i) || gesehen.contains(e.j), orElse: () => offen.first);
      reihen.add(weg(gesehen.contains(e.i) || !gesehen.contains(e.j) ? e.i : e.j, 'weiter'));
    }
  }
  String name(int i) => _name[i] ??= String.fromCharCode(65 + _name.length);
  Iterable<Bauteil> an(int i) => n.teile.where((e) => e is! Kanal && e.i == i);
  bool vornErreicht(int i) => reihen.first.teile.any((t) => t.ziel == i);
}

// ---- Schaltbild
/// Zeichnet auf eine Liste von Schritten, damit die Groesse vor dem Malen feststeht.
final class Schaltbild {
  final _tun = <void Function(Canvas)>[];
  final texte = <String>[];
  double breite, hoehe = 0;

  /// Beschriftete Kaesten mit der Breite ihres Textes.
  final kaesten = <(Rect, double)>[];
  static const _grau = Color(0xFF8D8D94);

  Schaltbild(Json rein, {this.breite = 720}) {
    final a = Aufbau(netz(rein)), fest = breite;
    const kh = 52.0, luecke = 46.0, x0 = 184.0;
    var y = 18.0, yv = 0.0;
    double? yh;
    for (final r in a.reihen) {
      var x = x0, tief = 0.0, yy = y + 34;
      void extra(int i) => tief = m.max(tief, _haengt(a, x, yy, i));
      if (r.art == 'vorn') yv = yy;
      if (r.art == 'hinten') yh = yy;
      if (r.art == 'weiter') _text(12, yy + 4, tr('Weiter ab {0}', [a.name(r.start)]));
      if (r.art != 'weiter') _linie([Offset(112, yy), Offset(x, yy)]);
      _punkt(x, yy, a.name(r.start));
      final treff = r.art == 'hinten' && (a.vornErreicht(r.start) || r.start == a.reihen.first.start);
      if (treff) {
        _text(x + 14, yy + 4, tr('Treffpunkt {0} liegt oben im Weg.', [a.name(r.start)]));
      } else if (r.art != 'weiter') {
        extra(r.start);
      }
      for (final (k, t) in r.teile.indexed) {
        final z = t.text, kw = m.max(118.0, z.map(_breite).reduce(m.max) + 20);
        if (x + luecke + kw + 90 > fest && x > x0) {
          // zu breit: in der naechsten Zeile weiter
          final alt = yy;
          y = yy + m.max(tief + 42, 62);
          yy = y + 34;
          tief = 0;
          _linie([Offset(x, alt + 4), Offset(x, alt + 14), Offset(x + 24, alt + 14), Offset(x + 24, yy - 40), Offset(140, yy - 40), Offset(140, yy), Offset(x0, yy)]);
          x = x0;
        }
        final kx = x + luecke;
        _linie([Offset(x + 4, yy), Offset(kx, yy)]);
        final r0 = Rect.fromLTWH(kx, yy - kh / 2, kw, kh);
        kaesten.add((r0, z.map(_breite).reduce(m.max)));
        _kasten(r0, F.feld, _grau);
        for (final (i, s) in z.indexed) _text(kx + kw / 2, yy + (z.length > 2 ? [-9.0, 6.0, 20.0][i] : [-3.0, 14.0][i]), s, mitte: true, farbe: i == 0 ? F.t1 : F.t2);
        x = kx + kw + luecke;
        if (t.zu) {
          _linie([Offset(kx + kw, yy), Offset(x - 16, yy)]);
          _linie([Offset(x - 16, yy - 12), Offset(x - 16, yy + 12)]);
          _text(x - 10, yy + 4, 'zu');
          x += 20;
        } else {
          _linie([Offset(kx + kw, yy), Offset(x, yy)]);
          _punkt(x, yy, a.name(t.ziel!));
          r.ende == t.ziel && k == r.teile.length - 1 ? _text(x + 12, yy + 4, tr('siehe {0}', [a.name(t.ziel!)])) : extra(t.ziel!);
        }
      }
      breite = m.max(breite, x + 90);
      y = yy + m.max(tief + 30, 44);
    }
    final ym = (yv + (yh ?? yv)) / 2, trb = a.n.treiber;
    _linie([Offset(112, yv), Offset(112, yh ?? yv)]);
    _kasten(Rect.fromLTWH(12, ym - 24, 88, 48), F.ton, F.blau);
    _text(56, ym - 3, tr('Treiber'), mitte: true, farbe: F.t1, stark: true);
    _text(56, ym + 14, '${_cm2(trb.sd * trb.n)} cm²', mitte: true);
    _linie([Offset(100, ym), Offset(112, ym)]);
    _text(104, yv - 8, tr('vorn'), rechts: true);
    if (yh != null) _text(104, yh + 18, tr('hinten'), rechts: true);
    hoehe = y + 4;
  }

  void _linie(List<Offset> p, [Color f = _grau, double w = 1.5]) => _tun.add((c) => c.drawPath(
      Path()..addPolygon(p, false),
      Paint()
        ..color = f
        ..style = PaintingStyle.stroke
        ..strokeWidth = w));
  void _kasten(Rect r, Color innen, Color rand) => _tun.add((c) {
        final q = RRect.fromRectAndRadius(r, const Radius.circular(4));
        c.drawRRect(q, Paint()..color = innen);
        c.drawRRect(
            q,
            Paint()
              ..color = rand
              ..style = PaintingStyle.stroke);
      });
  void _text(double x, double y, String s, {bool mitte = false, bool rechts = false, Color farbe = F.t2, bool stark = false}) {
    texte.add(s);
    _tun.add((c) => _schreibe(c, x, y, s, mitte: mitte, rechts: rechts, farbe: farbe, stark: stark));
  }

  void _punkt(double x, double y, String name) {
    _tun.add((c) => c.drawCircle(Offset(x, y), 4, Paint()..color = F.blau));
    _text(x, y - 11, name, mitte: true, farbe: F.t1, stark: true);
  }

  /// Was am Knoten [i] haengt: Kammern, Oeffnungen, Undichtigkeit. Gibt die Hoehe zurueck.
  double _haengt(Aufbau a, double x, double y, int i) {
    var h = 0.0;
    for (final e in a.an(i)) {
      final yy = y + 36 + h;
      _linie([Offset(x, h > 0 ? yy - 18 : y + 4), Offset(x, yy)]);
      switch (e) {
        case Kammer(:final v):
          final s = tr('Kammer {0} L', [fmt(v * 1000, 1)]), b = _breite(s), r = Rect.fromCenter(center: Offset(x, yy + 13), width: m.max(92, b + 20), height: 26);
          kaesten.add((r, b));
          _kasten(r, F.kopf, _grau);
          _text(x, yy + 18, s, mitte: true);
          h += 44;
        case Oeffnung(:final s, :final name):
          _tun.add((c) {
            final p = Path()..addPolygon([Offset(x - 12, yy), Offset(x + 12, yy), Offset(x + 24, yy + 18), Offset(x - 24, yy + 18)], true);
            c.drawPath(p, Paint()..color = F.ton);
            c.drawPath(
                p,
                Paint()
                  ..color = F.blau
                  ..style = PaintingStyle.stroke);
          });
          _text(x, yy + 33, '${kernwort(name)}, ${_cm2(s)} cm²', mitte: true);
          h += 48;
        default:
          _linie([Offset(x, yy), Offset(x - 6, yy + 5), Offset(x + 6, yy + 11), Offset(x - 6, yy + 17), Offset(x, yy + 22)]);
          _text(x + 12, yy + 15, tr('undicht'));
          h += 44;
      }
    }
    return h;
  }
}

double _breite(String s) {
  final t = TextPainter(text: TextSpan(text: s, style: schrift(12, F.t2, FontWeight.w400, 1.2)), textDirection: TextDirection.ltr)..layout(), b = t.width;
  t.dispose();
  return b;
}

void _schreibe(Canvas c, double x, double y, String s, {bool mitte = false, bool rechts = false, Color farbe = F.t2, bool stark = false}) {
  final t = TextPainter(text: TextSpan(text: s, style: schrift(12, farbe, stark ? fett : FontWeight.w400, 1.2)), textDirection: TextDirection.ltr)..layout();
  t.paint(c, Offset(mitte ? x - t.width / 2 : rechts ? x - t.width : x, y - t.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  t.dispose();
}

class Schaltbildfeld extends StatelessWidget {
  final Json rein;
  const Schaltbildfeld(this.rein, {super.key});
  @override
  Widget build(BuildContext context) {
    final b = Schaltbild(rein);
    return Semantics(label: tr('Schaltbild der Box: {0}', [b.texte.join(', ')]), image: true, child: CustomPaint(size: Size(b.breite, b.hoehe), painter: _Schaltmaler(b)));
  }
}

class _Schaltmaler extends CustomPainter {
  final Schaltbild b;
  _Schaltmaler(this.b);
  @override
  void paint(Canvas c, Size s) {
    for (final t in b._tun) t(c);
  }

  @override
  bool shouldRepaint(_Schaltmaler a) => a.b != b;
}

// ---- 3D-Bild
enum Koerperart { kanal, kammer, treiber }

/// Koerper laengs der x-Achse (m): Profil als (Weg 0 bis 1, Flaeche m²).
final class Koerper {
  final Koerperart art;
  final double x0, x1, y;
  final List<(double, double)> profil;
  final bool zu;
  const Koerper(this.art, this.x0, this.x1, this.y, this.profil, {this.zu = false});
}

/// Alle Wege gerade gezogen und massstaeblich, vorn nach rechts, hinten nach links. Dazu Marken (x, y, Text).
(List<Koerper>, List<(double, double, String)>) koerper(Json rein) {
  final a = Aufbau(netz(rein)), trb = a.n.treiber, sd = trb.sd * trb.n, pos = <int, double>{}, k = <Koerper>[], marken = <(double, double, String)>[];
  double vol(int i) => a.an(i).whereType<Kammer>().fold(0.0, (s, e) => s + e.v);
  double kam(int i, double x, double y, int dir) {
    final v = vol(i);
    if (!(v > 1e-7)) return x;
    final l = m.pow(v, 1 / 3).toDouble();
    k.add(Koerper(Koerperart.kammer, x, x + dir * l, y, [(0, l * l), (1, l * l)]));
    return x + dir * l;
  }

  double hoehe(Reihe r) => m.sqrt([
        sd,
        for (final t in r.teile) ...[t.von, t.bis],
        for (final i in {r.start, for (final t in r.teile) ?t.ziel}) m.pow(vol(i), 2 / 3).toDouble(),
      ].reduce(m.max));
  var yy = 0.0, letzte = a.reihen.take(2).map(hoehe).reduce(m.max);
  for (final (n, r) in a.reihen.indexed) {
    final dir = r.art == 'hinten' ? -1 : 1;
    var x = 0.0, y = 0.0;
    if (r.art == 'weiter') {
      final h = hoehe(r);
      yy -= letzte / 2 + h / 2 + .12;
      letzte = h;
      y = yy;
      x = pos[r.start] ?? 0;
      marken.add((x, y, 'ab ${a.name(r.start)}'));
    } else if (!pos.containsKey(r.start)) {
      x = kam(r.start, x, y, dir);
    }
    pos.putIfAbsent(r.start, () => x);
    if (n == 1 && r.art == 'hinten' && a.vornErreicht(r.start)) continue;
    for (final t in r.teile) {
      k.add(Koerper(Koerperart.kanal, x, x + dir * t.laenge, y, t.profil, zu: t.zu));
      x += dir * t.laenge;
      if (t.zu) break;
      if (pos.containsKey(t.ziel)) {
        marken.add((x, y, 'zu ${a.name(t.ziel!)}'));
      } else {
        pos[t.ziel!] = x;
        x = kam(t.ziel!, x, y, dir);
      }
    }
  }
  k.add(Koerper(Koerperart.treiber, 0, .001, 0, [(0, sd), (1, sd)]));
  return (k, marken);
}

class DreiD extends StatefulWidget {
  final Json rein;
  final bool eckig;
  const DreiD(this.rein, {super.key, required this.eckig});
  @override
  State<DreiD> createState() => _DreiDState();
}

class _DreiDState extends State<DreiD> {
  double _a = -.62, _b = .38;
  late final _k = koerper(widget.rein);
  void _dreh(double a, double b) => setState(() {
        _a += a;
        _b = (_b + b).clamp(-1.5, 1.5);
      });
  @override
  Widget build(BuildContext context) => Focus(
        autofocus: true,
        onKeyEvent: (_, e) {
          if (e is KeyUpEvent) return KeyEventResult.ignored;
          final d = {LogicalKeyboardKey.arrowLeft: (-.12, 0.0), LogicalKeyboardKey.arrowRight: (.12, 0.0), LogicalKeyboardKey.arrowUp: (0.0, -.12), LogicalKeyboardKey.arrowDown: (0.0, .12)}[e.logicalKey];
          if (d == null) return KeyEventResult.ignored;
          _dreh(d.$1, d.$2);
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: GestureDetector(
            onPanUpdate: (e) => _dreh(e.delta.dx * .008, e.delta.dy * .008),
            child: Semantics(label: tr('3D-Bild der Box, mit Pfeiltasten drehbar'), image: true, child: CustomPaint(size: Size.infinite, painter: _Raummaler(_k, _a, _b, widget.eckig))),
          ),
        ),
      );
}

typedef _P = (double, double, double);

class _Raummaler extends CustomPainter {
  final (List<Koerper>, List<(double, double, String)>) k;
  final double a, b;
  final bool eckig;
  _Raummaler(this.k, this.a, this.b, this.eckig);
  @override
  bool shouldRepaint(_Raummaler o) => o.a != a || o.b != b || o.eckig != eckig || o.k != k;
  @override
  void paint(Canvas c, Size g) {
    final (teile, marken) = k;
    final W = g.width, H = g.height;
    final xs = [for (final t in teile) ...[t.x0, t.x1]], ys = [for (final t in teile) t.y], mx = (xs.reduce(m.min) + xs.reduce(m.max)) / 2, my = (ys.reduce(m.min) + ys.reduce(m.max)) / 2;
    final ca = m.cos(a), sa = m.sin(a), cb = m.cos(b), sb = m.sin(b);
    _P dreh(double x, double y, double z) {
      x -= mx;
      y -= my;
      final u = x * ca + z * sa, w = -x * sa + z * ca;
      return (u, y * cb - w * sb, y * sb + w * cb);
    }

    List<_P> ring(double x, double y, double A, bool eck) {
      final n = eck ? 4 : 28, r = eck ? m.sqrt(A / 2) : m.sqrt(A / m.pi);
      return [for (var i = 0; i < n; i++) () {
        final w = 2 * m.pi * i / n + (eck ? m.pi / 4 : 0);
        return dreh(x, y + r * m.sin(w), r * m.cos(w));
      }()];
    }

    final f = <({List<_P> p, Color farbe, double deck, bool rand, double tiefe})>[];
    void flaeche(List<_P> p, Color farbe, double deck, bool rand) => f.add((p: p, farbe: farbe, deck: deck, rand: rand, tiefe: p.fold(0.0, (s, q) => s + q.$3) / p.length));
    for (final t in teile) {
      final eck = eckig || t.art == Koerperart.kammer, farbe = switch (t.art) { Koerperart.kanal => F.blau, Koerperart.kammer => const Color(0xFF96969E), Koerperart.treiber => F.t1 };
      final r = [for (final (u, A) in t.profil) ring(t.x0 + (t.x1 - t.x0) * u, t.y, A, eck)];
      for (var i = 1; i < r.length; i++) {
        for (var j = 0; j < r[i].length; j++) {
          final l = (j + 1) % r[i].length;
          flaeche([r[i - 1][j], r[i - 1][l], r[i][l], r[i][j]], farbe, t.art == Koerperart.kammer ? .42 : .62, eck);
        }
      }
      final (vorn, hinten) = switch (t.art) { Koerperart.kanal => (0.0, t.zu ? .7 : 0.0), Koerperart.kammer => (.5, .42), Koerperart.treiber => (.5, null as double?) };
      flaeche(r.first, farbe, vorn, true);
      if (hinten != null) flaeche(r.last, farbe, hinten, true);
    }
    final alle = f.expand((e) => e.p).toList(), x0 = alle.map((p) => p.$1).reduce(m.min), x1 = alle.map((p) => p.$1).reduce(m.max), y0 = alle.map((p) => p.$2).reduce(m.min), y1 = alle.map((p) => p.$2).reduce(m.max);
    final s = m.min((W - 40) / (x1 - x0), (H - 64) / (y1 - y0));
    Offset q(_P p) => Offset(W / 2 + (p.$1 - (x0 + x1) / 2) * s, (H - 24) / 2 - (p.$2 - (y0 + y1) / 2) * s);
    f.sort((a, b) => a.tiefe.compareTo(b.tiefe));
    for (final e in f) {
      final [p, r, t, ...] = e.p;
      final u = (r.$1 - p.$1, r.$2 - p.$2, r.$3 - p.$3), v = (t.$1 - p.$1, t.$2 - p.$2, t.$3 - p.$3);
      final nx = u.$2 * v.$3 - u.$3 * v.$2, ny = u.$3 * v.$1 - u.$1 * v.$3, nz = u.$1 * v.$2 - u.$2 * v.$1, l = m.sqrt(nx * nx + ny * ny + nz * nz), h = .45 + .55 * (l == 0 ? 0 : ((nx * .3 + ny * .5 + nz * .8) / l).abs());
      final weg = Path()..addPolygon([for (final x in e.p) q(x)], true);
      if (e.deck > 0) c.drawPath(weg, Paint()..color = Color.lerp(Colors.black, e.farbe, h)!.withValues(alpha: e.deck));
      c.drawPath(
          weg,
          Paint()
            ..color = e.farbe.withValues(alpha: e.rand ? .9 : .16)
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = e.rand ? 1 : .6);
    }
    final stufe = const [.01, .02, .05, .1, .2, .5, 1.0, 2.0, 5.0].firstWhere((v) => v * s > 46, orElse: () => 10);
    c.drawLine(
        Offset(16, H - 14),
        Offset(16 + stufe * s, H - 14),
        Paint()
          ..color = F.t2
          ..strokeWidth = 1.5);
    _schreibe(c, 22 + stufe * s, H - 10, '${fmt(stufe * 100, 0)} cm');
    for (final (x, y, t) in marken) {
      final o = q(dreh(x, y, 0));
      _schreibe(c, o.dx + 4, o.dy - 6, t);
    }
  }
}
