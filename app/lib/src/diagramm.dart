/// Diagramme. Regeln: Nichts liegt auf der Kurve. Name, Marken und Ablesewerte stehen im Kopfstreifen ueber dem Raster,
/// die Frequenz am Zeiger steht auf der Achse.
library;

import 'dart:math' as m;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'modell.dart';

final class Linie {
  final Punkte p;
  final Color farbe;
  final double breite, deckung;

  /// Fruehere Staende: duenn, zaehlen nicht fuer Achse und Ablesung.
  final bool geist, gestrichelt;
  const Linie(this.p, this.farbe, {this.breite = 2, this.deckung = 1, this.geist = false, this.gestrichelt = false});
}

const _l = 48.0, _r = 16.0, _t = 34.0;
const _tinte = Color(0xFF131315), _rasterFein = Color(0x0DFFFFFF), _rasterHaupt = Color(0x21FFFFFF), _rahmen = Color(0x38FFFFFF), _marke = Color(0x59FFFFFF);

TextPainter _satz(String s, [Color farbe = F.t2, FontWeight staerke = FontWeight.w400, double groesse = 12]) =>
    TextPainter(text: TextSpan(text: s, style: schrift(groesse, farbe, staerke, 1.2)), textDirection: TextDirection.ltr, maxLines: 1)..layout();

enum _An { links, mitte, rechts }

