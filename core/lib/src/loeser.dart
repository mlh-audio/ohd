/// Netzwerkloeser: Knoten (Schalldruecke), verbunden durch Kammern, Kanaele, Oeffnungen und einen Treiber. Einheiten: SI.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'kanal.dart';
import 'komplex.dart';
import 'sonder.dart';

sealed class Bauteil {
  final int i;
  const Bauteil(this.i);
}

/// Kammer am Knoten [i]: Volumen [v] (m^3), [eta] = geschaetzter Verlustfaktor, [fr] = Daemmstoff in der ganzen Kammer.
final class Kammer extends Bauteil {
  final double v, eta, fr;
  const Kammer(super.i, this.v, {this.eta = 0, this.fr = 0});
}

/// Kanal von [i] (Anfang) nach [j], [j] < 0: am Ende geschlossen. [um]: andersherum durchlaufen, der Eingang ist das Ende.
final class Kanal extends Bauteil {
  final int j;
  final List<Stueck> st;
  final bool um;
  const Kanal(super.i, this.j, this.st, {this.um = false});
  double get flaeche => st.first.par ? st.first.a : st.first.a * st.first.a;
}

/// Oeffnung mit Flaeche [s] ins Freie. Mit [masse], [feder], [reibung] (akustisch) eine Passivmembran.
final class Oeffnung extends Bauteil {
  final double s, masse, feder, reibung;
  final String name;
  const Oeffnung(super.i, this.s, this.name, {this.masse = 0, this.feder = 0, this.reibung = 0});
  bool get istMembran => name == 'Membran';
  bool get istPassiv => masse > 0;
}

/// Undichtigkeit: akustischer Widerstand [r] ins Freie.
final class Leck extends Bauteil {
  final double r;
  const Leck(super.i, this.r);
}

/// [n] gleiche Treiber zwischen den Knoten [vorn] und [hinten].
final class Treiber {
  final double re, le, leb, ke, rss, bl, mmd, cms, rms, ams, sd, xmax, pe;
  final int n, vorn, hinten;
  final bool seriell;

  /// Spule mit Verlusten: Naeherung aus Le und Re, wenn das genauere Modell (leb, ke, rss) nicht angegeben ist.
  final bool vl;
  const Treiber({required this.re, required this.le, this.leb = 0, this.ke = 0, this.rss = 0, required this.bl, required this.mmd, required this.cms,
      required this.rms, this.ams = 0, required this.sd, required this.xmax, required this.pe, this.n = 1, this.seriell = false, this.vl = false, required this.vorn, required this.hinten});

  /// Faktor auf Bl fuer Schall und Hub. Strom und Impedanz bleiben. An Kurven aus Hornresp ("Lossy Le") abgelesen.
  double get verlustfaktor => vl && le > 0 && leb == 0 && ke == 0 && rss == 0 ? m.min(1, .7233998 - .1800622 * log10(le * 1e3 / re)) : 1;

  Treiber mitBl(double x) => Treiber(re: re, le: le, bl: x, mmd: mmd, cms: cms, rms: rms, ams: ams, sd: sd, xmax: xmax, pe: pe, n: n, seriell: seriell, vorn: vorn, hinten: hinten);
}

final class Netz {
  final int n;
  final List<Bauteil> teile;
  final Treiber treiber;

  /// Bezugsflaeche der normierten Impedanz vor der Membran.
  final double s0;

  /// Kanal, in den hinein die normierte Impedanz gilt. Ohne Angabe: alles vor der Membran ausser der Kammer.
  final Kanal? hals;
  final List<Oeffnung> oeffnungen;
  Netz(this.n, this.teile, this.treiber, this.s0, {this.hals}) : oeffnungen = [for (final t in teile) if (t is Oeffnung) t];
}

/// Bauteil der passiven Weiche, von der Endstufe zur Box. SI (H, F, Ohm), 0 = nicht vorhanden.
final class Weichenteil {
  final bool parallelZurBox, innenParallel;
  final double r, l, c;
  const Weichenteil({required this.parallelZurBox, this.innenParallel = false, this.r = 0, this.l = 0, this.c = 0});
  bool get wirkt => r > 0 || l > 0 || c > 0;
}

