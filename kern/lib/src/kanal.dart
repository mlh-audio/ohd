/// Kanalstuecke, exakt geloest (Webster-Gleichung), auch mit Daemmstoff. Einheiten: SI.
///
/// Mit r = Wurzel(S) und psi = p r gilt psi'' + (k^2 - r''/r) psi = 0. Fuer Kegel, Exponential- und Hyperbelform ist r''/r konstant,
/// die Loesung also geschlossen. Bei linear wachsender Flaeche ("par") sind es Besselfunktionen, mit Daemmstoff eine Potenzreihe in
/// kurzen Schritten. Traktrix und OS-Waveguide bestehen aus vielen kurzen Exponentialstuecken.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'komplex.dart';
import 'sonder.dart';

/// Formwert der Hyperbel, wenn keiner angegeben ist.
const hypT = .6;

/// Ein Stueck Kanal. [par]: Flaeche linear von [a] nach [b]. Sonst [a], [da] = Wurzel(S) und Steigung am Anfang, [b], [db] am Ende, [m]^2 = r''/r.
final class Stueck {
  final bool par;
  final double a, da, b, db, m, L, fr;
  const Stueck.par(this.a, this.b, this.L, this.fr) : par = true, da = 0, db = 0, m = 0;
  const Stueck.r(this.a, this.da, this.b, this.db, this.m, this.L, this.fr) : par = false;
}

double _hypU(double g, double t) => m.log((g + m.sqrt(m.max(g * g - 1 + t * t, 0))) / (1 + t));

/// Abschnitt von [s1] nach [s2] (m^2) mit Laenge [L]. [fr]: Stroemungswiderstand des Daemmstoffs, [fa]: gefuellter Anteil in %, negativ = vom Ende her.
List<Stueck> abschnitt(String form, double s1, double s2, double L, {double t = hypT, double fr = 0, double fa = 100}) {
  if (!(L > 0)) return const [];
  final Stueck Function(double, double, double) st;
  switch (form) {
    case 'tra' || 'os':
      final p = profil(form, s1, s2, L);
      List<Stueck> teil(double x, double y, double f) {
        final n = m.max(1, (48 * (y - x)).round());
        return [
          for (var i = 0; i < n; i++)
            ...() {
              final a = x + (y - x) * i / n, b = x + (y - x) * (i + 1) / n, ra = p(a), rb = p(b);
              return abschnitt('exp', ra * ra, rb * rb, L * (b - a), fr: f);
            }(),
        ];
      }
      final q = fa.abs() / 100;
      if (!(fr > 0) || q == 0) return teil(0, 1, 0);
      if (q == 1) return teil(0, 1, fr);
      return fa > 0 ? [...teil(0, q, fr), ...teil(q, 1, 0)] : [...teil(0, 1 - q, 0), ...teil(1 - q, 1, fr)];
    case 'par':
      if (s1 == s2) return abschnitt('con', s1, s2, L, fr: fr, fa: fa);
      double p(double x) => s1 + (s2 - s1) * x;
      st = (x, y, f) => Stueck.par(p(x), p(y), L * (y - x), f);
    case 'exp':
      final r1 = m.sqrt(s1), mm = m.log(s2 / s1) / 2 / L;
      double r(double x) => r1 * m.exp(mm * L * x);
      st = (x, y, f) => Stueck.r(r(x), mm * r(x), r(y), mm * r(y), mm, L * (y - x), f);
    case 'hyp':
      final r1 = m.sqrt(s1), r2 = m.sqrt(s2), k = m.min(r1, r2), auf = r2 >= r1, mm = _hypU(m.max(r1, r2) / k, t) / L;
      double u(double x) => mm * L * (auf ? x : 1 - x);
      double r(double x) => k * (cosh(u(x)) + t * sinh(u(x)));
      double d(double x) => (auf ? 1 : -1) * k * mm * (sinh(u(x)) + t * cosh(u(x)));
      st = (x, y, f) => Stueck.r(r(x), d(x), r(y), d(y), mm, L * (y - x), f);
    default:
      final r1 = m.sqrt(s1), r2 = m.sqrt(s2), d = (r2 - r1) / L;
      double r(double x) => r1 + (r2 - r1) * x;
      st = (x, y, f) => Stueck.r(r(x), d, r(y), d, 0, L * (y - x), f);
  }
  final q = fa.abs() / 100;
  if (!(fr > 0) || q == 0) return [st(0, 1, 0)];
  if (q == 1) return [st(0, 1, fr)];
  return fa > 0 ? [st(0, q, fr), st(q, 1, 0)] : [st(0, 1 - q, 0), st(1 - q, 1, fr)];
}

