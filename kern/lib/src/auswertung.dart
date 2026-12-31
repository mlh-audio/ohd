/// Weitere Auswertungen: feines Raster, Glaettung, Flaechenverlauf, Buendelung, Klirr der Luft, Leistungskompression, Impuls, Nachschwingen.
/// Formeln aus Lehrbuechern. Buendelung, Klirr und Kompression sind Richtwerte, nicht gegen Hornresp oder Messungen geprueft.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'entwurf.dart';
import 'kanal.dart';
import 'komplex.dart';
import 'loeser.dart';
import 'netzbau.dart';
import 'sonder.dart';

List<double> logRaster(double von, double bis, int n) => [for (var i = 0; i < n; i++) i == n - 1 ? bis : von * m.pow(bis / von, i / (n - 1))];

/// Entwurf auf einem Frequenzraster rechnen.
Kurven kurven(Json d, Iterable<double> f, {bool alles = false}) => Rechner(f).rechne(netz(d), umgebung(d), alles: alles);

double _um(double grad) => grad - 360 * (grad / 360).roundToDouble();

/// Rechnet dort feiner nach, wo eine Kurve biegt: Zwischenpunkte, bis die Gerade zwischen den Punkten auf [tol] dB passt.
Kurven feineKurven(Json d, List<double> raster, {bool alles = false, int hoechstens = 6000, double tol = .1}) {
  final n = netz(d), u = umgebung(d);
  Kurven rechne(List<double> f) => Rechner(f).rechne(n, u);
  // Bei langen Wegen dreht die Phase oben schneller als das Raster. Laufzeit je Punkt aus einem dicht benachbarten zweiten Punkt, danach auffuellen
  const e = 1e-6;
  var K = rechne(raster);
  final Q = rechne([for (final f in raster) f * (1 + e)]), dicht = <double>[];
  double t(int k) => _um(Q.phase[k] - K.phase[k]).abs() / (raster[k] * e);
  for (var i = 0; i < raster.length; i++) {
    dicht.add(raster[i]);
    if (i == raster.length - 1) break;
    final df = raster[i + 1] - raster[i], k = m.min(24, (m.max(t(i), t(i + 1)) * df / 40).ceil());
    for (var j = 1; j < k; j++) dicht.add(raster[i] + df * j / k);
  }
  if (dicht.length > raster.length) K = rechne(dicht);
  List<List<double>> reihen(Kurven k) => [k.f, k.spl, k.splMax, k.z, k.zPhase, k.hub, k.v, k.phase];
  var R = reihen(K);
  var pruef = List.generate(R[0].length, (i) => i > 0 && i < R[0].length - 1);
  final kleinster = m.log(2) / 6000;
  for (var runde = 0; runde < 14 && R[0].length < hoechstens; runde++) {
    final f = R[0], N = f.length, neu = List.filled(N, false); // neu[i]: Punkt zwischen i und i + 1
    double hx(int k) => R[k].reduce(m.max) / 300;
    final g = [0.0, tol, tol, hx(3), 1.5, hx(5), m.max(hx(6), 1e-9)];
    for (var i = 1; i < N - 1; i++) {
      if (!pruef[i]) continue;
      final x = m.log(f[i] / f[i - 1]) / m.log(f[i + 1] / f[i - 1]);
      var krumm = _um(R[7][i + 1] - R[7][i - 1]).abs() > 25;
      for (var k = 1; k < 7 && !krumm; k++) {
        final a = R[k];
        krumm = (a[i] - a[i - 1] - x * (a[i + 1] - a[i - 1])).abs() > (k == 3 ? m.max(g[3], a[i] * .01) : g[k]);
      }
      if (krumm) for (final j in [i - 1, i]) if (m.log(f[j + 1] / f[j]) > kleinster) neu[j] = true;
    }
    final zu = [for (var j = 0; j < N - 1; j++) if (neu[j]) m.sqrt(f[j] * f[j + 1])];
    if (zu.isEmpty) break;
    final S = reihen(rechne(zu)), T = [for (final _ in R) <double>[]], wo = <int>[];
    for (var i = 0, q = 0; i < N; i++) {
      for (var k = 0; k < R.length; k++) T[k].add(R[k][i]);
      if (!neu[i]) continue;
      wo.add(T[0].length);
      for (var k = 0; k < R.length; k++) T[k].add(S[k][q]);
      q++;
    }
    R = T;
    pruef = List.filled(R[0].length, false);
    for (final k in wo) for (final j in [k - 1, k, k + 1]) if (j > 0 && j < R[0].length - 1) pruef[j] = true;
  }
  return Rechner(R[0]).rechne(n, u, alles: alles);
}