/// Weiche mit Last [zl]: (Spannung an der Last / Eingangsspannung, Eingangsimpedanz).
(Komplex, Komplex) weiche(List<Weichenteil> teile, double w, Komplex zl) {
  var z = zl, h = Komplex.eins;
  for (final e in teile.reversed) {
    if (!e.wirkt) continue;
    final t = [if (e.r > 0) Komplex(e.r), if (e.l > 0) Komplex(0, w * e.l), if (e.c > 0) Komplex(0, -1 / (w * e.c))];
    final zt = e.innenParallel ? Komplex.eins / t.map((x) => Komplex.eins / x).reduce((a, b) => a + b) : t.reduce((a, b) => a + b);
    if (e.parallelZurBox) {
      z = z * zt / (z + zt);
    } else {
      final s = z + zt;
      h = h * z / s;
      z = s;
    }
  }
  return (h, z);
}

/// Alles ausserhalb der Box: Luft, Raum, Endstufe, Filter.
final class Umgebung {
  final double c, rho, ang, u, rg, umax, pamp, iamp, weg, abst;
  final int boxen;

  /// Waermegrenze aus der wirklichen Leistung statt aus der Spannung Wurzel(Pe Re).
  final bool wirkleistung;
  final Komplex Function(double f)? filter;
  final double Function(double f)? raum;
  final List<Weichenteil> passiv;

  /// Faktor auf Re je Frequenz (warme Schwingspule).
  final Float64List? heiss;

  /// [ang] im Bogenmass (Raumwinkel), [pamp] und [iamp]: 0 = keine Grenze, [weg]: Mehrweg der Oeffnungen gegenueber der Membran in m,
  /// [abst]: Abstand der Oeffnungen voneinander in m.
  const Umgebung({this.c = 343, this.rho = 1.205, this.ang = 2 * m.pi, this.u = 2.83, this.rg = 0, this.umax = double.infinity, this.pamp = 0, this.iamp = 0,
      this.weg = 0, this.abst = 0, this.boxen = 1, this.wirkleistung = false, this.filter, this.raum, this.passiv = const [], this.heiss});

  Umgebung mitHeiss(Float64List h) => Umgebung(c: c, rho: rho, ang: ang, u: u, rg: rg, umax: umax, pamp: pamp, iamp: iamp, weg: weg, abst: abst, boxen: boxen,
      wirkleistung: wirkleistung, filter: filter, raum: raum, passiv: passiv, heiss: h);
}

const grenzen = ['Hub', 'Waerme', 'Endstufe'];

/// Ergebniskurven. Pegel in dB bezogen auf 1 m, Hub in mm (Spitze), Phase in Grad, Laufzeit in ms.
final class Kurven {
  final Float64List f, spl, z, zPhase, hub, splMax, uMax, v, phase, gd, hubPm;

  /// Index in [grenzen].
  final Uint8List grenze;
  final Mehr? mehr;

  /// Schnellste Luft in den Kanaelen zwischen zwei Kammern bei hoechster Spannung (m/s), nur gefuellt mit `innen`.
  final Float64List vInnen;
  Kurven(this.f, {this.mehr})
      : spl = Float64List(f.length), z = Float64List(f.length), zPhase = Float64List(f.length), hub = Float64List(f.length), splMax = Float64List(f.length),
        uMax = Float64List(f.length), v = Float64List(f.length), phase = Float64List(f.length), gd = Float64List(f.length), hubPm = Float64List(f.length), vInnen = Float64List(f.length),
        grenze = Uint8List(f.length);
}

/// Weitere Kurven, nur auf Wunsch gerechnet.
final class Mehr {
  final List<String> namen;

  /// Je Oeffnung: Pegel (dB), Phase (Grad), Luftgeschwindigkeit bei hoechster Spannung (m/s).
  final List<Float64List> pegel, phasen, geschwindigkeit;

  /// Pegel aus der Summe der Schallfluesse (Achse), Wirkungsgrad in %, Leistung (W), Strom (A), Spannung an der Box (V), Schnelle der Membran (m/s),
  /// Druck vor und hinter der Membran (Pa), normierte Impedanz vor der Membran.
  final Float64List achse, wirkungsgrad, leistung, strom, spannung, schnelle, druckVorn, druckHinten, halsR, halsX;
  Mehr(this.namen, int n)
      : pegel = [for (final _ in namen) Float64List(n)], phasen = [for (final _ in namen) Float64List(n)], geschwindigkeit = [for (final _ in namen) Float64List(n)],
        achse = Float64List(n), wirkungsgrad = Float64List(n), leistung = Float64List(n), strom = Float64List(n), spannung = Float64List(n), schnelle = Float64List(n),
        druckVorn = Float64List(n), druckHinten = Float64List(n), halsR = Float64List(n), halsX = Float64List(n);
}