/// Rohr mit gleichem Querschnitt.
List<Stueck> rohr(double s, double L, [double fr = 0]) => abschnitt('con', s, s, L, fr: fr);

// ---- Traktrix und OS-Waveguide
double _traX(double a, double r) {
  final q = m.sqrt(m.max(a * a - r * r, 0));
  return a * m.log((a + q) / r) - q;
}

/// Kuerzeste Laenge einer Traktrix zwischen zwei Flaechen. Ist der Abschnitt kuerzer, wird die Form gestaucht.
double traktrixMin(double s1, double s2) => _traX(m.sqrt(m.max(s1, s2) / m.pi), m.sqrt(m.min(s1, s2) / m.pi));

/// Wurzel der Flaeche ueber dem Weg 0..1. Bei der Traktrix wird der Oeffnungsradius der vollen Kurve so bestimmt, dass Anfang, Ende und
/// Laenge stimmen. OS (abgeplattetes Sphaeroid): r^2 = r1^2 + (x tan)^2.
double Function(double) profil(String form, double s1, double s2, double L) {
  final auf = s2 >= s1, k = m.sqrt(m.min(s1, s2) / m.pi), g = m.sqrt(m.max(s1, s2) / m.pi), w = m.sqrt(m.pi);
  double Function(double) r;
  if (form == 'os') {
    r = (x) => m.sqrt(k * k + x * x * (g * g - k * k));
  } else if (g / k < 1 + 1e-9) {
    r = (_) => k;
  } else {
    double l(double a) => _traX(a, k) - _traX(a, g);
    var lo = g, hi = 2 * g;
    if (l(g) < L) {
      while (l(hi) < L && hi < g * 1e6) hi *= 2;
      for (var i = 0; i < 80; i++) {
        final z = (lo + hi) / 2;
        l(z) < L ? lo = z : hi = z;
      }
    }
    final a = lo, x0 = _traX(a, k), T = l(a);
    r = (x) {
      if (x <= 0) return k;
      if (x >= 1) return g;
      var u = k, v = g;
      for (var i = 0; i < 50; i++) {
        final z = (u + v) / 2;
        x0 - _traX(a, z) < x * T ? u = z : v = z;
      }
      return (u + v) / 2;
    };
  }
  return (x) => w * r(auf ? x : 1 - x);
}

/// Inhalt eines Abschnitts in m^3.
double volumen(String form, double s1, double s2, double L, [double t = hypT]) {
  if (form == 'par' || s1 == s2) return (s1 + s2) / 2 * L;
  switch (form) {
    case 'exp':
      return L * (s2 - s1) / m.log(s2 / s1);
    case 'hyp':
      final k = m.min(s1, s2), u = _hypU(m.sqrt(m.max(s1, s2) / k), t), s = sinh(u);
      return k * L / u * ((1 - t * t) * u / 2 + (1 + t * t) * sinh(2 * u) / 4 + t * s * s);
    case 'tra' || 'os':
      final p = profil(form, s1, s2, L);
      var v = 0.0;
      for (var i = 0; i <= 64; i++) {
        final r = p(i / 64);
        v += r * r * (i % 64 != 0 ? (i.isOdd ? 4 : 2) : 1);
      }
      return v * L / 192;
  }
  return L / 3 * (s1 + s2 + m.sqrt(s1 * s2));
}

/// Daemmstoff nach D. K. Wilson (JASA 94, 1993; Appl. Acoust. 50, 1997): (k, wirksame Dichte), beide komplex.
(double, double, double, double) daemmstoff(double w, double c, double rho, double sigma) {
  final (a1, a2) = cwurzel(1, w * 2.1 * rho / sigma);
  final (b1, b2) = cwurzel(1, w * 3.1 * rho / sigma);
  final (r1, r2) = cdiv(rho * a1, rho * a2, a1 - 1, a2);
  final kk = rho * c * c;
  final (K1, K2) = cdiv(kk * b1, kk * b2, b1 + .403, b2);
  final (h1, h2) = cdiv(r1, r2, K1, K2);
  final (g1, g2) = cwurzel(h1, h2);
  return (w * g1, w * g2, r1, r2);
}