/// Text mit Grundlinie bei [y]. Gibt die Breite zurueck.
double _text(Canvas c, String s, double x, double y, {_An an = _An.links, Color farbe = F.t2, FontWeight staerke = FontWeight.w400, double groesse = 12}) {
  final t = _satz(s, farbe, staerke, groesse), w = t.width;
  t.paint(c, Offset(an == _An.links ? x : an == _An.mitte ? x - w / 2 : x - w, y - t.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  t.dispose();
  return w;
}

double _breite(String s, [FontWeight staerke = FontWeight.w400, double groesse = 12]) {
  final t = _satz(s, F.t2, staerke, groesse), w = t.width;
  t.dispose();
  return w;
}

Paint _strich(Color f, [double w = 1]) => Paint()
  ..color = f
  ..style = PaintingStyle.stroke
  ..strokeWidth = w;

void _gestrichelt(Canvas c, Path p, Paint s, double an, double aus) {
  for (final k in p.computeMetrics()) for (var x = 0.0; x < k.length; x += an + aus) c.drawPath(k.extractPath(x, m.min(x + an, k.length)), s);
}

void _strecke(Canvas c, double x0, double y0, double x1, double y1, Paint s, {(double, double)? luecke}) {
  if (luecke == null) return c.drawLine(Offset(x0, y0), Offset(x1, y1), s);
  _gestrichelt(c, Path()..moveTo(x0, y0)..lineTo(x1, y1), s, luecke.$1, luecke.$2);
}

/// Runde Teilung (1, 2, 5) fuer etwa [n] Schritte.
double teilung(double lo, double hi, [int n = 5]) {
  final r = (hi - lo) / n, p = m.pow(10, (m.log(r) / m.ln10).floor()).toDouble();
  return [1, 2, 5, 10].map((x) => x * p).firstWhere((x) => x >= r * (1 - 1e-9), orElse: () => 10 * p);
}

double? _wert(Punkte p, double f) {
  final x = p.x, i = x.indexWhere((q) => q >= f);
  if (i < 0 || (i == 0 && x[0] > f * 1.001)) return null;
  if (i == 0) return p.y[0];
  return p.y[i - 1] + m.log(f / x[i - 1]) / m.log(x[i] / x[i - 1]) * (p.y[i] - p.y[i - 1]);
}

String _hz(double f, double ende) => (f >= 1000 ? '${fmt(f / 1000, 0)}k' : fmt(f, 0)) + (f == ende ? ' Hz' : '');

/// Richtwert als Linie im Diagramm: Name, Farbe, Wert bei der Frequenz f (null = gilt dort nicht).
typedef Grenzlinie = (String, Color, double? Function(double));

/// Gemessene Hoerschwelle der Gruppenlaufzeit (Blauert und Laws 1978). Darunter gibt es keine Messwerte.
const _hoerschwelle = [(500.0, 3.2), (1000.0, 2.1), (2000.0, .9), (4000.0, 1.3), (8000.0, 1.9)];

double? _laufzeitschwelle(double f) {
  for (var i = 1; i < _hoerschwelle.length; i++) {
    final (f0, t0) = _hoerschwelle[i - 1];
    final (f1, t1) = _hoerschwelle[i];
    if (f >= f0 * .999 && f <= f1 * 1.001) return t0 + (t1 - t0) * m.log(f / f0) / m.log(f1 / f0);
  }
  return null;
}

/// Die Richtwerte einer Ansicht.
List<Grenzlinie> grenzlinien(String v) => switch (v) {
      'v' => [(tr('{0} m/s (PA)', [17]), F.gelb, (_) => 17), (tr('{0} m/s (HiFi)', [10]), F.grau, (_) => 10)],
      // Im Bass nur eine Faustregel: eine Schwingung
      'gd' => [(tr('Faustregel 1/f'), F.gelb, (f) => f <= 500 * 1.001 ? 1000 / f : null), (tr('Hörschwelle ab 500 Hz'), F.grau, _laufzeitschwelle)],
      _ => const [],
    };

/// Achsenbereich und Teilung fuer die senkrechte Achse.
(double, double, double) achse(Ansicht a, String v, double mn, double mx, {double? xmax}) {
  switch (a.art) {
    case Achse.db || Achse.filter:
      final hi = ((mx + 2) / 10).ceil() * 10.0;
      return (hi - (mn > hi - 40 ? 40 : 50), hi, 10);
    case Achse.phase || Achse.zPhase:
      final hi = a.art == Achse.phase || mx > 90 || mn < -90 ? 180.0 : 90.0;
      return (-hi, hi, hi / 2);
    case Achse.winkel:
      return (0, 180, 45);
    default:
      final gd = a.art == Achse.laufzeit, pm = a.art == Achse.plusMinus;
      final lo = m.min(0.0, gd ? m.max(mn, -20.0) : pm ? m.max(mn * 1.05, -10.0) : 0.0);
      final hi = [v == 'x' && xmax != null && xmax < mx * 6 ? xmax * 1.15 : 0.0, v == 'v' && 17 < mx * 4 ? 18.5 : gd && mx > 1 ? m.min(25.0, mx * 2.5) : 0.0, gd ? m.min(mx, 80.0) : pm ? m.min(mx * 1.05, 10.0) : mx * 1.08, 1e-3].reduce(m.max);
      final st = teilung(lo, hi);
      return ((lo / st + 1e-9).floor() * st, (hi / st - 1e-9).ceil() * st, st);
  }
}

/// Merkt sich, wo der Zeiger steht, und malt das Bild neu, ohne die Seite neu aufzubauen.
class _Zeigerfeld extends StatefulWidget {
  final CustomPainter Function(ValueNotifier<Offset?>) maler;
  final String name;
  final bool still;

  /// Gemeinsamer Zeiger mehrerer Diagramme.
  final ValueNotifier<Offset?>? zeiger;
  const _Zeigerfeld(this.maler, this.name, {this.still = false, this.zeiger});
  @override
  State<_Zeigerfeld> createState() => _ZeigerfeldState();
}

class _ZeigerfeldState extends State<_Zeigerfeld> {
  final _eigen = ValueNotifier<Offset?>(null);
  ValueNotifier<Offset?> get _wo => widget.zeiger ?? _eigen;
  @override
  void dispose() {
    _eigen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bild = Semantics(label: widget.name, image: true, child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: widget.maler(_wo))));
    if (widget.still) return bild;
    return Listener(
      onPointerDown: (e) => _wo.value = e.localPosition,
      onPointerMove: (e) => _wo.value = e.localPosition,
      child: MouseRegion(onHover: (PointerHoverEvent e) => _wo.value = e.localPosition, onExit: (_) => _wo.value = null, child: bild),
    );
  }
}