class _Strahlung {
  final double s, c, rho, ang;
  final Float64List r, x;
  _Strahlung(this.s, this.c, this.rho, this.ang, int n) : r = Float64List(n), x = Float64List(n);
}

/// Rechnet beliebig viele Netze auf demselben Frequenzraster. Zwischenspeicher werden wiederverwendet, deshalb je Isolate ein eigener Rechner.
final class Rechner {
  final Float64List f, w;
  final Kette _kette;
  final int F;
  Float64List _y = Float64List(0);
  final _strahlung = <_Strahlung>[];
  late final _ein = Kurven(f);

  factory Rechner(Iterable<double> f) {
    final g = Float64List.fromList(f.toList()), w = Float64List(g.length);
    for (var i = 0; i < g.length; i++) w[i] = 2 * m.pi * g[i];
    return Rechner._(g, w, Kette(w));
  }
  Rechner._(this.f, this.w, this._kette) : F = f.length;

  _Strahlung _strahler(double s, double c, double rho, double ang) {
    for (var i = 0; i < _strahlung.length; i++) {
      final x = _strahlung[i];
      if (x.s == s && x.c == c && x.rho == rho && x.ang == ang) {
        if (i > 0) _strahlung..removeAt(i)..insert(0, x);
        return x;
      }
    }
    // Kolben in der Wand, auf den Raumwinkel umgerechnet: Z = k Z_Wand(k S), k = 2 pi / ang
    final x = _Strahlung(s, c, rho, ang, F), k = 2 * m.pi / ang, z0 = rho * c / s, q = 2 / c * m.sqrt(s * k / m.pi);
    for (var i = 0; i < F; i++) {
      final (a, b) = kolben(q * w[i]);
      x.r[i] = z0 * a;
      x.x[i] = z0 * b;
    }
    _strahlung.insert(0, x);
    if (_strahlung.length > 8) _strahlung.removeLast();
    return x;
  }

  /// [alles]: auch [Mehr] fuellen. [wiederverwenden]: Ergebnis landet in einem gemeinsamen Speicher und gilt nur bis zum naechsten Aufruf.
  /// [innen]: auch die Luft in Kanaelen zwischen zwei Kammern ausrechnen ([Kurven.vInnen]).
  Kurven rechne(Netz n, Umgebung o, {bool alles = false, bool wiederverwenden = false, bool innen = false}) {
    final k = n.treiber.verlustfaktor;
    if (k >= 1) return _rechne(n, o, alles, wiederverwenden, innen: innen);
    final strom = Float64List(F * 9);
    _rechne(n, o, false, true, merke: strom);
    return _rechne(Netz(n.n, n.teile, n.treiber.mitBl(n.treiber.bl * k), n.s0, hals: n.hals), o, alles, wiederverwenden, strom: strom, innen: innen);
  }

