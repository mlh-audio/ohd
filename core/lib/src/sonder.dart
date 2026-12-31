/// Bessel- und Struve-Funktionen fuer x > 0, auf etwa 1e-15 genau. Koeffizienten: werkzeug/sonder_erzeugen.py.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'sonder_zahlen.dart';

/// Tschebyscheff-Reihe an der Stelle t (Clenshaw).
@pragma('vm:prefer-inline')
double _reihe(List<double> c, double t) {
  final t2 = 2 * t;
  var b1 = 0.0, b2 = 0.0;
  for (var i = c.length - 1; i > 0; i--) {
    final b = t2 * b1 - b2 + c[i];
    b2 = b1;
    b1 = b;
  }
  return t * b1 - b2 + c[0];
}

const _zweiDurchPi = 2 / m.pi;

/// J0, J1, Y0, Y1 an der Stelle [x] nach [aus] ab [o].
void bessel4(double x, Float64List aus, int o) {
  if (x <= 8) {
    final t = x * x / 32 - 1, l = _zweiDurchPi * m.log(x);
    final j0 = _reihe(j0k, t), j1 = x * _reihe(j1k, t);
    aus[o] = j0;
    aus[o + 1] = j1;
    aus[o + 2] = _reihe(y0k, t) + l * j0;
    aus[o + 3] = x * _reihe(y1k, t) + l * j1 - _zweiDurchPi / x;
    return;
  }
  final i = 1 / x, t = 128 * i * i - 1, n = m.sqrt(i / m.pi), s = m.sin(x), c = m.cos(x);
  final p0 = _reihe(p0g, t), q0 = _reihe(q0g, t) * i, p1 = _reihe(p1g, t), q1 = _reihe(q1g, t) * i;
  final a = c + s, b = s - c; // Wurzel 2 mal cos und sin von x - pi/4; bei x - 3 pi/4 sind es b und -a
  aus[o] = n * (p0 * a - q0 * b);
  aus[o + 1] = n * (p1 * b + q1 * a);
  aus[o + 2] = n * (p0 * b + q0 * a);
  aus[o + 3] = n * (q1 * b - p1 * a);
}

final _b4 = Float64List(4);

double besselJ1(double x) {
  if (x <= 8) return x * _reihe(j1k, x * x / 32 - 1);
  bessel4(x, _b4, 0);
  return _b4[1];
}

double struveH1(double x) {
  if (x <= 8) return x * x * _reihe(h1k, x * x / 32 - 1);
  bessel4(x, _b4, 0);
  return _b4[3] + _zweiDurchPi * _reihe(h1g, 128 / (x * x) - 1);
}

/// Strahlungsimpedanz eines runden Kolbens in der Wand, bezogen auf rho c / S: (1 - 2 J1(x)/x, 2 H1(x)/x), x = 2 k a.
(double, double) kolben(double x) {
  if (x <= 8) {
    final t = x * x / 32 - 1;
    return (x * x * _reihe(kolbenRk, t), 2 * x * _reihe(h1k, t));
  }
  bessel4(x, _b4, 0);
  final i = 2 / x;
  return (1 - i * _b4[1], i * (_b4[3] + _zweiDurchPi * _reihe(h1g, 128 / (x * x) - 1)));
}
