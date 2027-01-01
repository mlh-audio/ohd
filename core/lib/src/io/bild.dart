/// Diagramm (PNG) aus Kurven, ohne fremde Bibliothek: Pegel, Maximalpegel, Impedanz, Hub.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;
import 'dart:typed_data';

import '../loeser.dart';
import '../text.dart';
import 'schrift.dart' as s;

const farben = [0x2a6fdb, 0xd9622b, 0x1a936f, 0x8e44ad, 0xb8860b, 0x444444];
const _dunkel = 0x222222;

final class _Schrift {
  final int hoehe;
  final List<int> breiten;
  final Uint8List bilder;
  final _start = <int, int>{};
  _Schrift(this.hoehe, this.breiten, String daten) : bilder = Uint8List.fromList(zlib.decode(base64.decode(daten))) {
    var p = 0;
    for (final (i, z) in s.zeichen.runes.indexed) {
      _start[z] = p << 8 | i;
      p += (breiten[i] + 2) * hoehe;
    }
  }
  int _finde(int z) => _start[z] ?? _start[63]!;
  int breite(String t) => t.runes.fold(0, (a, z) => a + breiten[_finde(z) & 255]);
}

final _klein = _Schrift(s.kleinHoehe, s.kleinBreiten, s.kleinBilder), _fett = _Schrift(s.fettHoehe, s.fettBreiten, s.fettBilder);

final class _Flaeche {
  final int b, h;
  final Uint8List px;
  _Flaeche(this.b, this.h) : px = Uint8List(b * h * 3)..fillRange(0, b * h * 3, 255);

  void punkt(int x, int y, int farbe, double a) {
    if (x < 0 || y < 0 || x >= b || y >= h || a <= 0) return;
    final i = (y * b + x) * 3, k = m.min(1.0, a);
    for (var j = 0; j < 3; j++) px[i + j] = (px[i + j] * (1 - k) + ((farbe >> (16 - 8 * j)) & 255) * k).round();
  }

  void text(String t, int x, int y, _Schrift f, [int farbe = _dunkel]) {
    for (final z in t.runes) {
      final e = f._finde(z), w = f.breiten[e & 255], p = e >> 8;
      for (var j = 0; j < f.hoehe; j++) for (var i = 0; i < w + 2; i++) punkt(x + i - 1, y + j, farbe, f.bilder[p + j * (w + 2) + i] / 255);
      x += w;
    }
  }

  /// Linienzug mit weichen Raendern. Nur zwischen [x0] und [x1], [y0] und [y1].
  void linie(List<(double, double)> p, int farbe, double dicke, int x0, int y0, int x1, int y1) {
    final deck = Float32List((x1 - x0 + 1) * (y1 - y0 + 1)), r = dicke / 2 + .5;
    for (var k = 1; k < p.length; k++) {
      final (ax, ay) = p[k - 1];
      final (bx, by) = p[k];
      final dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy;
      for (var x = m.max(x0, (m.min(ax, bx) - r).floor()); x <= m.min(x1, (m.max(ax, bx) + r).ceil()); x++) {
        // Nur der Streifen um die Linie, sonst dauern steile Stuecke lange
        var u = m.min(ay, by), o = m.max(ay, by);
        if (dx.abs() > 1e-9) {
          final a = ay + dy * ((x - r - ax) / dx).clamp(0, 1), b = ay + dy * ((x + r - ax) / dx).clamp(0, 1);
          u = m.min(a, b);
          o = m.max(a, b);
        }
        for (var y = m.max(y0, (u - r).floor()); y <= m.min(y1, (o + r).ceil()); y++) {
          final t = l2 == 0 ? 0.0 : (((x - ax) * dx + (y - ay) * dy) / l2).clamp(0.0, 1.0), ex = x - ax - t * dx, ey = y - ay - t * dy, a = r - m.sqrt(ex * ex + ey * ey), i = (y - y0) * (x1 - x0 + 1) + x - x0;
          if (a > deck[i]) deck[i] = a;
        }
      }
    }
    for (var y = y0; y <= y1; y++) for (var x = x0; x <= x1; x++) punkt(x, y, farbe, deck[(y - y0) * (x1 - x0 + 1) + x - x0]);
  }

  void senkrecht(int x, int y0, int y1, int farbe) {
    for (var y = y0; y <= y1; y++) punkt(x, y, farbe, 1);
  }

  void waagrecht(int y, int x0, int x1, int farbe) {
    for (var x = x0; x <= x1; x++) punkt(x, y, farbe, 1);
  }

  Uint8List png() {
    final roh = Uint8List((b * 3 + 1) * h), out = BytesBuilder()..add(const [137, 80, 78, 71, 13, 10, 26, 10]);
    for (var y = 0; y < h; y++) roh.setRange(y * (b * 3 + 1) + 1, (y + 1) * (b * 3 + 1), px, y * b * 3);
    void stueck(String art, List<int> d) {
      final x = [...ascii.encode(art), ...d];
      out
        ..add(_vier(d.length))
        ..add(x)
        ..add(_vier(_crc(x)));
    }

    stueck('IHDR', [..._vier(b), ..._vier(h), 8, 2, 0, 0, 0]);
    stueck('IDAT', zlib.encode(roh));
    stueck('IEND', const []);
    return out.takeBytes();
  }
}