  /// [merke]: nur Strom und Impedanz ausrechnen und dort ablegen. [strom]: diese Werte benutzen statt der eigenen.
  Kurven _rechne(Netz n, Umgebung o, bool alles, bool wiederverwenden, {Float64List? merke, Float64List? strom, bool innen = false}) {
    final N = n.n, B = N * N * 2, c = o.c, rho = o.rho, d = n.treiber, ang = o.ang / o.boxen;
    if (_y.length < F * B) _y = Float64List(F * B);
    final Y = _y..fillRange(0, F * B, 0);
    final op = n.oeffnungen, st = [for (final x in op) _strahler(x.s, c, rho, ang)];
    Float64List? kv; // Leitwert der Kammer direkt vor der Membran
    if (alles) kv = Float64List(F * 2);
    Float64List? yh; // Leitwerte des Kanals [Netz.hals]: (Anfang, Anfang) und (Anfang, Ende)

    final kanaele = <(Kanal, Float64List)>[];

    for (final t in n.teile) {
      final ii = (t.i * N + t.i) * 2;
      switch (t) {
        case Kammer():
          final q = t.v / (rho * c * c);
          for (var i = 0; i < F; i++) {
            double yr, yi;
            if (t.fr > 0) {
              // Federung aus dem Stoffmodell, Reibung und Masse wie in einem Wuerfel, der von einer Seite angetrieben wird
              final (k1, k2, r1, r2) = daemmstoff(w[i], c, rho, t.fr);
              final ww = w[i] * w[i];
              final (a, b) = cdiv(ww * r1, ww * r2, k1 * k1 - k2 * k2, 2 * k1 * k2);
              final e = w[i] / (3 * m.pow(t.v, 1 / 3)), g = 1 / (w[i] * t.v);
              (yr, yi) = cdiv(1, 0, b * g - r2 * e, -a * g + (r1 - rho) * e);
            } else if (t.eta > 0) {
              final y = w[i] * q, k = y / (1 + t.eta * t.eta);
              yr = t.eta * k;
              yi = k;
            } else {
              yr = 0;
              yi = w[i] * q;
            }
            Y[i * B + ii] += yr;
            Y[i * B + ii + 1] += yi;
            if (kv != null && t.i == d.vorn) {
              kv[i * 2] += yr;
              kv[i * 2 + 1] += yi;
            }
          }
        case Leck():
          final g = 1 / t.r;
          for (var i = 0; i < F; i++) Y[i * B + ii] += g;
        case Oeffnung():
          final x = st[op.indexOf(t)];
          for (var i = 0; i < F; i++) {
            final a = x.r[i] + t.reibung, b = x.x[i] + (t.istPassiv ? w[i] * t.masse - t.feder / w[i] : 0), g = 1 / (a * a + b * b);
            Y[i * B + ii] += a * g;
            Y[i * B + ii + 1] -= b * g;
          }
        case Kanal():
          _kette.rechne(t.st, c, rho);
          if (t.j >= 0) _entarte(t.st, rho * c);
          if (alles && identical(t, n.hals)) {
            yh = Float64List(F * 4);
            for (final (o, j) in [(0, t.i), (2, t.j)]) _merke(Y, yh, o, (t.i * N + j) * 2, B, -1);
          }
          final yk = innen && t.j >= 0 && !op.any((x) => x.i == t.j) ? Float64List(F * 4) : null;
          if (yk != null) for (final (o, j) in [(0, t.i), (2, t.j)]) _merke(Y, yk, o, (t.i * N + j) * 2, B, -1);
          _kanal(t, N, B, Y);
          if (yk != null) {
            for (final (o, j) in [(0, t.i), (2, t.j)]) _merke(Y, yk, o, (t.i * N + j) * 2, B, 1);
            kanaele.add((t, yk));
          }
          if (yh != null && identical(t, n.hals)) for (final (o, j) in [(0, t.i), (2, t.j)]) _merke(Y, yh, o, (t.i * N + j) * 2, B, 1);
      }
    }

    final K = wiederverwenden && !alles ? _ein : Kurven(f, mehr: alles ? Mehr([for (final x in op) x.name], F) : null);
    final q = Float64List(N * 2), nd = d.n.toDouble(), ser = d.seriell && d.n > 1;
    final pas = [for (final x in o.passiv) if (x.wirkt) x], mitWeiche = pas.isNotEmpty;
    final rgE = mitWeiche ? 0.0 : (ser ? o.rg / nd : o.rg * nd), uE = ser ? o.u / nd : o.u, U = o.u;
    final genau = d.leb != 0 || d.ke != 0 || d.rss != 0, v = d.vorn, h = d.hinten;
    final vv = (v * N + v) * 2, hh = (h * N + h) * 2, vh = (v * N + h) * 2, hv = (h * N + v) * 2;
    final ut0 = m.sqrt(d.pe * d.re) * (ser ? nd : 1), wx = 10 * log10(rho * c / ang / 4e-10), M = K.mehr;

    for (var i = 0; i < F; i++) {
      final wi = w[i], yo = i * B;
      var er = d.re * (o.heiss == null ? 1 : o.heiss![i]) + rgE, ei = wi * (genau ? d.leb : d.le);
      if (genau) {
        var a = 0.0, b = 0.0;
        if (d.le != 0) b -= 1 / (wi * d.le);
        if (d.rss != 0) a += 1 / d.rss;
        if (d.ke != 0) {
          final g = 1 / (d.ke * m.sqrt(2 * wi));
          a += g;
          b -= g;
        }
        if (a != 0 || b != 0) {
          final g = 1 / (a * a + b * b);
          er += a * g;
          ei -= b * g;
        }
      }
      final en = 1 / (er * er + ei * ei), cn = 1 / (wi * (d.ams * d.ams + d.cms * d.cms));
      final mr = d.rms + d.ams * cn + d.bl * d.bl * er * en, mi = wi * d.mmd - d.cms * cn - d.bl * d.bl * ei * en, mn = 1 / (mr * mr + mi * mi);
      final ya = nd * d.sd * d.sd * mn, yr = ya * mr, yi = -ya * mi;
      Y[yo + vv] += yr;
      Y[yo + vv + 1] += yi;
      Y[yo + hh] += yr;
      Y[yo + hh + 1] += yi;
      Y[yo + vh] -= yr;
      Y[yo + vh + 1] -= yi;
      Y[yo + hv] -= yr;
      Y[yo + hv + 1] -= yi;
      final pr = er * mr - ei * mi, pi = er * mi + ei * mr, pn = nd * d.sd * d.bl * uE / (pr * pr + pi * pi);
      q.fillRange(0, N * 2, 0);
      q[v * 2] = pr * pn;
      q[v * 2 + 1] = -pi * pn;
      q[h * 2] = -q[v * 2];
      q[h * 2 + 1] = -q[v * 2 + 1];
      _loese(Y, yo, q, N);

      // Schnelle der Membran = (Bl U / Ze - Sd dp) / Zm, dann Strom und Impedanz
      final fr = d.bl * uE * er * en - d.sd * (q[v * 2] - q[h * 2]), fi = -d.bl * uE * ei * en - d.sd * (q[v * 2 + 1] - q[h * 2 + 1]);
      final sr = (fr * mr + fi * mi) * mn, si = (fi * mr - fr * mi) * mn;
      final a0 = uE - d.bl * sr, b0 = -d.bl * si;
      var ir = (a0 * er + b0 * ei) * en, ii = (b0 * er - a0 * ei) * en;
      if (!ser) {
        ir *= nd;
        ii *= nd;
      }
      var i2 = ir * ir + ii * ii;
      final jn = U / i2;
      var zr = ir * jn - (mitWeiche ? 0 : o.rg), zi = -ii * jn, hr = 1.0, hi = 0.0, g = 1.0, ig = 0.0, ub = 0.0;
      if (mitWeiche) {
        final (hw, z) = weiche(pas, wi, Komplex(zr, zi));
        final zg = z + Komplex(o.rg), x = hw * z / zg;
        hr = x.re;
        hi = x.im;
        g = x.betrag;
        ub = U * g;
        zr = z.re;
        zi = z.im;
        ig = U / zg.betrag;
      }
      if (merke != null) {
        merke.setAll(i * 9, [zr, zi, hr, hi, g, ig, ub, ir, ii]);
        continue;
      }
      if (strom != null) {
        final a = i * 9;
        zr = strom[a];
        zi = strom[a + 1];
        hr = strom[a + 2];
        hi = strom[a + 3];
        g = strom[a + 4];
        ig = strom[a + 5];
        ub = strom[a + 6];
        ir = strom[a + 7];
        ii = strom[a + 8];
        i2 = ir * ir + ii * ii;
      }
      final brauchtStrom = alles || o.wirkleistung || o.pamp > 0 || o.iamp > 0;
      var pw = 0.0, pbox = 0.0;
      if (brauchtStrom) {
        if (!mitWeiche) {
          ig = m.sqrt(i2);
          ub = ig * m.sqrt(zr * zr + zi * zi);
        }
        pw = ig * ig * zr;
        pbox = mitWeiche ? U * ir * g * g : pw;
      }
      final H = o.filter == null ? Komplex.eins : o.filter!(f[i]);
      final gr = H.re * hr - H.im * hi, gi = H.re * hi + H.im * hr, ga = o.filter == null ? g : g * H.betrag;
      final raum = o.raum == null ? 0.0 : o.raum!(f[i]), dbG = (ga == 1 ? 0 : 20 * log10(ga)) + raum;
      final sm = m.sqrt(sr * sr + si * si), x = m.sqrt2 * sm / wi;
      K.z[i] = m.sqrt(zr * zr + zi * zi) / o.boxen;
      K.zPhase[i] = m.atan2(zi, zr) * 180 / m.pi;
      K.hub[i] = x * 1000 * ga;

      // Oeffnungen: Pegel aus der Leistung jeder Oeffnung, phasenrichtig summiert (wie Hornresp)
      var s1 = 0.0, s2 = 0.0, t1 = 0.0, t2 = 0.0, wsum = 0.0, vmax = 0.0, xp = 0.0;
      double cw = 1, sw = 0;
      if (o.weg != 0) {
        cw = m.cos(wi / c * o.weg);
        sw = -m.sin(wi / c * o.weg);
      }
      for (var k = 0; k < op.length; k++) {
        final e = op[k], r = st[k].r[i], a = r + e.reibung, b = st[k].x[i] + (e.istPassiv ? wi * e.masse - e.feder / wi : 0), nn = 1 / (a * a + b * b);
        final p1 = q[e.i * 2], p2 = q[e.i * 2 + 1];
        var q1 = (p1 * a + p2 * b) * nn, q2 = (p2 * a - p1 * b) * nn;
        if (o.weg != 0 && !e.istMembran) (q1, q2) = (q1 * cw - q2 * sw, q1 * sw + q2 * cw);
        final wr = m.sqrt(r), qb = m.sqrt(q1 * q1 + q2 * q2), vk = m.sqrt2 * qb / e.s;
        s1 += q1 * wr;
        s2 += q2 * wr;
        t1 += q1;
        t2 += q2;
        if (e.istPassiv) {
          xp = vk / wi;
        } else if (!e.istMembran && vk > vmax) {
          vmax = vk;
        }
        wsum += qb * qb * r;
        if (M != null) {
          M.pegel[k][i] = 20 * log10(m.max(qb * wr, 1e-150)) + wx + dbG;
          M.phasen[k][i] = m.atan2(q1 * gr - q2 * gi, -(q1 * gi + q2 * gr)) * 180 / m.pi;
          M.geschwindigkeit[k][i] = vk;
        }
      }
      var ws = s1 * s1 + s2 * s2;
      if (o.abst > 0) {
        // auseinander liegende Oeffnungen: ueber alle Richtungen gemittelt addieren sich nur die langen Wellen
        final x = wi / c * o.abst;
        ws = wsum + (ws - wsum) * m.sin(x) / x;
      }
      final spl = 10 * log10(m.max(ws, 1e-300)) + wx;
      // Grenzen als Spannung am Ausgang der Endstufe. Ein aktiver Filter sitzt davor und aendert sie nicht.
      final ux = U * d.xmax / m.max(x * g, 1e-30), ut = o.wirkleistung ? U * m.sqrt(d.pe * nd / m.max(pbox, 1e-30)) : ut0 / g;
      var ue = o.umax;
      if (o.pamp > 0) ue = m.min(ue, U * m.sqrt(o.pamp / m.max(pw * o.boxen, 1e-30)));
      if (o.iamp > 0) ue = m.min(ue, U * o.iamp / (ig * o.boxen));
      final um = m.min(m.min(ux, ut), ue), mg = um / U * g;
      K.uMax[i] = um;
      K.grenze[i] = um == ux ? 0 : (um == ut ? 1 : 2);
      K.spl[i] = spl + dbG;
      K.splMax[i] = spl + 20 * log10(mg) + raum;
      K.v[i] = vmax * mg;
      K.hubPm[i] = xp * 1000 * mg;
      if (innen) {
        var vi = 0.0;
        for (final (t, y) in kanaele) {
          final a = t.i * 2, b = t.j * 2, g = i * 4;
          final q1 = y[g] * q[a] - y[g + 1] * q[a + 1] + y[g + 2] * q[b] - y[g + 3] * q[b + 1], q2 = y[g] * q[a + 1] + y[g + 1] * q[a] + y[g + 2] * q[b + 1] + y[g + 3] * q[b];
          vi = m.max(vi, m.sqrt2 * m.sqrt(q1 * q1 + q2 * q2) / t.flaeche);
        }
        K.vInnen[i] = vi * mg;
      }
      // Winkel von j q G
      K.phase[i] = m.atan2(t1 * gr - t2 * gi, -(t1 * gi + t2 * gr));
      if (M != null) {
        for (final a in M.geschwindigkeit) a[i] *= mg;
        final hf = H.betrag, p1 = q[v * 2], p2 = q[v * 2 + 1];
        M.achse[i] = 20 * log10(m.max(wi * rho / (o.ang / o.boxen) * m.sqrt(t1 * t1 + t2 * t2), 1e-150) / 2e-5) + dbG;
        M.wirkungsgrad[i] = 100 * wsum * (mitWeiche ? g * g : 1) / pw;
        M.leistung[i] = pw * hf * hf * o.boxen;
        M.strom[i] = ig * hf * o.boxen;
        M.spannung[i] = ub * hf;
        M.schnelle[i] = sm * ga;
        M.druckVorn[i] = m.sqrt(p1 * p1 + p2 * p2) * ga;
        M.druckHinten[i] = m.sqrt(q[h * 2] * q[h * 2] + q[h * 2 + 1] * q[h * 2 + 1]) * ga;
        final double z1, z2;
        if (yh != null) {
          final a = n.hals!.i * 2, b = n.hals!.j * 2, g = i * 4;
          final u1 = yh[g] * q[a] - yh[g + 1] * q[a + 1] + yh[g + 2] * q[b] - yh[g + 3] * q[b + 1];
          final u2 = yh[g] * q[a + 1] + yh[g + 1] * q[a] + yh[g + 2] * q[b + 1] + yh[g + 3] * q[b];
          (z1, z2) = cdiv(q[a], q[a + 1], u1, u2);
        } else {
          final u1 = sr * nd * d.sd - (kv![i * 2] * p1 - kv[i * 2 + 1] * p2), u2 = si * nd * d.sd - (kv[i * 2] * p2 + kv[i * 2 + 1] * p1);
          (z1, z2) = cdiv(p1, p2, u1, u2);
        }
        final zn = n.s0 / (rho * c);
        M.halsR[i] = z1 * zn;
        M.halsX[i] = z2 * zn;
      }
    }
    if (merke == null) laufzeit(K.phase, w, K.gd);
    return K;
  }