/// Kurven ueber der Frequenz. Die letzte Linie, die kein Geist ist, ist die Hauptlinie.
class Kurvenbild extends StatelessWidget {
  final List<Linie> linien;
  final String ansicht;
  final (double, double) bereich;
  final double? xmax, f3;

  /// Was begrenzt den Maximalpegel: Frequenzen und Index 0 Hub, 1 Waerme, 2 Endstufe.
  final (List<double>, List<int>)? grenze;
  final int glaettung;
  final bool vergleich, still;

  /// Zeiger, den sich Diagramme mit gleicher Frequenzachse teilen.
  final ValueNotifier<Offset?>? zeiger;
  const Kurvenbild(this.linien, this.ansicht, this.bereich, {super.key, this.zeiger, this.xmax, this.f3, this.grenze, this.glaettung = 0, this.vergleich = false, this.still = false});
  @override
  Widget build(BuildContext context) => _Zeigerfeld((z) => _Kurvenmaler(this, z), tr('{0} über der Frequenz', [ansichten[ansicht]!.name]), still: still, zeiger: zeiger);
}

class _Kurvenmaler extends CustomPainter {
  final Kurvenbild b;
  final ValueNotifier<Offset?> zeiger;
  _Kurvenmaler(this.b, this.zeiger) : super(repaint: zeiger);
  @override
  bool shouldRepaint(_Kurvenmaler a) => true;

