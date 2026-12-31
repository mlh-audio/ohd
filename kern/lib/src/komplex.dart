/// Kleine komplexe Zahl. Fuer alles, was nicht in der inneren Schleife des Loesers liegt.
library;

import 'dart:math' as m;

final class Komplex {
  final double re, im;
  const Komplex(this.re, [this.im = 0]);
  static const null_ = Komplex(0), eins = Komplex(1), j = Komplex(0, 1);

  Komplex operator +(Komplex o) => Komplex(re + o.re, im + o.im);
  Komplex operator -(Komplex o) => Komplex(re - o.re, im - o.im);
  Komplex operator *(Komplex o) => Komplex(re * o.re - im * o.im, re * o.im + im * o.re);
  Komplex operator /(Komplex o) {
    final n = o.re * o.re + o.im * o.im;
    return Komplex((re * o.re + im * o.im) / n, (im * o.re - re * o.im) / n);
  }

  Komplex mal(double s) => Komplex(re * s, im * s);
  double get betrag => m.sqrt(re * re + im * im);
  double get winkel => m.atan2(im, re);

  Komplex get wurzel {
    final (a, b) = cwurzel(re, im);
    return Komplex(a, b);
  }

  @override
  String toString() => '($re, $im)';
}

@pragma('vm:prefer-inline')
(double, double) cdiv(double a, double b, double c, double d) {
  final n = 1 / (c * c + d * d);
  return ((a * c + b * d) * n, (b * c - a * d) * n);
}

/// Hauptwert der Wurzel (Realteil >= 0).
@pragma('vm:prefer-inline')
(double, double) cwurzel(double a, double b) {
  final r = m.sqrt(a * a + b * b);
  if (r == 0) return (0, 0);
  final t = m.sqrt((r + a.abs()) / 2);
  return a >= 0 ? (t, b / (2 * t)) : (b.abs() / (2 * t), b < 0 ? -t : t);
}

double log10(double x) => m.log(x) * m.log10e;
double cosh(double x) => (m.exp(x) + m.exp(-x)) / 2;
double sinh(double x) => x.abs() < .1 ? x * (1 + x * x / 6 * (1 + x * x / 20 * (1 + x * x / 42 * (1 + x * x / 72)))) : (m.exp(x) - m.exp(-x)) / 2;