  /// Einen Eintrag der Matrix je Frequenz zu [ziel] zaehlen, [q] = -1 vor und 1 nach dem Einbau eines Bauteils gibt dessen Anteil.
  void _merke(Float64List Y, Float64List ziel, int o, int e, int B, double q) {
    for (var i = 0; i < F; i++) {
      ziel[i * 4 + o] += q * Y[i * B + e];
      ziel[i * 4 + o + 1] += q * Y[i * B + e + 1];
    }
  }

  /// Ist ein verlustfreier Kanal genau ein Vielfaches der halben Wellenlaenge lang, wird B = 0 und die Leitwertmatrix unendlich.
  /// Eine winzige Masse am Eingang (ein Milliardstel von rho c / S) haelt sie endlich, ohne das Ergebnis zu aendern.
  void _entarte(List<Stueck> st, double z) {
    if (_kette.komplex || st.isEmpty) return;
    final e = st.first, d = 3e-9 * z / (e.par ? e.a : e.a * e.a), x = _kette.re;
    for (var o = 0; o < F * 4; o += 4) {
      if (x[o + 1].abs() >= d) continue;
      final v = x[o] * x[o + 1] < 0 ? -d : d;
      x[o + 1] += x[o] * v;
      x[o + 3] -= x[o + 2] * v;
    }
  }