  @override
  void paint(Canvas c, Size g) {
    final W = g.width, H = g.height;
    if (W < 120 || H < 70) return;
    final a = ansichten[b.ansicht]!, r = b.bereich, lim = b.ansicht == 'max' ? b.grenze : null, dB = a.istDb, phase = a.art == Achse.phase || a.art == Achse.zPhase;
    final unten = H - (lim != null ? 50 : 30), pw = W - _l - _r, rechts = W - _r;
    double X(double f) => _l + m.log(f / r.$1) / m.log(r.$2 / r.$1) * pw;
    final haupt = [for (final l in b.linien) if (!l.geist) l];
    var mn = double.infinity, mx = -double.infinity;
    for (final l in haupt) {
      for (var i = 0; i < l.p.x.length; i++) {
        final v = l.p.y[i];
        if (l.p.x[i] < r.$1 * .999 || l.p.x[i] > r.$2 * 1.001 || !v.isFinite) continue;
        mn = m.min(mn, v);
        mx = m.max(mx, v);
      }
    }
    if (!mn.isFinite) {
      mn = 0;
      mx = 1;
    }
    final (lo, hi, st) = achse(a, b.ansicht, mn, mx, xmax: b.xmax);
    double Y(double v) => _t + (hi - v) / (hi - lo) * (unten - _t);
    double klemm(double v) => v.clamp(lo - (hi - lo), hi + (hi - lo));
    final feld = Rect.fromLTRB(_l, _t, rechts, unten);

    // Marken unter dem Raster
    if (b.ansicht == 'x' && b.xmax != null && b.xmax! <= hi) {
      c.drawRect(Rect.fromLTRB(_l, _t, rechts, Y(b.xmax!)), Paint()..color = F.gelb.withValues(alpha: .07));
      _strecke(c, _l, Y(b.xmax!), rechts, Y(b.xmax!), _strich(F.gelb), luecke: (6, 4));
    }
    final richt = <Grenzlinie>[];
    c.save();
    c.clipRect(feld);
    for (final g in grenzlinien(b.ansicht)) {
      final p = Path();
      var an = false, zu = false;
      for (var i = 0; i <= 200; i++) {
        final f = r.$1 * m.pow(r.$2 / r.$1, i / 200).toDouble(), v = g.$3(f);
        if (v == null) {
          an = false;
          continue;
        }
        if (v >= lo && v <= hi) zu = true;
        an ? p.lineTo(X(f), Y(klemm(v))) : p.moveTo(X(f), Y(klemm(v)));
        an = true;
      }
      if (!zu) continue;
      richt.add(g);
      _gestrichelt(c, p, _strich(g.$2), 6, 4);
    }
    c.restore();
    final f3 = b.ansicht == 'spl' && b.f3 != null && b.f3! > r.$1 && b.f3! < r.$2 ? b.f3 : null;
    if (f3 != null) c.drawRect(Rect.fromLTRB(_l, _t, X(f3), unten), Paint()..color = const Color(0x38000000));

    // Raster: Hauptlinien mit Zahl, dazwischen eine halbe Teilung, an der Frequenzachse jede Ziffer einer Dekade
    final stellenY = st < .01 ? 3 : st < .1 ? 2 : st < 1 ? 1 : 0, halb = (unten - _t) / ((hi - lo) / st) > 34, n = ((hi - lo) / st).round();
    for (var i = 0; i <= n; i++) {
      final v = lo + i * st, y = Y(v);
      if (i > 0 && i < n) c.drawLine(Offset(_l, y), Offset(rechts, y), _strich(_rasterHaupt));
      if (halb && i < n) c.drawLine(Offset(_l, Y(v + st / 2)), Offset(rechts, Y(v + st / 2)), _strich(_rasterFein));
      c.drawLine(Offset(_l - 4, y), Offset(_l, y), _strich(_marke));
      _text(c, fmt(v, stellenY), _l - 8, y + 4, an: _An.rechts);
    }
    for (var d = 10; d <= 10000; d *= 10) {
      for (var k = 1; k < 10; k++) {
        final f = (d * k).toDouble();
        if (f < r.$1 || f > r.$2) continue;
        if (f > r.$1 && f < r.$2) c.drawLine(Offset(X(f), _t), Offset(X(f), unten), _strich(k == 1 ? _rasterHaupt : _rasterFein));
        c.drawLine(Offset(X(f), unten), Offset(X(f), unten + (k == 1 || k == 2 || k == 5 ? 5 : 3)), _strich(_marke));
      }
    }
    c.drawLine(Offset(rechts, unten), Offset(rechts, unten + 5), _strich(_marke));
    final belegt = <(double, double)>[];
    for (final f in [r.$2, r.$1, 100.0, 1000.0, 50.0, 20.0, 200.0, 500.0, 30.0, 300.0, 40.0, 400.0, 60.0, 80.0, 600.0, 800.0, 70.0, 700.0, 10000.0, 2000.0, 5000.0, 3000.0]) {
      if (f < r.$1 || f > r.$2) continue;
      final s = _hz(f, r.$2), w = _breite(s), x = m.min(X(f), W - 3 - w / 2);
      if (belegt.any((u) => (u.$1 - x).abs() < (u.$2 + w) / 2 + 9)) continue;
      belegt.add((x, w));
      _text(c, s, x, H - 9, an: _An.mitte);
    }
    if (phase || lo < 0 && !dB) c.drawLine(Offset(_l, Y(0)), Offset(rechts, Y(0)), _strich(const Color(0x4DFFFFFF)));
    c.drawRect(feld, _strich(_rahmen));

    // Kurven
    c.save();
    c.clipRect(feld);
    for (final l in b.linien) {
      final p = Path();
      var an = false, alt = 0.0;
      for (var i = 0; i < l.p.x.length; i++) {
        final f = l.p.x[i], v = l.p.y[i];
        if (phase && (v - alt).abs() > 180) an = false; // Sprung von 180 auf -180 nicht verbinden
        alt = v;
        if (f < r.$1 * .999 || f > r.$2 * 1.001 || !v.isFinite) {
          an = false;
          continue;
        }
        an ? p.lineTo(X(f), Y(klemm(v))) : p.moveTo(X(f), Y(klemm(v)));
        an = true;
      }
      final s = _strich(l.farbe.withValues(alpha: l.deckung), l.geist ? 1.2 : l.breite)..strokeJoin = StrokeJoin.round;
      l.gestrichelt ? _gestrichelt(c, p, s, 6, 4) : c.drawPath(p, s);
    }
    c.restore();

    // Kopfstreifen
    final kopf = a.achse + (b.glaettung > 0 && dB ? tr(', 1/{0} Okt.', [b.glaettung]) : ''), kopfEnde = 6 + _breite(kopf) + 10;
    void Function()? marke;
    var markeEnde = 0.0;
    if (b.ansicht == 'x' && b.xmax != null && b.xmax! <= hi) {
      final s = tr('Xmax {0} mm', [fmt(b.xmax, 1)]);
      markeEnde = kopfEnde + 18 + _breite(s);
      marke = () {
        _strecke(c, kopfEnde, 17, kopfEnde + 12, 17, _strich(F.gelb), luecke: (5, 2));
        _text(c, s, kopfEnde + 18, 21, farbe: F.gelb);
      };
    }
    if (richt.isNotEmpty) {
      // Nur so viele Namen, wie in den Kopf passen
      final teile = <(double, Grenzlinie)>[];
      var x = kopfEnde;
      for (final g in richt) {
        final w = 18 + _breite(g.$1);
        if (x + w > W - 4) break;
        teile.add((x, g));
        x += w + 14;
      }
      markeEnde = x - 14;
      if (teile.isNotEmpty) marke = () {
        for (final (x, g) in teile) {
          _strecke(c, x, 17, x + 12, 17, _strich(g.$2), luecke: (5, 2));
          _text(c, g.$1, x + 18, 21, farbe: g.$2);
        }
      };
    }
    if (f3 != null) {
      final x = X(f3), s = tr('−3 dB bei {0} Hz', [fmt(f3, 0)]), w = _breite(s, fett), y = haupt.isEmpty ? null : _wert(haupt.last.p, f3), x0 = m.max(kopfEnde, m.min(rechts - w, x - w / 2));
      _strecke(c, x, _t, x, unten, _strich(F.t2), luecke: (3, 4));
      if (y != null) {
        c.drawCircle(Offset(x, Y(klemm(y))), 3.5, Paint()..color = _tinte);
        c.drawCircle(Offset(x, Y(klemm(y))), 3.5, _strich(F.t1, 1.6));
      }
      markeEnde = x0 + w;
      marke = () {
        c.drawLine(Offset(x, _t), Offset(x, _t - 5), _strich(F.t2));
        _text(c, s, x0, 21, farbe: F.t1, staerke: fett);
      };
    }
    // Was begrenzt den Maximalpegel: eigene Spur unter dem Raster
    if (lim != null) {
      final farben = [F.gelb, F.waerme, F.grau], namen = [tr('Hub'), tr('Wärme'), tr('Endstufe')];
      final (f, g) = lim;
      for (var i = 0; i < f.length;) {
        var j = i;
        while (j + 1 < f.length && g[j + 1] == g[i]) j++;
        final x0 = X(f[i]), x1 = X(f[m.min(j + 1, f.length - 1)]);
        c.drawRect(Rect.fromLTWH(x0, unten + 7, m.max(1, x1 - x0), 15), Paint()..color = farben[g[i]].withValues(alpha: .9));
        if (x1 - x0 > _breite(namen[g[i]], fett, 11) + 8) _text(c, namen[g[i]], (x0 + x1) / 2, unten + 18.5, an: _An.mitte, farbe: _tinte, staerke: fett, groesse: 11);
        i = j + 1;
      }
    }

    // Ablesen
    final h = zeiger.value?.dx;
    if (h == null || b.still || h < _l - 8 || h > rechts + 8) {
      _text(c, kopf, 6, 21);
      marke?.call();
      return;
    }
    final f = (r.$1 * m.pow(r.$2 / r.$1, (h - _l) / pw)).clamp(r.$1, r.$2).toDouble(), x = X(f);
    var zeilen = [
      for (final l in haupt)
        if (_wert(l.p, f) case final v? when v.isFinite) (l, v),
    ];
    if (!b.vergleich) zeilen = zeilen.reversed.toList();
    var e = rechts;
    for (final (l, v) in zeilen.reversed) {
      final s = fmt(v, a.stellen) + (zeilen.length > 1 || a.einheit.isEmpty ? '' : ' ${a.einheit}'), w = _breite(s, fett) + 13;
      if (e - w < (zeilen.length > 3 ? 6 : kopfEnde)) break;
      e -= w;
      c.drawLine(Offset(e, 17), Offset(e + 8, 17), _strich(l.farbe, 3));
      _text(c, s, e + 12, 21, farbe: F.t1, staerke: fett);
      e -= 12;
    }
    if (e >= kopfEnde) _text(c, kopf, 6, 21);
    if (marke != null && markeEnde + 10 < e) marke();
    c.drawLine(Offset(x, _t), Offset(x, unten), _strich(F.t1.withValues(alpha: .55)));
    for (final (l, v) in zeilen) {
      if (v < lo || v > hi) continue;
      c.drawCircle(Offset(x, Y(v)), 4, Paint()..color = l.farbe);
      c.drawCircle(Offset(x, Y(v)), 4, _strich(_tinte, 1.5));
    }
    final fs = '${fmt(f, f < 100 ? 1 : 0)} Hz', fw = _breite(fs, fett) + 14, fx = (x - fw / 2).clamp(2.0, W - fw - 2);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(fx, H - 24, fw, 20), const Radius.circular(4)), Paint()..color = F.t1);
    _text(c, fs, fx + fw / 2, H - 10, an: _An.mitte, farbe: _tinte, staerke: fett);
  }
}

