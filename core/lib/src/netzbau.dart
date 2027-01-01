/// Geprueften Entwurf in ein Netzwerk uebersetzen. Dazu Abstimmungen, Luftvolumen, Ersatztreiber.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'filter.dart';
import 'kanal.dart';
import 'loeser.dart';
import 'tabellen.dart';
import 'text.dart';

/// Daemmung ueber `fill`: grobe Schaetzung, nicht abgeglichen. Verlustfaktor und scheinbar groesseres Volumen.
const _eta = [0.0, .05, .15, .3], _fvol = [1.0, 1.03, 1.08, 1.15];

/// Endkorrektur in Radien: innen (an Hornresp abgelesen) und aussen (Kolben in der Wand).
const _ei = .6133, _ea = 8 / (3 * m.pi);

double zahl(Map o, String k, [double sonst = 0]) => (o[k] as num?)?.toDouble() ?? sonst;

/// Raumwinkel je Box in Vielfachen von Pi: gleiche Boxen nebeneinander teilen sich den Raum.
double raumwinkel(Json d) => zahl(d['env'], 'ang') / zahl(d['env'], 'boxen', 1);

/// Hat die Box einen eckigen Port (Breite pb, Hoehe ph)?
bool portEckig(Map b) => zahl(b, 'pb') > 0 && zahl(b, 'ph') > 0;

/// Durchmesser (cm) eines Ports. Ein eckiger zaehlt wie ein runder mit gleicher Flaeche, so rechnet auch Hornresp.
double portD(Map b) => portEckig(b) ? 2 * m.sqrt(zahl(b, 'pb') * zahl(b, 'ph') / m.pi) : zahl(b, 'd');

/// Flaeche (cm²) aller Ports zusammen.
double portflaeche(Map b) => zahl(b, 'np') * (portEckig(b) ? zahl(b, 'pb') * zahl(b, 'ph') : m.pi * zahl(b, 'd') * zahl(b, 'd') / 4);

/// Masse eines Ports als Text: "12" oder "30 x 5".
String portmass(Map b) => portEckig(b) ? '${g6(zahl(b, 'pb'))} x ${g6(zahl(b, 'ph'))}' : g6(zahl(b, 'd'));

double _portS(Map b) => portflaeche(b) / 1e4;

/// Endkorrekturen (m): innen je Port, aussen alle Ports zusammen als eine Oeffnung.
double _portEnde(Map b, double ang) => portD(b) / 200 * (zahl(b, 'ek') + _ea * m.sqrt(zahl(b, 'np') * 2 / ang));

/// Strahlt die Rueckseite der Membran frei? Bei geschlossener Muendung ohne Port immer, sonst kaeme kein Schall heraus.
bool rueckOffen(Map b) => !(zahl(b, 'vrc') > 0) || zahl(b, 'zu') > 0 && !(zahl(b, 'pa') > 0);

double _portF(Map b, double liter, double c, double ang) => c / (2 * m.pi) * m.sqrt(_portS(b) / (liter / 1000 * (zahl(b, 'lp') / 100 + _portEnde(b, ang))));

/// Volumen (L), auf das der Port abgestimmt ist, mit der geschaetzten Wirkung der Daemmung.
double portKammer(Json d) {
  final b = d[d['type']] as Map;
  return d['type'] == 'br' ? zahl(b, 'vb') * _fvol[(b['fill'] as num).toInt()] : zahl(b, 'vf');
}

/// Portlaenge (cm) fuer eine Abstimmung [f] (Hz).
double portlaenge(Json d, double f) {
  final b = d[d['type']] as Map;
  return (_portS(b) / (portKammer(d) / 1000) * m.pow(zahl(d['env'], 'c') / (2 * m.pi * f), 2) - _portEnde(b, raumwinkel(d))) * 100;
}

List<int> kammern(String typ) => ({for (final p in familie[typ]!.$2.values) ...[p.$1, p.$2], familie[typ]!.$1.$1, familie[typ]!.$1.$2}..remove(0)).toList()..sort();