  void _kanal(Kanal t, int N, int B, Float64List Y) {
    final K = _kette, a = t.i, b = t.j, aa = (a * N + a) * 2, bb = (b * N + b) * 2, ab = (a * N + b) * 2, ba = (b * N + a) * 2;
    if (!K.komplex) {
      final x = K.re;
      for (var i = 0, o = 0, y = 0; i < F; i++, o += 4, y += B) {
        final A = t.um ? x[o + 3] : x[o], D = t.um ? x[o] : x[o + 3];
        if (b < 0) {
          Y[y + aa + 1] -= x[o + 2] / D;
          continue;
        }
        final g = 1 / x[o + 1];
        Y[y + aa + 1] += A * g;
        Y[y + bb + 1] += D * g;
        Y[y + ab + 1] -= g;
        Y[y + ba + 1] -= g;
      }
      return;
    }
    final x = K.ko;
    for (var i = 0, o = 0, y = 0; i < F; i++, o += 8, y += B) {
      final Ao = t.um ? o + 6 : o, Do = t.um ? o : o + 6;
      if (b < 0) {
        final (r, j) = cdiv(x[o + 4], x[o + 5], x[Do], x[Do + 1]);
        Y[y + aa] -= r;
        Y[y + aa + 1] -= j;
        continue;
      }
      final br = x[o + 2], bi = x[o + 3], n = 1 / (br * br + bi * bi), gr = br * n, gi = -bi * n, e = m.exp(-K.mass[i]);
      Y[y + aa] -= x[Ao] * gr - x[Ao + 1] * gi;
      Y[y + aa + 1] -= x[Ao] * gi + x[Ao + 1] * gr;
      Y[y + bb] -= x[Do] * gr - x[Do + 1] * gi;
      Y[y + bb + 1] -= x[Do] * gi + x[Do + 1] * gr;
      Y[y + ab] += gr * e;
      Y[y + ab + 1] += gi * e;
      Y[y + ba] += gr * e;
      Y[y + ba + 1] += gi * e;
    }
  }
}