/// Impuls- und Sprungantwort ueber der Zeit.
class Zeitbild extends StatelessWidget {
  final ({List<double> t, List<double> impuls, List<double> sprung}) q;
  const Zeitbild(this.q, {super.key});
  @override
  Widget build(BuildContext context) => _Zeigerfeld((z) => _Zeitmaler(q, z), tr('Impuls- und Sprungantwort über der Zeit'));
}

class _Zeitmaler extends CustomPainter {
  final ({List<double> t, List<double> impuls, List<double> sprung}) q;
  final ValueNotifier<Offset?> zeiger;
  _Zeitmaler(this.q, this.zeiger) : super(repaint: zeiger);
  @override
  bool shouldRepaint(_Zeitmaler a) => a.q != q;
  @override
  void paint(Canvas c, Size g) {
    final W = g.width, H = g.height, unten = H - 30, rechts = W - _r;
    if (W < 120 || H < 70) return;
    const t0 = -10.0, t1 = 100.0;
    double X(double t) => _l + (t - t0) / (t1 - t0) * (rechts - _l);
    double Y(double v) => _t + (110 - v) / 220 * (unten - _t);
    for (var v = -100.0; v <= 100; v += 50) {
      c.drawLine(Offset(_l, Y(v)), Offset(rechts, Y(v)), _strich(v == 0 ? const Color(0x4DFFFFFF) : const Color(0x1AFFFFFF)));
      _text(c, fmt(v, 0), _l - 8, Y(v) + 4, an: _An.rechts);
    }
    for (var t = 0.0; t <= t1; t += W < 520 ? 20 : 10) {
      c.drawLine(Offset(X(t), _t), Offset(X(t), unten), _strich(const Color(0x1AFFFFFF)));
      final s = fmt(t, 0) + (t == t1 ? ' ms' : '');
      _text(c, s, m.min(X(t), W - 3 - _breite(s) / 2), H - 9, an: _An.mitte);
    }
    final feld = Rect.fromLTRB(_l, _t, rechts, unten);
    c.drawRect(feld, _strich(_rahmen));
    c.save();
    c.clipRect(feld);
    for (final (y, f, w) in [(q.sprung, F.gelb, 1.6), (q.impuls, F.blau, 2.0)]) {
      final p = Path();
      var an = false;
      for (var i = 0; i < q.t.length; i++) {
        if (q.t[i] < t0 || q.t[i] > t1) continue;
        an ? p.lineTo(X(q.t[i]), Y(y[i])) : p.moveTo(X(q.t[i]), Y(y[i]));
        an = true;
      }
      c.drawPath(p, _strich(f, w)..strokeJoin = StrokeJoin.round);
    }
    c.restore();
    final h = zeiger.value?.dx;
    if (h == null || h < _l || h > rechts) {
      _text(c, tr('Antwort in % vom Höchstwert'), 6, 21);
      return;
    }
    final t = t0 + (h - _l) / (rechts - _l) * (t1 - t0), i = q.t.indexWhere((x) => x >= t);
    if (i < 0) return;
    _text(c, tr('{0} ms: Impuls {1} %, Sprung {2} %', [fmt(t, 1), fmt(q.impuls[i], 0), fmt(q.sprung[i], 0)]), 6, 21, farbe: F.t1, staerke: fett);
    c.drawLine(Offset(h, _t), Offset(h, unten), _strich(F.t1.withValues(alpha: .55)));
  }
}