/// Tiefste Eigenfrequenz der Kammern und Kanaele (Hz), Membran festgehalten. Darauf bezieht Hornresp QL.
double _familieF(String typ, Map b, double c, double ang) {
  final ports = familie[typ]!.$2.entries.toList(), ks = kammern(typ), v = {for (final k in ks) k: zahl(b, 'v$k') / 1000}, n = ports.length;
  final g = <double>[];
  for (final MapEntry(key: i, value: (x, y, ek)) in ports) {
    final a = zahl(b, 'a$i') / 1e4, l = zahl(b, 'l$i') / 100, vp = a * l;
    v[x] = v[x]! + vp * (y > 0 ? .5 : 1 / 3);
    if (y > 0) v[y] = v[y]! + vp * .5;
    g.add(a / (l + (ek > 0 ? ek : _ei + _ea * m.sqrt(2 / ang)) * m.sqrt(a / m.pi)));
  }
  int s(int p, int k) => (ports[p].value.$1 == k ? 1 : 0) - (ports[p].value.$2 == k ? 1 : 0);
  final A = [
    for (var p = 0; p < n; p++) [for (var q = 0; q < n; q++) m.sqrt(g[p] * g[q]) * ks.fold(0.0, (z, k) => z + s(p, k) * s(q, k) / v[k]!)],
  ];
  // Jacobi-Drehungen fuer die symmetrische Matrix
  for (var r = 0; r < 30; r++) {
    var fertig = true;
    for (var p = 0; p < n; p++) {
      for (var q = p + 1; q < n; q++) {
        if (A[p][q].abs() <= 1e-16 * m.sqrt((A[p][p] * A[q][q]).abs())) continue;
        fertig = false;
        final h = (A[q][q] - A[p][p]) / (2 * A[p][q]), t = (h >= 0 ? 1 : -1) / (h.abs() + m.sqrt(h * h + 1)), co = 1 / m.sqrt(t * t + 1), si = t * co;
        for (var k = 0; k < n; k++) {
          final a = A[k][p], z = A[k][q];
          A[k][p] = co * a - si * z;
          A[k][q] = si * a + co * z;
        }
        for (var k = 0; k < n; k++) {
          final a = A[p][k], z = A[q][k];
          A[p][k] = co * a - si * z;
          A[q][k] = si * a + co * z;
        }
      }
    }
    if (fertig) break;
  }
  final w = [for (var i = 0; i < n; i++) m.sqrt(m.max(A[i][i], 0))], mx = w.reduce(m.max);
  // bei zwei verbundenen Kammern mit je einem Kanal nach aussen ist ein Zustand nur ein Kreisstrom (0 Hz)
  return c / (2 * m.pi) * w.where((x) => x > 1e-3 * mx).reduce(m.min);
}

/// Abstimmung in Hz, null wenn die Bauform keine hat.
double? abstimmung(Json d) {
  final typ = d['type'] as String, b = d[typ] as Map, e = d['env'] as Map, c = zahl(e, 'c'), ang = raumwinkel(d);
  if (typ == 'br' || typ == 'bp') return _portF(b, portKammer(d), c, ang);
  if (typ == 'pm') {
    final s = zahl(b, 'sp') / 1e4, n = zahl(b, 'np'), rho = zahl(e, 'rho'), q = n * s * s;
    final mm = (zahl(b, 'mmp') + zahl(b, 'mz')) / 1e3 / q + rho * _ea * m.sqrt(2 / ang) / m.sqrt(m.pi * n * s);
    return m.sqrt((1 / (zahl(b, 'cmp') / 1e3 * q) + rho * c * c / (zahl(b, 'vb') / 1000 * _fvol[(b['fill'] as num).toInt()])) / mm) / (2 * m.pi);
  }
  return familie.containsKey(typ) ? _familieF(typ, b, c, ang) : null;
}

/// Zwei Treiber hintereinander (isobarisch) wirken wie einer mit doppelter Masse und halber Nachgiebigkeit.
Json ersatztreiber(Json drv) {
  final iso = zahl(drv, 'iso');
  if (iso == 0) return drv;
  final r = iso == 2 ? 2.0 : .5;
  double w(String k, double q) => zahl(drv, k) * q;
  return {
    ...drv, 're': w('re', r), 'le': w('le', r), 'leb': w('leb', r), 'ke': w('ke', r), 'rss': w('rss', r), 'bl': w('bl', iso == 2 ? 2 : 1), 'mmd': w('mmd', 2), //
    'cms': w('cms', .5), 'rms': w('rms', 2), 'ams': w('ams', .5), 'pe': w('pe', 2), 'iso': 0,
  };
}