/// Mittel der Leistung ueber 1/[n] Oktave, nach beiden Seiten gleich breit. Am Rand wird das Fenster schmaler.
List<double> geglaettet(List<double> f, List<double> db, int n) {
  final N = f.length;
  if (n <= 0 || N < 3) return db;
  final x = [for (final q in f) m.log(q)], p = [for (final q in db) m.pow(10, q / 10).toDouble()], c = Float64List(N), H = m.ln2 / 2 / n;
  // Flaeche unter der Kurve, wenn der Pegel in dB gerade verlaeuft
  double s(double a, double b) => (b / a - 1).abs() < 1e-5 ? (a + b) / 2 : (b - a) / m.log(b / a);
  for (var i = 1; i < N; i++) c[i] = c[i - 1] + s(p[i - 1], p[i]) * (x[i] - x[i - 1]);
  double summe(double t, int k) {
    while (k < N - 2 && x[k + 1] < t) k++;
    while (k > 0 && x[k] > t) k--;
    final u = t - x[k];
    return c[k] + u * s(p[k], p[k] * m.pow(p[k + 1] / p[k], u / (x[k + 1] - x[k])));
  }

  return [
    for (var i = 0; i < N; i++)
      () {
        final h = m.min(H, m.min(x[i] - x[0], x[N - 1] - x[i]));
        return h < 1e-6 ? db[i] : 10 * log10((summe(x[i] + h, m.min(i, N - 2)) - summe(x[i] - h, m.min(i, N - 2))) / 2 / h);
      }(),
  ];
}

const hornTypen = ['horn', 'od', 'th', 'ch', 'ph', 'tl'];

/// Flaechenverlauf: Punkte (Weg cm, Flaeche cm², Nummer des Abschnitts ab 0). [liste] segs oder segs2.
List<(double, double, int)> verlauf(Json d, {String liste = 'segs', int jeAbschnitt = 24}) {
  final b = d[d['type']] as Map, o = <(double, double, int)>[];
  var a = zahl(b, liste == 'segs' ? 'a0' : 'a5'), x = 0.0;
  for (final (i, s) in ((b[liste] ?? const []) as List).indexed) {
    final A = zahl(s, 'von', a), S = zahl(s, 's'), l = zahl(s, 'l'), form = s['form'] as String;
    final st = verlaufForm(form, A / 1e4, S / 1e4, l / 100, zahl(s, 't', hypT));
    for (var k = 0; k <= jeAbschnitt; k++) if (k > 0 || o.isEmpty || s['von'] != null) o.add((x + l * k / jeAbschnitt, st(k / jeAbschnitt) * 1e4, i));
    x += l;
    a = S;
  }
  return o;
}

/// Flaeche (m²) ueber dem Anteil des Wegs 0 bis 1.
double Function(double) verlaufForm(String form, double s1, double s2, double L, [double t = hypT]) {
  final r1 = m.sqrt(s1), r2 = m.sqrt(s2);
  double hoch2(double x) => x * x;
  switch (form) {
    case 'par':
      return (u) => s1 + (s2 - s1) * u;
    case 'exp':
      return (u) => s1 * m.pow(s2 / s1, u);
    case 'hyp':
      final k = m.min(r1, r2), g = m.max(r1, r2) / k, q = m.log((g + m.sqrt(m.max(g * g - 1 + t * t, 0))) / (1 + t));
      return (u) {
        final v = q * (r2 >= r1 ? u : 1 - u);
        return hoch2(k * (cosh(v) + t * sinh(v)));
      };
    case 'tra' || 'os':
      final p = profil(form, s1, s2, L);
      return (u) => hoch2(p(u));
  }
  return (u) => hoch2(r1 + (r2 - r1) * u);
}

/// Klirr k2 (%) der Luft im Horn bei hoechstem Pegel: Die Welle wird auf dem Weg steiler. Ebene fortschreitende Welle, Richtwert.
List<double>? klirrLuft(Json d, Kurven k) {
  final typ = d['type'] as String, M = k.mehr;
  if (!hornTypen.contains(typ) || M == null) return null;
  final b = d[typ] as Map, c = zahl(d['env'], 'c'), rho = zahl(d['env'], 'rho');
  final ab = switch (typ) { 'th' => zahl(b, 'tap1'), 'od' || 'ch' => zahl(b, 'tap'), 'ph' => zahl(b, 'art') % 2 == 1 ? 1.0 : 3.0, _ => 0.0 };
  final p = [for (final x in verlauf(d)) if (x.$3 >= ab) x], o = M.namen.indexWhere((n) => n == 'Muendung' || n == 'Oeffnung');
  if (p.length < 2 || o < 0) return null;
  var weg = 0.0;
  for (var i = 1; i < p.length; i++) weg += (1 / m.sqrt(p[i - 1].$2 / 1e4) + 1 / m.sqrt(p[i].$2 / 1e4)) / 2 * (p[i].$1 - p[i - 1].$1) / 100;
  final ang = raumwinkel(d) * m.pi;
  return [
    for (var i = 0; i < k.f.length; i++)
      () {
        final w = m.pow(10, (M.pegel[o][i] + k.splMax[i] - k.spl[i]) / 10) * 4e-10 * ang / (rho * c);
        return m.min(100.0, 100 * 1.2 * 2 * m.pi * k.f[i] / (2 * rho * c * c * c) * m.sqrt(2 * rho * c * w) * weg);
      }(),
  ];
}