const _stufen = [Color(0xFF131315), Color(0xFF1C2E54), Color(0xFF3A68B0), Color(0xFF7AACEC), Color(0xFFECF3FC)];
Color _farbe(double u) {
  final q = u.clamp(0.0, .9999) * 4, i = q.floor();
  return Color.lerp(_stufen[i], _stufen[i + 1], q - i)!;
}

/// Farbkarte ueber der Frequenz (waagrecht) und Zeit oder Winkel (senkrecht): 0 dB hell, -[tiefe] dB dunkel.
class Farbkarte extends StatelessWidget {
  final (double, double) bereich;
  final double y0, y1, teil, tiefe;
  final String kopf, einheit;

  /// Pegel (dB) an Frequenz und senkrechtem Wert.
  final double Function(double f, double y) wert;
  const Farbkarte(this.wert, {super.key, required this.bereich, required this.y0, required this.y1, required this.teil, required this.tiefe, required this.kopf, required this.einheit});
  @override
  Widget build(BuildContext context) => _Zeigerfeld((z) => _Kartenmaler(this, z), kopf);
}

class _Kartenmaler extends CustomPainter {
  final Farbkarte k;
  final ValueNotifier<Offset?> zeiger;
  ui.Vertices? _netz;
  Size? _fuer;
  _Kartenmaler(this.k, this.zeiger) : super(repaint: zeiger);
  @override
  bool shouldRepaint(_Kartenmaler a) => true;