List<Stueck> _strecke(num a0, List segs, int von, int bis) {
  final out = <Stueck>[];
  for (var i = von; i < bis; i++) {
    final s = segs[i] as Map, a = (s['von'] ?? (i > 0 ? segs[i - 1]['s'] : a0)) as num;
    out.addAll(abschnitt(s['form'], a / 1e4, zahl(s, 's') / 1e4, zahl(s, 'l') / 100, t: zahl(s, 't', hypT), fr: zahl(s, 'fr'), fa: zahl(s, 'fa', 100)));
  }
  return out;
}

/// Geprueften Entwurf in ein Netz uebersetzen.
Netz netz(Json d) {
  final typ = d['type'] as String, b = d[typ] as Map, e = d['env'] as Map, D = ersatztreiber(d['drv']), c = zahl(e, 'c'), rho = zahl(e, 'rho'), rc2 = rho * c * c;
  final sd = zahl(D, 'sd') / 1e4 * zahl(D, 'n'), teile = <Bauteil>[];
  double w(String k) => zahl(b, k);
  var n = 0;
  int kn() => n++;
  void box(int i, double liter, [bool daemmung = false]) {
    final fr = daemmung ? w('fr') : 0.0, fill = daemmung ? w('fill').toInt() : 0;
    teile.add(fr > 0 ? Kammer(i, liter / 1000, fr: fr) : Kammer(i, liter / 1000 * _fvol[fill], eta: _eta[fill]));
  }

  void kanal(int i, int? j, List<Stueck> st, {bool um = false}) => teile.add(Kanal(i, j ?? -1, st, um: um));
  void aussen(int i, double s, double l, String name) {
    final o = kn();
    kanal(i, o, rohr(s, l));
    teile.add(Oeffnung(o, s, name));
  }

  void leck(int i, double liter, double f) => teile.add(Leck(i, w('ql') * rc2 / (2 * m.pi * f * liter / 1000)));
  void port(int i) {
    aussen(i, _portS(b), w('lp') / 100 + w('ek') * portD(b) / 200, 'Port');
    // QL bezieht sich wie bei Hornresp auf eine Frequenz, bei der ein Drittel der Portluft mitfedert
    if (w('ql') > 0) leck(i, portKammer(d), _portF(b, portKammer(d) + _portS(b) * w('lp') * 10 / 3, c, raumwinkel(d)));
  }

  /// Kammer mit Tiefe als Rohr, am Ende geschlossen, sonst reines Volumen. Mit tal liegt der Daemmstoff nur als Schicht am hinteren Ende, ohne
  /// Tiefe gilt dann die Kante eines gleich grossen Wuerfels.
  void kammer(int i, double liter) {
    final v = liter / 1000, tal = w('tal'), l = w('lrc') > 0 ? w('lrc') / 100 : (w('fr') > 0 && tal > 0 ? m.pow(v, 1 / 3).toDouble() : 0.0);
    if (l == 0) return box(i, liter, true);
    kanal(i, null, abschnitt('con', v / l, v / l, l, fr: w('fr'), fa: tal > 0 ? -m.min(100.0, tal / l) : 100));
  }

  /// Port der Rueckkammer beim Horn, Endkorrektur wie beim Bassreflex in Hornresp.
  void hornPort(int i) {
    final s = w('pa') / 1e4, r = m.sqrt(s / m.pi), g = m.sqrt(2 / raumwinkel(d)), l = zahl(b, 'pl', 20) / 100, l1 = l + .1952 * m.pi * g * r, v = w('vrc') / 1000;
    aussen(i, s, l1, 'Port');
    if (w('pq') > 0) teile.add(Leck(i, w('pq') * rc2 / (c * m.sqrt(s / ((v + s * l / 3) * (l1 + _ea * g * r))) * v)));
  }

  int membran() {
    final i = kn();
    teile.add(Oeffnung(i, sd, 'Membran'));
    return i;
  }

  int rueck() {
    if (rueckOffen(b)) return membran();
    final r = kn();
    if (w('pa') > 0 && w('lrc') > 0) {
      // Port an der Rueckwand, dazwischen die Kammer als Rohr
      final j = kn(), l = w('lrc') / 100;
      kanal(r, j, rohr(w('vrc') / 1000 / l, l, w('fr')));
      hornPort(j);
    } else {
      kammer(r, w('vrc'));
      if (w('pa') > 0) hornPort(r);
    }
    return r;
  }

  List<Stueck> kegel(double s1, double s2, double l) => abschnitt('con', s1, s2, l);

  late int vorn, hinten;
  if (familie[typ] case ((final v, final h), final ports)) {
    final k = {for (final i in kammern(typ)) i: kn()};
    if (v == 0) k[0] = membran();
    final f = w('ql') > 0 ? _familieF(typ, b, c, raumwinkel(d)) : 0.0;
    for (final i in kammern(typ)) {
      box(k[i]!, w('v$i'));
      if (f > 0 && ports.values.any((p) => p.$1 == i && p.$2 == 0)) leck(k[i]!, w('v$i'), f);
    }
    for (final MapEntry(key: i, value: (x, y, ek)) in ports.entries) {
      final s = w('a$i') / 1e4, l = w('l$i') / 100, r = m.sqrt(s / m.pi);
      y > 0 ? kanal(k[x]!, k[y], rohr(s, l + ek * r)) : aussen(k[x]!, s, l + _ei * r, 'Kanal $i');
    }
    vorn = k[v]!;
    hinten = k[h]!;
  } else {
    switch (typ) {
      case 'closed' || 'br' || 'pm':
        vorn = membran();
        hinten = kn();
        typ == 'closed' ? kammer(hinten, w('vb')) : box(hinten, w('vb'), true);
        if (typ == 'br') port(hinten);
        if (typ == 'pm') {
          // gleiche Passivmembranen strahlen zusammen wie eine Oeffnung (wie Hornresp Sp1 bis Sp9)
          final s = w('sp') / 1e4, q = s * s * w('np');
          teile.add(Oeffnung(hinten, s * w('np'), 'Passivmembran', masse: (w('mmp') + w('mz')) / 1e3 / q, feder: 1 / (w('cmp') / 1e3 * q), reibung: w('rmp') / q));
        }
      case 'bp':
        vorn = kn();
        hinten = kn();
        box(hinten, w('vr'), true);
        box(vorn, w('vf'));
        port(vorn);
      case 'tl':
        vorn = membran();
        hinten = kn();
        final o = kn(), segs = b['segs'] as List;
        kanal(hinten, o, _strecke(b['a0'], segs, 0, segs.length));
        teile.add(Oeffnung(o, zahl(segs.last, 's') / 1e4, 'Oeffnung'));
      case 'pf':
        vorn = kn();
        hinten = kn();
        final j = kn(), o = kn(), sm = w('sm') / 1e4;
        // Vorderseite ueber die Kammer in den langen Weg, Magnetseite in den kurzen, wie in gebauten Paraflex-Boxen
        box(vorn, w('vc'));
        kanal(hinten, j, kegel(w('ss') / 1e4, sm, w('ls') / 100));
        kanal(vorn, j, rohr(w('sl') / 1e4, w('ll') / 100));
        kanal(j, o, rohr(sm, w('le') / 100));
        teile.add(Oeffnung(o, sm, 'Muendung'));
      default:
        // Hoerner: Knoten nur dort, wo etwas anschliesst, dazwischen werden die Abschnitte zusammengefasst
        final segs = b['segs'] as List, nS = segs.length;
        final an = switch (typ) { 'th' => [w('tap1').toInt(), w('tap2').toInt()], 'ph' => [1, 3], 'horn' => [0], _ => [w('tap').toInt()] };
        final zu = w('zu') > 0, stellen = {...an, nS}.toList()..sort(), no = {for (final i in stellen) if (!zu || i < nS) i: kn()};
        if (stellen.first > 0) kanal(no[stellen.first]!, null, _strecke(b['a0'], segs, 0, stellen.first), um: true);
        for (var i = 1; i < stellen.length; i++) kanal(no[stellen[i - 1]]!, no[stellen[i]], _strecke(b['a0'], segs, stellen[i - 1], stellen[i]));
        if (!zu) teile.add(Oeffnung(no[nS]!, zahl(segs.last, 's') / 1e4, 'Muendung'));
        vorn = no[an.first]!;
        void vorkammer() {
          if (w('atc') > 0) {
            final q = kn(), a = w('atc') / 1e4;
            kanal(q, vorn, rohr(a, w('vtc') / 1000 / a));
            vorn = q;
          } else {
            box(vorn, w('vtc'));
          }
        }
        switch (typ) {
          case 'th':
            hinten = no[an[1]]!;
          case 'ph':
            // Aufbau aus dem Systemmodell von Hornresp
            final s6 = w('s6') / 1e4, s8 = w('s8') / 1e4, l5 = w('l5') / 100, l6 = w('l6') / 100, art = w('art').toInt();
            final f6 = phFormen[w('f6').toInt()], f7 = phFormen[w('f7').toInt()], s7 = phS7(b) / 1e4, r = kn();
            kanal(r, null, abschnitt(f6, s7, s6, l5, fr: w('fr5')));
            final w6 = abschnitt(f6, s7, s8, l6, fr: w('fr6')), w7 = abschnitt(f7, s8, w('s9') / 1e4, w('l7') / 100, fr: w('fr7'));
            if (art <= 2) {
              // PH1, PH2: Abschnitt 6 und 7 hintereinander zum Horn
              kanal(r, no[art == 1 ? 3 : 1], [...w6, ...w7]);
              // Polung wie Hornresp: bei PH1 zeigt die Vorderseite ins Horn, bei PH2 in die Kammer
              (vorn, hinten) = art == 1 ? (no[1]!, r) : (r, no[3]!);
            } else {
              // PH3, PH4: Abschnitt 7 sitzt am Treiber
              final q = kn();
              kanal(r, no[art == 3 ? 3 : 1], w6);
              art == 3 ? kanal(q, no[1], w7) : kanal(q, r, w7);
              // Vorderseite am Abschnitt 7, auch das wie Hornresp
              (vorn, hinten) = (q, art == 3 ? r : no[3]!);
            }
          case 'ch':
            if (w('vtc') > 0) {
              if (w('ap') > 0) {
                // am Hals laeuft der Kanal konisch auf S1 zu, beim seitlichen Treiber ist er gerade (wie Hornresp)
                final q = kn();
                kanal(q, vorn, kegel(w('ap') / 1e4, (w('tap') > 0 ? w('ap') : w('a0')) / 1e4, w('lp') / 100));
                vorn = q;
              }
              vorkammer();
            }
            hinten = kn();
            final o = kn(), s2 = b['segs2'] as List;
            if (w('vrc') > 0) box(hinten, w('vrc'));
            kanal(hinten, o, _strecke(b['a5'], s2, 0, s2.length));
            teile.add(Oeffnung(o, zahl(s2.last, 's') / 1e4, 'Muendung hinten'));
          default:
            if (typ == 'horn' && w('vtc') > 0) vorkammer();
            hinten = rueck();
        }
    }
  }
  double t(String k, [double q = 1]) => zahl(D, k) * q;
  // Paraflex: Impedanz wie in Hornresp am Anfang von Abschnitt 2 ins Horn hinein
  final hals = typ == 'ph' ? zahl((b['segs'] as List)[1], 'von', zahl((b['segs'] as List)[0], 's')) / 1e4 : (const ['horn', 'od', 'th', 'ch'].contains(typ) ? w('a0') / 1e4 : sd);
  final treiber = Treiber(re: t('re'), le: t('le', 1e-3), leb: t('leb', 1e-3), ke: t('ke'), rss: t('rss'), bl: t('bl'), mmd: t('mmd', 1e-3), cms: t('cms', 1e-3), rms: t('rms'), vl: t('vl') > 0,
      ams: t('ams', 1e-3), sd: t('sd', 1e-4), xmax: t('xmax', 1e-3), pe: t('pe'), n: t('n').toInt(), seriell: D['wiring'] == 'seriell' && t('n') > 1, vorn: vorn, hinten: hinten);
  return Netz(n, teile, treiber, hals, hals: typ == 'ph' ? teile.whereType<Kanal>().elementAt(1) : null);
}