/// Uebertragung (p, U) am Anfang -> (p, U) am Ende fuer alle Frequenzen, U in Laufrichtung. Stuecke werden nacheinander angehaengt.
///
/// Ohne Daemmstoff sind A und D reell, B und C rein imaginaer: [re] haelt dann je Frequenz A, Im B, Im C, D. Mit Daemmstoff haelt [ko] vier
/// komplexe Zahlen. Starke Daempfung wuerde ueberlaufen, deshalb steht der gemeinsame Faktor exp([mass]) getrennt.
final class Kette {
  final Float64List w, re, ko, mass;
  final int F;
  bool komplex = false;
  final _b = Float64List(8), _r = Float64List(4), _k = Float64List(8);

  Kette(this.w) : F = w.length, re = Float64List(w.length * 4), ko = Float64List(w.length * 8), mass = Float64List(w.length);

  void rechne(List<Stueck> st, double c, double rho) {
    komplex = false;
    var erst = true;
    for (final s in st) {
      if (s.fr > 0) {
        if (!komplex) _zuKomplex(erst);
        s.par ? _parK(s, c, rho) : _rK(s, c, rho);
      } else {
        s.par ? _parR(s, c, rho, erst) : _rR(s, c, rho, erst);
      }
      erst = false;
    }
  }

  void _zuKomplex(bool leer) {
    komplex = true;
    for (var i = 0; i < F; i++) {
      final o = i * 4, k = i * 8;
      ko[k] = leer ? 1 : re[o];
      ko[k + 1] = 0;
      ko[k + 2] = 0;
      ko[k + 3] = leer ? 0 : re[o + 1];
      ko[k + 4] = 0;
      ko[k + 5] = leer ? 0 : re[o + 2];
      ko[k + 6] = leer ? 1 : re[o + 3];
      ko[k + 7] = 0;
      mass[i] = 0;
    }
  }

  @pragma('vm:prefer-inline')
  void _anR(int i, double a, double b, double c, double d, bool erst) {
    if (komplex) {
      _anK(i, a, 0, 0, b, 0, c, d, 0);
      return;
    }
    final o = i * 4, x = re;
    if (erst) {
      x[o] = a;
      x[o + 1] = b;
      x[o + 2] = c;
      x[o + 3] = d;
      return;
    }
    final A = x[o], B = x[o + 1], C = x[o + 2], D = x[o + 3];
    x[o] = a * A - b * C;
    x[o + 1] = a * B + b * D;
    x[o + 2] = c * A + d * C;
    x[o + 3] = d * D - c * B;
  }

  void _anK(int i, double ar, double ai, double br, double bi, double cr, double ci, double dr, double di) {
    final x = ko;
    for (var o = i * 8, e = o + 4; o < e; o += 2) {
      final pr = x[o], pi = x[o + 1], qr = x[o + 4], qi = x[o + 5];
      x[o] = ar * pr - ai * pi + br * qr - bi * qi;
      x[o + 1] = ar * pi + ai * pr + br * qi + bi * qr;
      x[o + 4] = cr * pr - ci * pi + dr * qr - di * qi;
      x[o + 5] = cr * pi + ci * pr + dr * qi + di * qr;
    }
  }

  void _rR(Stueck s, double c, double rho, bool erst) {
    final r1 = s.a, r2 = s.b, d1 = s.da, d2 = s.db, L = s.L, m2 = s.m * s.m, i1 = 1 / r1, i2 = 1 / r2, i12 = i1 * i2, ic = 1 / c, w = this.w;
    final gerade = d1 == 0 && d2 == 0 && m2 == 0;
    for (var i = 0; i < F; i++) {
      final k = w[i] * ic, wr = w[i] * rho;
      if (gerade) {
        final x = k * L, C = m.cos(x), S = m.sin(x);
        _anR(i, C, -wr * S / k * i12, -k * S / (i12 * wr), C, erst);
        continue;
      }
      final q2 = k * k - m2, q = m.sqrt(q2.abs()), x = q * L;
      double C, S;
      if (x < 1e-4) {
        final y = q2 * L * L;
        C = 1 - y / 2;
        S = L * (1 - y / 6);
      } else if (q2 > 0) {
        C = m.cos(x);
        S = m.sin(x) / q;
      } else {
        C = cosh(x);
        S = sinh(x) / q;
      }
      final u = r1 * C + d1 * S;
      _anR(i, u * i2, -wr * S * i12, (r2 * (C * d1 - q2 * S * r1) - d2 * u) / wr, (r2 * C - d2 * S) * i1, erst);
    }
  }