  /// Gitter mit einer Farbe je Ecke, dazwischen verlaeuft sie.
  ui.Vertices _gitter(Rect r) {
    final (von, bis) = k.bereich;
    final nx = m.min(220, r.width ~/ 2), ny = m.min(120, r.height ~/ 2), orte = <Offset>[], farben = <Color>[], ecken = <int>[];
    for (var j = 0; j <= ny; j++) {
      for (var i = 0; i <= nx; i++) {
        orte.add(Offset(r.left + r.width * i / nx, r.top + r.height * j / ny));
        farben.add(_farbe(1 + k.wert(von * m.pow(bis / von, i / nx), k.y0 + (k.y1 - k.y0) * j / ny) / k.tiefe));
        if (i < nx && j < ny) {
          final a = j * (nx + 1) + i;
          ecken.addAll([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]);
        }
      }
    }
    return ui.Vertices(ui.VertexMode.triangles, orte, colors: farben, indices: ecken);
  }

  @override
  void paint(Canvas c, Size g) {
    final W = g.width, H = g.height, unten = H - 30, rechts = W - _r;
    if (W < 120 || H < 70) return;
    final feld = Rect.fromLTRB(_l, _t, rechts, unten), r = k.bereich;
    double X(double f) => _l + m.log(f / r.$1) / m.log(r.$2 / r.$1) * feld.width;
    double Y(double v) => _t + (v - k.y0) / (k.y1 - k.y0) * feld.height;
    if (_fuer != g) {
      _netz = _gitter(feld);
      _fuer = g;
    }
    c.drawVertices(_netz!, BlendMode.dst, Paint());
    c.drawRect(feld, _strich(_rahmen));
    for (var v = (k.y0 / k.teil).ceil() * k.teil; v <= k.y1; v += k.teil) {
      _text(c, fmt(v, 0), _l - 8, Y(v) + 4, an: _An.rechts);
      c.drawLine(Offset(_l - 4, Y(v)), Offset(_l, Y(v)), _strich(_marke));
    }
    final belegt = <(double, double)>[];
    for (final f in [r.$2, r.$1, 100.0, 1000.0, 10000.0, 20.0, 50.0, 200.0, 500.0, 2000.0, 5000.0, 10.0]) {
      if (f < r.$1 || f > r.$2) continue;
      c.drawLine(Offset(X(f), unten), Offset(X(f), unten + 5), _strich(_marke));
      final s = _hz(f, r.$2), w = _breite(s), x = m.min(X(f), W - 3 - w / 2);
      if (belegt.any((u) => (u.$1 - x).abs() < (u.$2 + w) / 2 + 9)) continue;
      belegt.add((x, w));
      _text(c, s, x, H - 9, an: _An.mitte);
    }
    if (W > 480) {
      final x = rechts - 150, b = Rect.fromLTWH(x, 11, 110, 11);
      _text(c, fmt(-k.tiefe, 0), x - 8, 21, an: _An.rechts);
      c.drawRect(b, Paint()..shader = ui.Gradient.linear(b.centerLeft, b.centerRight, _stufen, const [0, .25, .5, .75, 1]));
      c.drawRect(b, _strich(_rahmen));
      _text(c, '0 dB', x + 116, 21);
    }
    final z = zeiger.value;
    if (z == null || !feld.contains(z)) {
      _text(c, k.kopf, 6, 21);
      return;
    }
    final f = r.$1 * m.pow(r.$2 / r.$1, (z.dx - _l) / feld.width), y = k.y0 + (z.dy - _t) / feld.height * (k.y1 - k.y0);
    _text(c, '${fmt(f, 0)} Hz, ${fmt(y, 0)}${k.einheit == '°' ? '°' : ' ${k.einheit}'}: ${fmt(k.wert(f, y), 1)} dB', 6, 21, farbe: F.t1, staerke: fett);
    c.drawLine(Offset(z.dx, _t), Offset(z.dx, unten), _strich(F.t1.withValues(alpha: .5)));
    c.drawLine(Offset(_l, z.dy), Offset(rechts, z.dy), _strich(F.t1.withValues(alpha: .5)));
  }
}