/// Unter der tiefsten Raummode steigt der Pegel. Glatter Uebergang, geschaetzt.
double Function(double) _raum(double f0, double jeOktave) {
  final n = jeOktave / 6.0206;
  return (f) => 10 * n * m.log(1 + (f0 / f) * (f0 / f)) / m.ln10;
}

List<Weichenteil> weichenteile(Json d) => [
      for (final e in (d['env']['passiv'] ?? const []) as List)
        Weichenteil(parallelZurBox: e['wo'] == 'p', innenParallel: e['innen'] == 'p', r: zahl(e, 'r'), l: zahl(e, 'l') / 1e3, c: zahl(e, 'c') / 1e6),
    ];

Umgebung umgebung(Json d) {
  final e = d['env'] as Map;
  return Umgebung(c: zahl(e, 'c'), rho: zahl(e, 'rho'), ang: zahl(e, 'ang') * m.pi, u: zahl(e, 'u'), rg: zahl(e, 'rg'), umax: zahl(e, 'umax'), pamp: zahl(e, 'pamp'), iamp: zahl(e, 'iamp'),
      weg: zahl(e, 'weg') / 100, abst: zahl(e, 'abst') / 100, boxen: zahl(e, 'boxen', 1).toInt(), wirkleistung: zahl(e, 'wirk') > 0, filter: filterAus(e['filter'] as Map?),
      raum: zahl(e, 'raumf') > 0 ? _raum(zahl(e, 'raumf'), zahl(e, 'raumd', 6)) : null, passiv: weichenteile(d));
}