/// ka eines flachen runden Kolbens mit der Flaeche der groessten Oeffnung (alle Boxen zusammen).
double _ka(Json d, double f) {
  final s = netz(d).oeffnungen.map((o) => o.s).reduce(m.max) * zahl(d['env'], 'boxen', 1);
  return 2 * m.pi * f / zahl(d['env'], 'c') * m.sqrt(s / m.pi);
}

/// Buendelungsmass (dB) eines Kolbens in einer Wand. Richtwert, echte Boxen brauchen 3D.
List<double> buendelung(Json d, Iterable<double> f) {
  final k1 = _ka(d, 1);
  return [for (final q in f) 10 * log10(k1 * q < .05 ? 2 : k1 * q * k1 * q / (1 - besselJ1(2 * k1 * q) / (k1 * q)))];
}

/// Oeffnungswinkel (Grad, minus 6 dB) desselben Kolbens, 180 = strahlt ueberall hin.
List<double> oeffnungswinkel(Json d, Iterable<double> f) {
  final k1 = _ka(d, 1);
  return [for (final q in f) 2.2148 / (k1 * q) >= 1 ? 180 : 2 * m.asin(2.2148 / (k1 * q)) * 180 / m.pi];
}

/// Pegel (dB) unter einem Winkel gegenueber der Achse.
double richtwirkung(Json d, double f, double grad) {
  final x = _ka(d, f) * m.sin(grad * m.pi / 180).abs();
  return x < 1e-4 ? 0 : 20 * log10(m.max(1e-6, (2 * besselJ1(x) / x).abs()));
}

/// Leistungskompression (dB) bei hoechstem Pegel: Die Spule wird warm, Re steigt um 0,39 % je Kelvin. drv.dt = Erwaermung bei Pe (Standard 200 K).
List<double> kompression(Json d, List<double> f) {
  final D = ersatztreiber(d['drv']), dt = zahl(D, 'dt') > 0 ? zahl(D, 'dt') : 200.0, R = Rechner(f), n = netz(d), u = umgebung(d), F = f.length;
  final k0 = R.rechne(n, u, alles: true), h = Float64List(F)..fillRange(0, F, 1), nT = zahl(D, 'n'), teiler = u.boxen * (nT > 1 && D['wiring'] != 'seriell' ? nT : 1);
  for (var z = 0; z < 8; z++) {
    final M = R.rechne(n, u.mitHeiss(h), alles: true).mehr!;
    for (var i = 0; i < F; i++) {
      // Strom ohne aktiven Filter, denn die Grenze gilt an der Endstufe
      final I = M.strom[i] / (u.filter?.call(f[i]).betrag ?? 1) * k0.uMax[i] / u.u / teiler, P = I * I * zahl(D, 're') * h[i];
      h[i] = .5 * h[i] + .5 * m.min(3, 1 + .0039 * dt * P / zahl(D, 'pe'));
    }
  }
  final warm = R.rechne(n, u.mitHeiss(h));
  return [for (var i = 0; i < F; i++) k0.spl[i] - warm.spl[i]];
}

/// Fouriertransformation am Platz, Vorzeichen +, Laenge Zweierpotenz.
void _fft(Float64List re, Float64List im) {
  final n = re.length, c = Float64List(n ~/ 2), s = Float64List(n ~/ 2);
  for (var i = 1, j = 0; i < n; i++) {
    var b = n >> 1;
    for (; j & b != 0; b >>= 1) j ^= b;
    j ^= b;
    if (i < j) {
      final a = re[i], q = im[i];
      re[i] = re[j];
      im[i] = im[j];
      re[j] = a;
      im[j] = q;
    }
  }
  for (var k = 0; k < n ~/ 2; k++) {
    c[k] = m.cos(2 * m.pi * k / n);
    s[k] = m.sin(2 * m.pi * k / n);
  }
  for (var l = 2; l <= n; l <<= 1) {
    final q = n ~/ l, h = l ~/ 2;
    for (var i = 0; i < n; i += l) {
      for (var k = 0; k < h; k++) {
        final x = i + k, y = x + h, a = re[y] * c[k * q] - im[y] * s[k * q], b = re[y] * s[k * q] + im[y] * c[k * q];
        re[y] = re[x] - a;
        im[y] = im[x] - b;
        re[x] += a;
        im[x] += b;
      }
    }
  }
}