/// Phase [ph] (Bogenmass) entfalten, Gruppenlaufzeit in ms nach [gd] (zweite Ordnung, auch auf ungleichem Raster), Phase danach in Grad.
void laufzeit(Float64List ph, Float64List w, Float64List gd) {
  final n = ph.length;
  for (var i = 1; i < n; i++) ph[i] -= 2 * m.pi * ((ph[i] - ph[i - 1]) / (2 * m.pi)).roundToDouble();
  if (n > 2) {
    gd[0] = -(ph[1] - ph[0]) / (w[1] - w[0]) * 1000;
    gd[n - 1] = -(ph[n - 1] - ph[n - 2]) / (w[n - 1] - w[n - 2]) * 1000;
    for (var i = 1; i < n - 1; i++) {
      final a = w[i] - w[i - 1], b = w[i + 1] - w[i];
      gd[i] = -(a * a * (ph[i + 1] - ph[i]) + b * b * (ph[i] - ph[i - 1])) / (a * b * (a + b)) * 1000;
    }
  } else {
    gd.fillRange(0, n, 0);
  }
  for (var i = 0; i < n; i++) ph[i] = (ph[i] - 2 * m.pi * (ph[i] / (2 * m.pi)).roundToDouble()) * 180 / m.pi;
}

/// Gauss mit Spaltenpivot, N x N komplex, Matrix ab [o] in [y]. Loesung steht danach in [q].
void _loese(Float64List y, int o, Float64List q, int N) {
  final z = N * 2;
  for (var k = 0; k < N - 1; k++) {
    var p = k, best = -1.0;
    for (var r = k; r < N; r++) {
      final i = o + r * z + k * 2, a = y[i], b = y[i + 1], g = a * a + b * b;
      if (g > best) {
        best = g;
        p = r;
      }
    }
    final kz = o + k * z;
    if (p != k) {
      final pz = o + p * z;
      for (var s = k * 2; s < z; s++) {
        final t = y[pz + s];
        y[pz + s] = y[kz + s];
        y[kz + s] = t;
      }
      for (var s = 0; s < 2; s++) {
        final t = q[p * 2 + s];
        q[p * 2 + s] = q[k * 2 + s];
        q[k * 2 + s] = t;
      }
    }
    final kr = y[kz + k * 2], ki = y[kz + k * 2 + 1], n = 1 / best, qr = q[k * 2], qi = q[k * 2 + 1];
    for (var r = k + 1; r < N; r++) {
      final rz = o + r * z, a = y[rz + k * 2], b = y[rz + k * 2 + 1];
      if (a == 0 && b == 0) continue;
      final gr = (a * kr + b * ki) * n, gi = (b * kr - a * ki) * n;
      for (var s = k * 2 + 2; s < z; s += 2) {
        final u = y[kz + s], v = y[kz + s + 1];
        y[rz + s] -= gr * u - gi * v;
        y[rz + s + 1] -= gr * v + gi * u;
      }
      q[r * 2] -= gr * qr - gi * qi;
      q[r * 2 + 1] -= gr * qi + gi * qr;
    }
  }
  for (var k = N - 1; k >= 0; k--) {
    final kz = o + k * z;
    var a = q[k * 2], b = q[k * 2 + 1];
    for (var s = k + 1; s < N; s++) {
      final u = y[kz + s * 2], v = y[kz + s * 2 + 1], c = q[s * 2], d = q[s * 2 + 1];
      a -= u * c - v * d;
      b -= u * d + v * c;
    }
    final (r, i) = cdiv(a, b, y[kz + k * 2], y[kz + k * 2 + 1]);
    q[k * 2] = r;
    q[k * 2 + 1] = i;
  }
}