/// Flaeche S7 (cm²) zwischen Abschnitt 5 und 6 der Paraflex. Hornresp fragt sie nicht ab: Beide Abschnitte sind ein Trichter von S6 nach S8.
double phS7(Map b) {
  final s6 = zahl(b, 's6'), s8 = zahl(b, 's8'), x = zahl(b, 'l5') / (zahl(b, 'l5') + zahl(b, 'l6'));
  return switch (zahl(b, 'f6').toInt()) {
    1 => s6 * m.pow(s8 / s6, x).toDouble(),
    2 => s6 + (s8 - s6) * x,
    _ => m.pow(m.sqrt(s6) + (m.sqrt(s8) - m.sqrt(s6)) * x, 2).toDouble(),
  };
}

/// Luft in Kammern, Kanaelen und Ports (L). Ohne Holz, Treiber und Versteifung.
double luftvolumen(Json d) {
  final typ = d['type'] as String, b = d[typ] as Map;
  double w(String k) => zahl(b, k);
  double kon(double s1, double s2, double l) => volumen('con', s1, s2, l) / 1000;
  double port() => _portS(b) * w('lp') * 10;
  if (typ == 'closed' || typ == 'pm') return w('vb');
  if (typ == 'br') return w('vb') + port();
  if (typ == 'bp') return w('vr') + w('vf') + port();
  if (typ == 'pf') return w('vc') + kon(w('ss'), w('sm'), w('ls')) + (w('sl') * w('ll') + w('sm') * w('le')) / 1000;
  if (familie[typ] case (_, final ports)) {
    return kammern(typ).fold(0.0, (v, k) => v + w('v$k')) + ports.keys.fold(0.0, (v, i) => v + w('a$i') * w('l$i')) / 1000;
  }
  var v = 0.0;
  for (final (li, an) in const [('segs', 'a0'), ('segs2', 'a5')]) {
    var a = w(an);
    for (final s in (b[li] ?? const []) as List) {
      v += volumen(s['form'], zahl(s, 'von', a), zahl(s, 's'), zahl(s, 'l'), zahl(s, 't', hypT)) / 1000;
      a = zahl(s, 's');
    }
  }
  if (typ == 'ph') {
    return v + (volumen(phFormen[w('f6').toInt()], w('s6'), w('s8'), w('l5') + w('l6')) + volumen(phFormen[w('f7').toInt()], w('s8'), w('s9'), w('l7'))) / 1000;
  }
  if (typ == 'ch' && w('vtc') > 0 && w('ap') > 0) v += kon(w('ap'), w('tap') > 0 ? w('ap') : w('a0'), w('lp'));
  return v + (rueckOffen(b) ? 0 : w('vrc') + w('pa') * (w('pa') > 0 ? zahl(b, 'pl', 20) : 0) / 1000) + w('vtc');
}