/// Schalldruck als komplexe Zahl aus Pegel und Phase.
(double, double) _druck(Kurven k, int i) {
  final a = 2e-5 * m.pow(10, k.spl[i] / 20), p = k.phase[i] * m.pi / 180;
  return (a * m.cos(p), a * m.sin(p));
}

/// Impuls- und Sprungantwort, jeweils auf 100 % gebracht. Zeit in ms von -10 bis 120. Oben ab der halben Grenze [fo] weich ausgeblendet.
({List<double> t, List<double> impuls, List<double> sprung}) impulsantwort(Json d, {double fo = 2000}) {
  const df = 1.25;
  final F = [for (var i = 1; i <= (fo / df).round(); i++) i * df], K = kurven(d, F);
  var N = 2;
  while (N * df < 8 * fo) N *= 2;
  final re = Float64List(N), im = Float64List(N);
  for (var i = 0; i < F.length; i++) {
    final u = F[i] / fo, w = u < .5 ? 1.0 : .5 + .5 * m.cos(m.pi * (u - .5) / .5);
    final (a, b) = _druck(K, i);
    re[i + 1] = re[N - i - 1] = a * w;
    im[i + 1] = b * w;
    im[N - i - 1] = -b * w;
  }
  _fft(re, im);
  final dt = 1000 / (N * df), t = <double>[], h = <double>[], s = <double>[];
  var q = 0.0;
  for (var i = -(10 / dt).round(); i * dt <= 120; i++) {
    t.add(i * dt);
    h.add(re[(i + N) % N]);
    s.add(q += h.last);
  }
  List<double> auf100(List<double> x) {
    final mx = x.fold(0.0, (a, b) => m.max(a, b.abs()));
    return [for (final y in x) mx == 0 ? 0 : y / mx * 100];
  }

  return (t: t, impuls: auf100(h), sprung: auf100(s));
}

/// Nachschwingen: Pegel (dB, je Frequenz auf 0) in einem Terzband (Gauss-Fenster) ueber der Zeit. [bisMs] = bis dahin gilt das Ergebnis.
({List<double> f, List<double> t, double bisMs, List<List<double>> db}) nachschwingen(Json d, double von, double bis, {int nf = 110, int nt = 120, double tmax = 200}) {
  final df0 = m.max(.5, von / 24), L = logRaster(von, bis, nf), dt = (tmax + 20) / (nt - 1);
  int stufe(double f) {
    var q = 1;
    while (q * df0 * 2 <= 3.4 && f > 300 * q) q *= 2;
    return q;
  }

  // Oben groeberes Raster, das Zeitfenster bleibt laenger als die gezeigte Zeit
  final grenzen = <int, (double, double)>{};
  for (final f in L) {
    final q = stufe(f);
    final (a, b) = grenzen[q] ?? (double.infinity, 0.0);
    grenzen[q] = (m.min(a, f * .6), m.max(b, f * 1.4));
  }
  final teile = {
    for (final MapEntry(key: q, value: (a, b)) in grenzen.entries)
      q: () {
        final df = df0 * q, F = [for (var k = m.max(1, (a / df).floor()); k * df <= b + df; k++) k * df], K = kurven(d, F);
        return (df: df, f: F, p: [for (var i = 0; i < F.length; i++) _druck(K, i)]);
      }(),
  };
  return (
    f: L, t: [for (var i = 0; i < nt; i++) -20 + dt * i], bisMs: m.min(tmax, 1000 / df0 / 2), //
    db: [
      for (final f0 in L)
        () {
          final T = teile[stufe(f0)]!, df = T.df, b = f0 * .1, a = m.max(0, ((f0 - 4 * b - T.f[0]) / df).floor()), e = m.min(T.f.length, ((f0 + 4 * b - T.f[0]) / df).ceil() + 1);
          var N = 256;
          while (N < 2 * (e - a) || 1000 / (N * df) > dt / 2) N *= 2;
          final re = Float64List(N), im = Float64List(N);
          for (var i = a; i < e; i++) {
            final x = (T.f[i] - f0) / b, g = m.exp(-.5 * x * x);
            re[i - a] = T.p[i].$1 * g;
            im[i - a] = T.p[i].$2 * g;
          }
          _fft(re, im);
          final v = Float64List(nt), s = 1000 / (N * df);
          var mx = 0.0;
          for (var k = (-(20 + dt / 2) / s).ceil(); k * s < tmax + dt / 2; k++) {
            final i = k % N, h = m.sqrt(re[i] * re[i] + im[i] * im[i]), z = ((k * s + 20) / dt).round();
            if (z >= 0 && z < nt && h > v[z]) v[z] = h;
            if (h > mx) mx = h;
          }
          return [for (final q in v) 20 * log10(m.max(q / mx, 1e-4))];
        }(),
    ],
  );
}