  void _parR(Stueck s, double c, double rho, bool erst) {
    final s1 = s.a, s2 = s.b, L = s.L, w = this.w;
    if ((s2 / s1 - 1).abs() < 1e-3) {
      // fast gerade: Bessel-Argumente wuerden riesig, die Reihe ist hier kurz und genau
      final o = _r;
      for (var i = 0; i < F; i++) {
        final k = w[i] / c, wr = w[i] * rho;
        _reiheR(s1, s2, L, k * k, o);
        _anR(i, o[0], -wr / s1 * o[2], s2 / wr * o[1], s2 / s1 * o[3], erst);
      }
      return;
    }
    final am = (s2 - s1) / L, sg = am > 0 ? 1.0 : -1.0, ia = 1 / am.abs(), b = _b;
    for (var i = 0; i < F; i++) {
      final k = w[i] / c, wr = w[i] * rho, z1 = k * s1 * ia;
      bessel4(z1, b, 0);
      bessel4(k * s2 * ia, b, 4);
      final iW = m.pi * z1 / 2, g = sg * k / wr; // 1 / Wronski-Determinante, J1 Y0 - J0 Y1 = 2/(pi z)
      final A = (b[6] * b[1] - b[4] * b[3]) * iW, B = (b[4] * b[2] - b[6] * b[0]) * iW / (g * s1);
      final C = g * s2 * (b[5] * b[3] - b[7] * b[1]) * iW, D = s2 / s1 * (b[5] * b[2] - b[7] * b[0]) * iW;
      _anR(i, A, B, C, D, erst);
    }
  }

  void _rK(Stueck s, double c, double rho) {
    final r1 = s.a, r2 = s.b, d1 = s.da, d2 = s.db, L = s.L, m2 = s.m * s.m, i1 = 1 / r1, i2 = 1 / r2, i12 = i1 * i2;
    for (var i = 0; i < F; i++) {
      final (k1, k2, rr, ri) = daemmstoff(w[i], c, rho, s.fr);
      final wr1 = w[i] * rr, wr2 = w[i] * ri, u = k1 * k1 - k2 * k2 - m2, v = 2 * k1 * k2;
      final (q1, q2) = cwurzel(u, v);
      final x1 = q1 * L, x2 = q2 * L, h = x2.abs(), e = m.exp(-2 * h); // cosh und sinh ohne den Faktor exp(h)
      mass[i] += h;
      final ch = (1 + e) / 2, sh = x2.sign * (h < .05 ? sinh(h) * m.exp(-h) : (1 - e) / 2), cx = m.cos(x1), sx = m.sin(x1);
      final C1 = cx * ch, C2 = -sx * sh;
      final (S1, S2) = x1 * x1 + x2 * x2 < 1e-16 ? (L, 0.0) : cdiv(sx * ch, cx * sh, q1, q2);
      final p1 = r1 * C1 + d1 * S1, p2 = r1 * C2 + d1 * S2;
      final e1 = r2 * (C1 * d1 - (u * S1 - v * S2) * r1) - d2 * p1, e2 = r2 * (C2 * d1 - (u * S2 + v * S1) * r1) - d2 * p2;
      final (t1, t2) = cdiv(e1, e2, wr1, wr2);
      _anK(i, p1 * i2, p2 * i2, (wr1 * S2 + wr2 * S1) * i12, (wr2 * S2 - wr1 * S1) * i12, -t2, t1, (r2 * C1 - d2 * S1) * i1, (r2 * C2 - d2 * S2) * i1);
    }
  }

  void _parK(Stueck s, double c, double rho) {
    final o = _k, s1 = s.a, s2 = s.b;
    for (var i = 0; i < F; i++) {
      final (k1, k2, rr, ri) = daemmstoff(w[i], c, rho, s.fr);
      mass[i] += _reiheK(s1, s2, s.L, k1 * k1 - k2 * k2, 2 * k1 * k2, o);
      final jr = -ri * w[i], ji = rr * w[i]; // j w rho
      final (cr, ci) = cdiv(o[2], o[3], jr, ji);
      _anK(i, o[0], o[1], -(jr * o[4] - ji * o[5]) / s1, -(jr * o[5] + ji * o[4]) / s1, -s2 * cr, -s2 * ci, s2 / s1 * o[6], s2 / s1 * o[7]);
    }
  }
}