List<int> _vier(int x) => [x >> 24 & 255, x >> 16 & 255, x >> 8 & 255, x & 255];
int _crc(List<int> d) {
  var c = 0xffffffff;
  for (final x in d) {
    c ^= x;
    for (var i = 0; i < 8; i++) c = c & 1 == 1 ? c >> 1 ^ 0xedb88320 : c >> 1;
  }
  return c ^ 0xffffffff;
}

/// Glatter Schritt fuer hoechstens [n] Teilstriche.
double _schritt(double spanne, int n) {
  final r = spanne / n, e = m.pow(10, (m.log(r) / m.ln10).floor()).toDouble();
  return e * [1, 2, 5, 10].firstWhere((x) => x * e >= r * .999999);
}

Uint8List zeichne(List<(String, Kurven)> reihen) {
  final g = _Flaeche(1320, 880), f = reihen.first.$2.f, lo = m.log(f.first), hi = m.log(f.last);
  g.text(kuerze(reihen.length > 1 ? meldung('Vergleich') : reihen.first.$1, 90), 14, 12, _fett);
  g.text(meldung('simuliert (1D), nicht gemessen'), 14 + _fett.breite(kuerze(reihen.length > 1 ? meldung('Vergleich') : reihen.first.$1, 90)) + 24, 14, _klein, 0x666666);
  final felder = <(String, String, Float64List Function(Kurven), bool)>[
    (meldung('Pegel bei Kurvenspannung'), 'dB, 1 m', (k) => k.spl, true), (meldung('Maximalpegel (Hub, Wärme, Endstufe)'), 'dB, 1 m', (k) => k.splMax, true), //
    (meldung('Impedanz'), 'Ω', (k) => k.z, false), (meldung('Hub bei Kurvenspannung'), meldung('mm Spitze'), (k) => k.hub, false),
  ];
  for (final (n, (titel, einheit, wert, pegel)) in felder.indexed) {
    final x0 = 70 + n % 2 * 660, x1 = x0 + 560, y0 = 86 + n ~/ 2 * 410, y1 = y0 + 320;
    final oben = [for (final (_, k) in reihen) wert(k).where((x) => x.isFinite).fold(0.0, m.max)].reduce(m.max);
    final u = pegel ? oben - 42 : 0.0, o = pegel ? oben + 3 : m.max(oben * 1.05, 1e-6), st = _schritt(o - u, 8);
    double py(double v) => y1 - (v - u) / (o - u) * (y1 - y0);
    double px(double v) => x0 + (m.log(v) - lo) / (hi - lo) * (x1 - x0);
    g.text(titel, x0, y0 - 30, _fett);
    g.text(einheit, x1 - _klein.breite(einheit), y0 - 28, _klein, 0x666666);
    for (var i = (u / st).ceil(); i * st <= o; i++) {
      final y = py(i * st).round(), t = g6(double.parse((i * st).toStringAsPrecision(10)));
      g.waagrecht(y, x0, x1, 0xe6e6e6);
      g.text(t, x0 - 8 - _klein.breite(t), y - _klein.hoehe ~/ 2, _klein);
    }
    for (final t in const [2, 5, 10, 20, 30, 50, 100, 200, 300, 500, 1000, 2000, 5000, 10000, 20000]) {
      if (t < f.first || t > f.last) continue;
      final x = px(t.toDouble()).round();
      g.senkrecht(x, y0, y1, 0xe6e6e6);
      g.text('$t', x - _klein.breite('$t') ~/ 2, y1 + 6, _klein);
    }
    g
      ..senkrecht(x0, y0, y1, _dunkel)
      ..waagrecht(y1, x0, x1, _dunkel)
      ..text('Hz', x1 - _klein.breite('Hz'), y1 + 24, _klein, 0x666666);
    for (final (i, (_, k)) in reihen.indexed) {
      final w = wert(k);
      g.linie([for (var j = 0; j < f.length; j++) if (w[j].isFinite) (px(f[j]), py(w[j]).clamp(-1e5, 1e5))], farben[i % farben.length], 2.4, x0, y0, x1, y1);
    }
    if (n == 0 && reihen.length > 1) {
      // Legende unten rechts, dort liegen die Kurven selten
      final namen = [for (final (x, _) in reihen) kuerze(x, 40)], b = namen.map(_klein.breite).reduce(m.max), hz = _klein.hoehe + 2, lx = x1 - b - 46, ly = y1 - 10 - hz * namen.length;
      for (var y = ly - 4; y < y1 - 6; y++) for (var x = lx - 8; x < x1 - 2; x++) g.punkt(x, y, 0xffffff, .85);
      for (final (i, t) in namen.indexed) {
        final y = ly + i * hz;
        for (var q = -1; q < 2; q++) g.waagrecht(y + hz ~/ 2 + q, lx, lx + 24, farben[i % farben.length]);
        g.text(t, lx + 32, y, _klein);
      }
    }
  }
  return g.png();
}