/// Einfache Zeichnung ueber dem Weg: Flaechenverlauf eines Horns.
class Wegbild extends StatelessWidget {
  final List<List<(double, double, int)>> verlaeufe;
  const Wegbild(this.verlaeufe, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(label: tr('Fläche über dem Weg'), image: true, child: CustomPaint(size: Size.infinite, painter: _Wegmaler(verlaeufe)));
}

class _Wegmaler extends CustomPainter {
  final List<List<(double, double, int)>> v;
  _Wegmaler(this.v);
  @override
  bool shouldRepaint(_Wegmaler a) => true;
  @override
  void paint(Canvas c, Size g) {
    final alle = v.expand((x) => x), xm = alle.map((p) => p.$1).reduce(m.max), ym = alle.map((p) => p.$2).reduce(m.max) * 1.1, W = g.width, H = g.height;
    double X(double x) => 56 + x / xm * (W - 76);
    double Y(double y) => H - 24 - y / ym * (H - 50);
    final sx = teilung(0, xm), sy = teilung(0, ym, 3);
    for (var y = 0.0; y <= ym; y += sy) {
      c.drawLine(Offset(56, Y(y)), Offset(W - 20, Y(y)), _strich(const Color(0x1AFFFFFF)));
      _text(c, fmt(y, 0), 48, Y(y) + 4, an: _An.rechts);
    }
    for (var x = 0.0; x <= xm * 1.001; x += sx) _text(c, fmt(x, 0), X(x), H - 7, an: _An.mitte);
    _text(c, tr('Fläche in cm² über dem Weg in cm'), 6, 16);
    for (final (i, l) in v.indexed) c.drawPath(Path()..addPolygon([for (final p in l) Offset(X(p.$1), Y(p.$2))], false), _strich(kurvenFarben[i], 2));
  }
}