double _schritt(double s, double am, double kb, double rest) {
  var h = m.min(rest, 1.5 / kb);
  if (am != 0) h = m.min(h, .4 * s / am.abs());
  return h;
}

/// Flaeche linear: S p'' + S' p' + k^2 S p = 0 als Potenzreihe in kurzen Schritten. Loesungen mit (p, p') = (1, 0) und (0, 1) am Anfang,
/// nach [o]: p, p' der ersten und p, p' der zweiten am Ende.
void _reiheR(double a, double b, double L, double k2, Float64List o) {
  final am = (b - a) / L, kb = m.sqrt(k2);
  for (var l = 0; l < 4; l += 2) {
    var p = l == 0 ? 1.0 : 0.0, d = 1 - p, x = 0.0;
    while (x < L * (1 - 1e-14)) {
      final s = a + am * x, h = _schritt(s, am, kb, L - x), mh = am * h / s, kh = k2 * h * h;
      var c0 = 0.0, c1 = p, c2 = d * h, P = c1 + c2, D = c2;
      for (var n = 0; n < 90; n++) {
        final c3 = -(mh * (n + 1) * (n + 1) * c2 + kh * (c1 + mh * c0)) / ((n + 2) * (n + 1));
        P += c3;
        D += (n + 2) * c3;
        c0 = c1;
        c1 = c2;
        c2 = c3;
        if (n > 3 && c3.abs() * (n + 2) + c1.abs() < 1e-17 * (P.abs() + D.abs())) break;
      }
      p = P;
      d = D / h;
      x += h;
    }
    o[l] = p;
    o[l + 1] = d;
  }
}

/// Dasselbe mit komplexem k^2 = [kr] + j [ki]. Beide Loesungen laufen gemeinsam. Ergebnis ohne den Faktor exp(Rueckgabewert).
double _reiheK(double a, double b, double L, double kr, double ki, Float64List o) {
  final am = (b - a) / L, kb = m.sqrt(m.sqrt(kr * kr + ki * ki));
  o.fillRange(0, 8, 0);
  o[0] = 1;
  o[6] = 1;
  var x = 0.0, mass = 0.0;
  while (x < L * (1 - 1e-14)) {
    final s = a + am * x, h = _schritt(s, am, kb, L - x), mh = am * h / s, fr = kr * h * h, fi = ki * h * h;
    var gr = 0.0;
    for (var l = 0; l < 8; l += 4) {
      var c0r = 0.0, c0i = 0.0, c1r = o[l], c1i = o[l + 1], c2r = o[l + 2] * h, c2i = o[l + 3] * h;
      var pr = c1r + c2r, pi = c1i + c2i, dr = c2r, di = c2i;
      for (var n = 0; n < 90; n++) {
        final ur = c1r + mh * c0r, ui = c1i + mh * c0i, q = mh * (n + 1) * (n + 1), t = -1 / ((n + 2) * (n + 1));
        final c3r = (q * c2r + fr * ur - fi * ui) * t, c3i = (q * c2i + fr * ui + fi * ur) * t;
        pr += c3r;
        pi += c3i;
        dr += (n + 2) * c3r;
        di += (n + 2) * c3i;
        c0r = c1r;
        c0i = c1i;
        c1r = c2r;
        c1i = c2i;
        c2r = c3r;
        c2i = c3i;
        if (n > 3 && (c3r.abs() + c3i.abs()) * (n + 2) + c1r.abs() + c1i.abs() < 1e-17 * (pr.abs() + pi.abs() + dr.abs() + di.abs())) break;
      }
      o[l] = pr;
      o[l + 1] = pi;
      o[l + 2] = dr / h;
      o[l + 3] = di / h;
      gr = m.max(gr, m.max(pr.abs(), pi.abs()));
    }
    if (gr > 1e30) {
      final f = 1 / gr;
      for (var i = 0; i < 8; i++) o[i] *= f;
      mass += m.log(gr);
    }
    x += h;
  }
  return mass;
}
