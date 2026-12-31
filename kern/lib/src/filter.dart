/// Aktive Filter vor der Endstufe: Hoch- und Tiefpass, Equalizer, Linkwitz-Transformation, Verstaerkung. Formeln aus Lehrbuechern.
library;

import 'dart:math' as m;

import 'komplex.dart';

/// a[0] + a[1] s + a[2] s^2 ...
Komplex _poly(List<double> a, Komplex s) {
  var r = Komplex.null_;
  for (final k in a.reversed) r = r * s + Komplex(k);
  return r;
}

double _fak(int n) => n < 2 ? 1 : n * _fak(n - 1);
List<double> _bessel(int n) => [for (var k = 0; k <= n; k++) _fak(2 * n - k) / (m.pow(2, n - k) * _fak(k) * _fak(n - k))];

final _besselW = <int, double>{};

/// Frequenz, bei der der Bessel-Tiefpass um 3 dB gefallen ist.
double _bw3(int n) => _besselW[n] ??= () {
      final a = _bessel(n);
      var lo = .1, hi = 10.0;
      for (var i = 0; i < 60; i++) {
        final z = (lo + hi) / 2;
        a[0] / _poly(a, Komplex(0, z)).betrag > m.sqrt1_2 ? lo = z : hi = z;
      }
      return lo;
    }();

/// Hornresp nennt beim Bessel-Filter die Frequenz, auf die sich die Flanken verlaengern, hier gilt der -3-dB-Punkt. -3-dB-Punkt = Faktor mal Hornresp-Wert.
double besselFaktor(int n) => _bw3(n) / m.pow(_bessel(n)[0], 1 / n);

/// Tiefpass mit Grenzfrequenz 1, [s] = normierte komplexe Frequenz. Mit 1/s wird daraus ein Hochpass.
Komplex _tief(String art, int n, double q, Komplex s) {
  switch (art) {
    case 'be':
      final a = _bessel(n);
      return Komplex(a[0]) / _poly(a, s.mal(_bw3(n)));
    case 'q':
      final h = Komplex.eins / _poly([1, 1 / q, 1], s);
      return n > 2 ? h * h : h;
    case 'lr':
      final h = _tief('bu', n ~/ 2, q, s);
      return h * h;
  }
  var h = Komplex.eins;
  if (n.isOdd) h = h / _poly([1, 1], s);
  for (var k = 1; k <= n ~/ 2; k++) h = h / _poly([1, 2 * m.sin((2 * k - 1) * m.pi / (2 * n)), 1], s);
  return h;
}

/// Glocke und Kuhschwanz, analoge Vorbilder nach dem RBJ-Kochbuch.
Komplex _eq(String art, double g, double q, Komplex s) {
  final A = m.pow(10, g / 40).toDouble(), r = m.sqrt(A);
  return switch (art) {
    'tief' => (_poly([A, r / q, 1], s) / _poly([1, r / q, A], s)).mal(A),
    'hoch' => (_poly([1, r / q, A], s) / _poly([A, r / q, 1], s)).mal(A),
    _ => _poly([1, A / q, 1], s) / _poly([1, 1 / (A * q), 1], s),
  };
}

double _d(Object? x) => (x as num).toDouble();
bool _an(Object? x) => x == true || x is num && x != 0;

bool filterWirkt(Map? F) =>
    F != null && (_d(F['hp']['f']) > 0 || _d(F['lp']['f']) > 0 || (F['eq'] as List).any((b) => _d(b['g']) != 0) || _an(F['lt']['an']) || _d(F['gain']) != 0);

/// Uebertragungsfunktion aus dem Block env.filter. null, wenn er ausgeschaltet ist oder nichts bewirkt.
Komplex Function(double)? filterAus(Map? F) {
  if (!filterWirkt(F) || !_an(F!['an'])) return null;
  final hp = F['hp'] as Map, lp = F['lp'] as Map, lt = F['lt'] as Map, fh = _d(hp['f']), fl = _d(lp['f']);
  final (ah, nh, qh) = (hp['art'] as String, _d(hp['n']).round(), _d(hp['q']));
  final (al, nl, ql) = (lp['art'] as String, _d(lp['n']).round(), _d(lp['q']));
  final eq = [for (final b in F['eq'] as List) if (_d(b['g']) != 0) (b['art'] as String, _d(b['f']), _d(b['g']), _d(b['q']))];
  final v = m.pow(10, _d(F['gain']) / 20).toDouble(), mitLt = _an(lt['an']);
  final f0 = _d(lt['f0']), q0 = _d(lt['q0']), fp = _d(lt['fp']), qp = _d(lt['qp']);
  return (f) {
    final s = Komplex(0, f);
    var h = Komplex(v);
    if (fh > 0) h = h * _tief(ah, nh, qh, Komplex(fh) / s);
    if (fl > 0) h = h * _tief(al, nl, ql, s.mal(1 / fl));
    for (final (art, fb, g, q) in eq) h = h * _eq(art, g, q, s.mal(1 / fb));
    if (mitLt) h = h * Komplex(f0 * f0 - f * f, f * f0 / q0) / Komplex(fp * fp - f * f, f * fp / qp);
    return h;
  };
}
