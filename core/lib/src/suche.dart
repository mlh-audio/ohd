/// Gemeinsamer Suchkern von "Optimieren" und Treibersuche.
///
/// Jede Bauform hat ihre eigenen Suchmasse ([suchmasse]) und Startwerte ([startwerte]). Gesucht wird in vier Schritten: verteilte Varianten, CMA-ES von
/// mehreren Startpunkten (lernt, welche Masse zusammengehoeren), Gradient fuer den Feinschliff, zuletzt Runden auf Baumasse mit Nachziehen.
/// Alles laeuft mit festem Zufall: gleiche Eingabe, gleiches Ergebnis.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'auslegung.dart';
import 'entwurf.dart';
import 'netzbau.dart';
import 'pflichtenheft.dart';
import 'tabellen.dart';

/// Ein Suchmass in der Groesse, in der man denkt, z. B. Abstimmung statt Portlaenge. Gesucht wird logarithmisch zwischen [min] und [max].
/// Die Reihenfolge zaehlt: spaetere Masse duerfen auf fruehere bauen.
final class Suchmass {
  final String id, einheit;
  final double min, max;
  final double Function(Json) wert;
  final void Function(Json, double) setze;
  const Suchmass(this.id, this.einheit, this.min, this.max, this.wert, this.setze);

  double lage(Json d) => (m.log((wert(d).clamp(min, max)) / min) / m.log(max / min));
  void setzeLage(Json d, double x) => setze(d, min * m.pow(max / min, x.clamp(0.0, 1.0)));
}

/// Kleinster sinnvoller Schritt eines Masses beim Bauen.
double bauschritt(String einheit, double v) => switch (einheit) {
      'L' => v < 20 ? .1 : v < 100 ? .5 : 1,
      'cm²' => v < 100 ? 1 : v < 1000 ? 5 : 10,
      'cm' => v < 30 ? .1 : .5,
      'g' => v < 100 ? 1 : 5,
      'mm/N' => v < .1 ? .001 : .01,
      _ => m.pow(10, (m.log(v) / m.ln10).floor() - 1).toDouble(),
    };

double _runde(String einheit, double v) {
  final q = bauschritt(einheit, v);
  return double.parse(((v / q).round() * q).toStringAsFixed(3));
}

/// Niedriger sucht niemand einen Schlitz (cm): Die Reibung an den Waenden ist nicht mitgerechnet.
const _schlitz = 1.5;

/// Suchmasse eines Entwurfs. [bau]: die wirklichen Felder statt der Denkgroessen, fuer das Runden auf Baumasse.
List<Suchmass> suchmasse(Json d, Pflichtenheft g, {bool bau = false}) {
  final typ = d['type'] as String, b = d[typ] as Map, s = membran(d).$2, frei = (s * .5).clamp(60, 2500).toDouble();
  final liter = m.min(3000.0, g.volumen ?? frei), felder = typen[typ]!.felder;
  Suchmass feld(String k, double lo, double hi, [String? einheit]) {
    final f = felder[k] ?? typZusatz[typ]![k]!, a = m.max(lo, f.min.toDouble());
    return Suchmass('$typ.$k', einheit ?? f.einheit, a, m.min(f.max.toDouble(), m.max(hi, a * 1.01)), (d) => zahl(d[typ], k), (d, v) => d[typ][k] = v);
  }

  Suchmass kammer(String k, double min) => feld(k, min, m.max(liter, min * 1.5));
  final hinten = mindestkammer(d), vorn = mindestkammer(d, hinten: false);
  // Beim eckigen Port bleibt die Breite, meist die ganze Innenbreite der Box. Gesucht wird die Hoehe
  final eckig = portEckig(b);
  List<Suchmass> ports(String kammer) => bau
      ? [eckig ? feld('ph', _schlitz, 60) : feld('d', 1, 30), feld('lp', .5, 300)]
      : [
          Suchmass('$typ.ap', 'cm²', .02 * s, 1.5 * s, (d) => portflaeche(d[typ]),
              (d, v) => eckig
                  ? d[typ]['ph'] = (v / zahl(d[typ], 'np') / zahl(d[typ], 'pb')).clamp(_schlitz, 60.0)
                  : d[typ]['d'] = (2 * m.sqrt(v / zahl(d[typ], 'np') / m.pi)).clamp(1.0, 30.0)),
          // Abstimmung: die Portlaenge folgt daraus
          Suchmass('$typ.fb', 'Hz', 12, g.bis * 1.5, (d) => m.max(12, abstimmung(d)!), (d, v) => d[typ]['lp'] = portlaenge(d, v).clamp(.5, 300.0)),
        ];
  List<Suchmass> abschnitte(String liste, double lo, double hi) => [
        for (var i = 0; i < (b[liste] as List).length; i++) ...[
          Suchmass('$typ.$liste.$i.s', 'cm²', lo, hi, (d) => zahl(d[typ][liste][i], 's'), (d, v) {
            final x = d[typ][liste][i] as Map;
            // Ein Flaechensprung zwischen zwei Abschnitten bleibt im Verhaeltnis erhalten
            final n = i + 1 < (d[typ][liste] as List).length ? d[typ][liste][i + 1] as Map : null;
            if (n?['von'] case final num von) n!['von'] = (von * v / zahl(x, 's')).clamp(1, 100000);
            x['s'] = v;
          }),
          Suchmass('$typ.$liste.$i.l', 'cm', 3, 400, (d) => zahl(d[typ][liste][i], 'l'), (d, v) => d[typ][liste][i]['l'] = v),
        ],
      ];
  if (familie[typ] case ((final v, final h), final kanaele)) {
    return [
      for (final k in kammern(typ)) kammer('v$k', k == h ? hinten : k == v ? vorn : hinten / 4),
      for (final i in kanaele.keys.toList()..sort()) ...[feld('a$i', .03 * s, 1.5 * s), feld('l$i', 1.8, 150)],
    ];
  }
  final mund = m.min(20000.0, 12 * s);
  return switch (typ) {
    'closed' => [kammer('vb', hinten)],
    'br' => [kammer('vb', hinten), ...ports('vb')],
    'bp' => [kammer('vr', hinten), kammer('vf', vorn), ...ports('vf')],
    'pm' => [
        kammer('vb', hinten),
        feld('sp', .3 * s / zahl(b, 'np', 1), m.min(1800, 3 * s / zahl(b, 'np', 1))),
        feld('mmp', .3 * zahl(d['drv'], 'mmd'), 15 * zahl(d['drv'], 'mmd')),
        feld('cmp', .2 * zahl(d['drv'], 'cms'), 5 * zahl(d['drv'], 'cms')),
      ],
    'tl' => [
        feld('a0', .3 * s, 4 * s),
        ...abschnitte('segs', .2 * s, 4 * s),
        // Daemmung macht die Linie gleichmaessiger und leiser. Ein Wert fuer die ganze Linie, ungedaemmt bleibt ungedaemmt
        if (zahl((b['segs'] as List).first, 'fr') > 0) Suchmass('tl.fr', 'Pa s/m²', 50, 15000, (d) => m.max(50, zahl((d['tl']['segs'] as List).first, 'fr')), (d, v) {
          for (final x in d['tl']['segs'] as List) x['fr'] = v;
        }),
      ],
    'pf' => [
        feld('ls', 10, 250), feld('ss', .3 * s, 3 * s), kammer('vc', hinten), feld('ll', 40, 600), //
        feld('sl', .2 * s, 3 * s), feld('sm', .5 * s, mund), feld('le', 1, 150),
      ],
    _ => [
        feld('a0', typ == 'horn' ? .25 * s : .1 * s, 3 * s),
        if (const ['horn', 'od', 'ch'].contains(typ) && zahl(b, 'vrc') > 0) kammer('vrc', hinten),
        // Ohne hintere Kammer strahlt eine Seite frei ab (Scoop). Dann steckt der Treiber in der Kammer vor dem Hals
        if (typ == 'horn' && zahl(b, 'vtc') > 0) zahl(b, 'vrc') > 0 ? feld('vtc', .1 * vorn, 3 * vorn) : kammer('vtc', hinten),
        if (zahl(b, 'pa') > 0) ...[feld('pa', .03 * s, 1.5 * s), feld('pl', 1.8, 150)],
        ...abschnitte('segs', .2 * s, mund),
        if (typ == 'ch') ...[feld('a5', .25 * s, 3 * s), ...abschnitte('segs2', .25 * s, mund)],
        if (typ == 'ph') ...[feld('s6', .1 * s, 3 * s), feld('l5', 3, 200), feld('s8', .1 * s, 3 * s), feld('l6', 3, 300), feld('s9', .1 * s, 3 * s), feld('l7', 3, 150)],
      ],
  };
}

Json _kopie(Json d) => {...d, d['type'] as String: kopie(d[d['type']])};

/// Startpunkte: der Entwurf selbst, auf Treiber und erlaubtes Volumen verkleinert, dazu Lehrbuchwerte fuer verschiedene Zielfrequenzen.
List<Json> startwerte(Json basis, Pflichtenheft g, {double? flaecheVorher}) {
  final typ = basis['type'] as String, aus = <Json>[], s = membran(basis).$2;
  void dazu(Json Function() bau) {
    try {
      var d = bau();
      final v = luftvolumen(d);
      if (g.volumen != null && v > g.volumen!) d = skaliere(d, m.pow(.97 * g.volumen! / v, 1 / 3).clamp(.1, 1).toDouble());
      aus.add(d);
    } on Fehler {
      // Passt fuer diesen Treiber nicht
    }
  }

  dazu(() => pruefe(basis));
  if (flaecheVorher != null) dazu(() => skaliere(basis, m.sqrt(s / flaecheVorher).clamp(.1, 10).toDouble()));
  if (auslegbar.containsKey(typ)) {
    for (final f in const ['horn', 'od', 'th'].contains(typ) ? [g.von * .85, g.von, g.von * 1.3] : [g.von]) dazu(() => auslegen(basis, f.clamp(10, 500).toDouble()));
  } else {
    // Ohne Lehrbuchformel: Startform so skaliert, dass sie das Volumen ausfuellt, und einmal kleiner
    for (final q in [1.0, .5]) if (g.volumen != null) dazu(() => skaliere(basis, m.pow(.97 * q * g.volumen! / luftvolumen(basis), 1 / 3).clamp(.1, 10).toDouble()));
  }
  // Eine Transmission Line mit und ohne Daemmung versuchen
  if (typ == 'tl') {
    for (final d in [...aus]) {
      final e = _kopie(d), leer = zahl((d['tl']['segs'] as List).first, 'fr') == 0;
      for (final x in e['tl']['segs'] as List) leer ? x['fr'] = 500 : (x as Map).remove('fr');
      dazu(() => pruefe(e));
    }
  }
  return aus;
}

/// Ein Suchauftrag fuer einen Prozessorkern. [versuche]: so viele Varianten ungefaehr.
typedef Suchauftrag = ({Json basis, Suchziel ziel, Pflichtenheft heft, List<Json> start, int versuche, int saat});

/// Gefundener Entwurf. [verstoss] 0: haelt alles ein. [punkte] sind nur bei gleichem Ziel und Pflichtenheft vergleichbar.
typedef Fund = ({Json entwurf, Leistung leistung, double punkte, double verstoss});

/// Besser heisst: erst alles einhalten, dann Punkte.
bool besser(Fund a, Fund? b) => b == null || (a.verstoss != b.verstoss ? a.verstoss < b.verstoss : a.punkte > b.punkte);

/// Unter so vielen Varianten gibt [rechneAuftrag] nur einen schnellen Vergleichswert zurueck, ohne Runden auf Baumasse.
const schnellsuche = 1000;

/// Varianten, mit denen die Suche auch bei vielen Massen verlaesslich wird.
int suchumfang(Json d, Pflichtenheft g) {
  final n = suchmasse(d, g).length;
  return 1500 + 700 * n + (n > 6 ? m.min(1500 * (n - 6), 5000) : 0);
}

final class _Lauf {
  final Suchauftrag a;
  final Pruefer p;
  final m.Random zufall;
  int n = 0;
  final beste = <(double, Json)>[];
  _Lauf(this.a) : p = Pruefer(a.heft, a.ziel), zufall = m.Random(a.saat);

  double wert(Json d) {
    n++;
    try {
      final w = p.pruefe(d)?.glatt;
      return w == null || !w.isFinite ? -1e9 : w;
    } on Fehler {
      return -1e9;
    }
  }

  double gauss() => m.sqrt(-2 * m.log(1 - zufall.nextDouble())) * m.cos(2 * m.pi * zufall.nextDouble());

  Json aus(Json vorlage, List<Suchmass> r, List<double> x) {
    final d = _kopie(vorlage);
    for (final (i, s) in r.indexed) s.setzeLage(d, x[i]);
    return d;
  }

  double amRand(List<double> x) {
    var o = 0.0;
    for (final v in x) {
      final t = v - v.clamp(0.0, 1.0);
      o += t * t;
    }
    return o * 200;
  }

  /// CMA-ES nach Hansen ab [x0] mit Streuung [s0], hoechstens [budget] Varianten.
  (double, List<double>) cma(Json vorlage, List<Suchmass> r, List<double> x0, double s0, int budget) {
    final N = r.length, lam = 4 + (3 * m.log(N + 1)).floor() + (N > 8 ? 4 : 0), mu = lam ~/ 2, w = [for (var i = 0; i < mu; i++) m.log(lam / 2 + .5) - m.log(i + 1)];
    final sw = w.fold(0.0, (a, x) => a + x);
    for (var i = 0; i < mu; i++) w[i] /= sw;
    final me = 1 / w.fold(0.0, (a, x) => a + x * x), cc = (4 + me / N) / (N + 4 + 2 * me / N), cs = (me + 2) / (N + me + 5), c1 = 2 / (m.pow(N + 1.3, 2) + me);
    final cm = m.min(1 - c1, 2 * (me - 2 + 1 / me) / (m.pow(N + 2, 2) + me)), ds = 1 + 2 * m.max(0, m.sqrt((me - 1) / (N + 1)) - 1) + cs, chi = m.sqrt(N) * (1 - 1 / (4 * N) + 1 / (21 * N * N));
    final x = [...x0], C = [for (var i = 0; i < N; i++) Float64List(N)..[i] = 1], L = [for (var i = 0; i < N; i++) Float64List(N)], pc = Float64List(N), ps = Float64List(N);
    var sig = s0, still = 0, zuletzt = double.negativeInfinity, bw = wert(aus(vorlage, r, x0));
    var bx = [...x0];
    final ende = n + budget;
    for (var gen = 0; n + lam <= ende && sig > 2e-4 && still < 10 + 2 * N; gen++) {
      for (var i = 0; i < N; i++) {
        for (var j = 0; j <= i; j++) {
          var s = C[i][j];
          for (var k = 0; k < j; k++) s -= L[i][k] * L[j][k];
          L[i][j] = i == j ? m.sqrt(m.max(s, 1e-14)) : s / L[j][j];
        }
      }
      final pop = <(double, Float64List, Float64List)>[];
      for (var k = 0; k < lam; k++) {
        final e = Float64List(N), y = Float64List(N);
        for (var i = 0; i < N; i++) e[i] = gauss();
        for (var i = 0; i < N; i++) for (var j = 0; j <= i; j++) y[i] += L[i][j] * e[j];
        final u = [for (var i = 0; i < N; i++) x[i] + sig * y[i]], v = wert(aus(vorlage, r, u));
        if (v > bw) (bw, bx) = (v, [for (final q in u) q.clamp(0.0, 1.0)]);
        pop.add((v - amRand(u), y, e));
      }
      pop.sort((a, b) => b.$1.compareTo(a.$1));
      if (pop.first.$1 > zuletzt + 2e-3) {
        zuletzt = pop.first.$1;
        still = 0;
      } else {
        still++;
      }
      final yw = Float64List(N), ew = Float64List(N);
      for (var k = 0; k < mu; k++) {
        for (var i = 0; i < N; i++) {
          yw[i] += w[k] * pop[k].$2[i];
          ew[i] += w[k] * pop[k].$3[i];
        }
      }
      var nn = 0.0;
      for (var i = 0; i < N; i++) {
        x[i] += sig * yw[i];
        ps[i] = (1 - cs) * ps[i] + m.sqrt(cs * (2 - cs) * me) * ew[i];
        nn += ps[i] * ps[i];
      }
      nn = m.sqrt(nn);
      final h = nn / m.sqrt(1 - m.pow(1 - cs, 2 * (gen + 1))) < (1.4 + 2 / (N + 1)) * chi ? 1.0 : 0.0;
      for (var i = 0; i < N; i++) pc[i] = (1 - cc) * pc[i] + h * m.sqrt(cc * (2 - cc) * me) * yw[i];
      for (var i = 0; i < N; i++) {
        for (var j = 0; j <= i; j++) {
          var s = 0.0;
          for (var k = 0; k < mu; k++) s += w[k] * pop[k].$2[i] * pop[k].$2[j];
          C[i][j] = C[j][i] = (1 - c1 - cm) * C[i][j] + c1 * (pc[i] * pc[j] + (1 - h) * cc * (2 - cc) * C[i][j]) + cm * s;
        }
      }
      sig = m.min(1, sig * m.exp(cs / ds * (nn / chi - 1)));
    }
    return (bw, bx);
  }

  /// Gradient aus Differenzen mit gelernter Kruemmung (BFGS) fuer die letzten Zehntel.
  (double, List<double>) schleife(Json vorlage, List<Suchmass> r, List<double> x0, int budget) {
    final N = r.length, ende = n + budget;
    double w(List<double> x) => -wert(aus(vorlage, r, x));
    var x = [...x0], fx = w(x);
    List<double> steigung(List<double> x, double fx) => [
          for (var i = 0; i < N; i++)
            () {
              final h = x[i] > .5 ? -1e-4 : 1e-4;
              return (w([...x]..[i] += h) - fx) / h;
            }(),
        ];
    var g = steigung(x, fx);
    final H = [for (var i = 0; i < N; i++) Float64List(N)..[i] = 1];
    for (var it = 0; it < 60 && n + N < ende; it++) {
      final p = [for (var i = 0; i < N; i++) -[for (var j = 0; j < N; j++) H[i][j] * g[j]].fold(0.0, (a, b) => a + b)];
      for (var i = 0; i < N; i++) if (x[i] <= 0 && p[i] < 0 || x[i] >= 1 && p[i] > 0) p[i] = 0;
      final l = m.sqrt(p.fold(0.0, (a, v) => a + v * v));
      if (l < 1e-9) break;
      final q = it == 0 ? .02 / l : m.min(1.0, .2 / l);
      var t = q, ok = false, fy = 0.0;
      late List<double> y;
      for (var k = 0; k < 8; k++, t *= .35) {
        y = [for (var i = 0; i < N; i++) (x[i] + t * p[i]).clamp(0.0, 1.0)];
        fy = w(y);
        if (fy < fx - 1e-6) {
          ok = true;
          break;
        }
      }
      if (!ok || fx - fy < 2e-4) {
        if (ok) (x, fx) = (y, fy);
        break;
      }
      final g2 = steigung(y, fy), s = [for (var i = 0; i < N; i++) y[i] - x[i]], z = [for (var i = 0; i < N; i++) g2[i] - g[i]];
      var sz = 0.0;
      for (var i = 0; i < N; i++) sz += s[i] * z[i];
      if (sz > 1e-10) {
        final hz = [for (var i = 0; i < N; i++) [for (var j = 0; j < N; j++) H[i][j] * z[j]].fold(0.0, (a, b) => a + b)];
        var zhz = 0.0;
        for (var i = 0; i < N; i++) zhz += z[i] * hz[i];
        for (var i = 0; i < N; i++) for (var j = 0; j < N; j++) H[i][j] += (1 + zhz / sz) * s[i] * s[j] / sz - (hz[i] * s[j] + s[i] * hz[j]) / sz;
      }
      (x, fx, g) = (y, fy, g2);
    }
    return (-fx, x);
  }
}

/// Auf Baumasse runden und die uebrigen Masse nachziehen. Hier zaehlen nur noch die harten Grenzen, auf feinem Raster.
Fund? _baufertig(Suchauftrag a, Json d0, Pruefer fein) {
  Fund? bewerte(Json d) {
    try {
      final q = pruefe(d), b = fein.pruefe(q);
      return b == null ? null : (entwurf: q, leistung: b.leistung, punkte: b.hart, verstoss: b.verstoss);
    } on Fehler {
      return null;
    }
  }

  final d = _kopie(d0), r = suchmasse(d, a.heft, bau: true);
  for (final s in r) s.setze(d, m.max(_runde(s.einheit, s.wert(d)), bauschritt(s.einheit, s.min)));
  final erster = bewerte(d);
  if (erster == null) return null;
  var b = erster;
  // Koordinaten einzeln und je zwei zusammen verschieben, erst grob, dann um einen Schritt
  for (final k in const [6, 2, 1]) {
    for (var runde = 0; runde < 12; runde++) {
      var weiter = false;
      void versuch(List<(Suchmass, int)> zug) {
        final e = _kopie(b.entwurf);
        for (final (s, q) in zug) {
          final v = s.wert(e), w = double.parse((v + q * bauschritt(s.einheit, v)).toStringAsFixed(3));
          if (w < s.min * .999 || w > s.max * 1.001) return;
          s.setze(e, w);
        }
        final f = bewerte(e);
        if (f != null && (b.verstoss > 0 ? f.verstoss < b.verstoss - 1e-3 || f.verstoss == 0 : f.verstoss == 0 && f.punkte > b.punkte + 2e-3)) {
          b = f;
          weiter = true;
        }
      }

      for (final s in r) for (final q in [k, -k]) versuch([(s, q)]);
      if (r.length <= 5) {
        for (var i = 0; i < r.length; i++) for (var j = i + 1; j < r.length; j++) for (final (p, q) in [(k, k), (k, -k), (-k, k), (-k, -k)]) versuch([(r[i], p), (r[j], q)]);
      }
      if (!weiter) break;
    }
  }
  return b;
}

/// Rechnet einen Suchauftrag. Laeuft auch in einem eigenen Isolate. Mit 0 Versuchen wird nur [Suchauftrag.basis] bewertet, die Masse bleiben fest.
/// Der erste Startwert ist dann dieselbe Box mit ihrem bisherigen Treiber: Was schon bei ihm gegen die Bauregeln geht, zaehlt nicht. null: Der Treiber passt nicht in die Grenzen des Rechenkerns.
Fund? rechneAuftrag(Suchauftrag a) {
  if (a.start.isEmpty) return null;
  if (a.versuche == 0) {
    final p = Pruefer(a.heft, a.ziel, fein: true);
    p.nachsicht = (p.pruefe(a.start.first)?.regel ?? 0) + 1e-9;
    final e = p.pruefe(a.basis);
    if (e == null) return null;
    // Wie tief sie spielt, liegt an der Box. Ein Zehntel Hertz soll hier keinen Treiber ausschliessen, der Pegel am unteren Ende zaehlt ohnehin
    final v = e.verstoss - e.leistung.daneben(a.heft, Muss.von);
    return (entwurf: a.basis, leistung: e.leistung, punkte: e.hart, verstoss: v < 1e-9 ? 0 : v);
  }
  final L = _Lauf(a), typ = a.basis['type'] as String, mitPorts = const ['br', 'bp', 'pm'].contains(typ) && !portEckig(a.basis[typ]);
  final funde = <(double, Json, List<double>)>[]; // (Punkte, Vorlage mit Zahl der Ports, Lage)
  final proben = <(double, Json, List<double>)>[];
  final start = [for (final d in a.start) (L.wert(d), d)]..sort((x, y) => y.$1.compareTo(x.$1));
  List<Suchmass> masse(Json d) => suchmasse(d, a.heft);
  final r0 = masse(start.first.$2), N = r0.length;
  Json mitZahl(Json d, int np) => mitPorts ? (_kopie(d)..[typ]['np'] = np) : d;
  final zahlen = mitPorts ? {zahl(start.first.$2[typ], 'np').toInt(), 1, 2, 4}.toList() : [1];

  for (final (w, d) in start) proben.add((w, d, [for (final s in masse(d)) s.lage(d)]));
  final breit = (a.versuche * .15).round();
  for (var i = 0; i < breit; i++) {
    final v = mitZahl(start[i % start.length].$2, mitPorts && i.isOdd ? zahlen[i ~/ 2 % zahlen.length] : zahl(start.first.$2[typ], 'np', 1).toInt());
    // Die Haelfte frei verteilt, die andere um die Startwerte
    final m0 = masse(v), x = i % 4 < 2 ? [for (final _ in m0) L.zufall.nextDouble()] : [for (final s in m0) (s.lage(v) + .25 * L.gauss()).clamp(0.0, 1.0)];
    proben.add((L.wert(L.aus(v, m0, x)), v, x));
  }
  proben.sort((x, y) => y.$1.compareTo(x.$1));

  // Startpunkte fuer CMA-ES: die besten, die weit genug auseinander liegen
  final laeufe = (a.versuche / (350 + 130 * N)).floor().clamp(1, 6), punkte = <(double, Json, List<double>)>[];
  // Gibt es Startformen mit verschiedenen Massen, kommt jede mindestens einmal dran
  for (final k in {for (final p in proben) p.$3.length}) punkte.add(proben.firstWhere((p) => p.$3.length == k));
  for (final p in proben) {
    if (punkte.length >= laeufe) break;
    // Lehrbuchstarts lassen manche Kammer weg, dann sind es andere Masse
    if (punkte.every((q) => p.$3.length != q.$3.length || m.sqrt([for (var i = 0; i < p.$3.length; i++) m.pow(p.$3[i] - q.$3[i], 2)].fold(0.0, (a, b) => a + b)) > .12 * m.sqrt(N))) punkte.add(p);
  }
  for (final (i, (_, v, x)) in punkte.indexed) {
    final rest = a.versuche - L.n, budget = (rest * .85 / (punkte.length - i)).round();
    final (w, y) = L.cma(v, masse(v), x, i == 0 ? .15 : .2, m.max(40, budget));
    funde.add((w, v, y));
  }
  funde.sort((x, y) => y.$1.compareTo(x.$1));
  for (final (i, (w, v, x)) in funde.take(2).toList().indexed) {
    final (w2, y) = L.schleife(v, masse(v), x, m.max(6 * N, (a.versuche * .08).round()));
    if (w2 > w) funde[i] = (w2, v, y);
  }
  if (a.versuche >= schnellsuche) {
    // Zum Schluss zaehlt die wirkliche schwaechste Stelle, nicht mehr der fliessende Ersatz. Das verschiebt das Optimum noch um ein paar Zehntel dB
    L.p.schaerfe = 6;
    for (final (i, (_, v, x)) in funde.take(2).toList().indexed) {
      final (w, y) = L.cma(v, masse(v), x, .03, (a.versuche * .12).round());
      funde[i] = (w, v, y);
    }
    final kopf = funde.take(2).toList()..sort((x, y) => y.$1.compareTo(x.$1));
    funde.setAll(0, kopf);
  }
  if (a.versuche < schnellsuche) {
    final (_, v, x) = funde.first;
    Fund? b;
    for (final d in [L.aus(v, masse(v), x), start.first.$2]) {
      try {
        final q = pruefe(d), e = L.p.pruefe(q);
        final f = e == null ? null : (entwurf: q, leistung: e.leistung, punkte: e.hart, verstoss: e.verstoss);
        if (f != null && besser(f, b)) b = f;
      } on Fehler {
        // ausserhalb der Grenzen des Kerns
      }
    }
    return b;
  }
  final fein = Pruefer(a.heft, a.ziel, fein: true);
  Fund? b;
  void fertig(Json d) {
    final f = _baufertig(a, d, fein);
    if (f != null && besser(f, b)) b = f;
  }

  // Die Zahl der Ports aendert bei gleicher Gesamtflaeche nur Endkorrektur und Laenge, darum reicht der Vergleich am Ende
  for (final (_, v, x) in funde.take(3)) {
    for (final np in zahlen) {
      final d = mitZahl(v, np);
      fertig(L.aus(d, masse(d), x));
    }
  }
  fertig(start.first.$2);
  return b;
}

/// Fuehrt Auftraege aus, am besten in einem eigenen Isolate.
typedef Ausfuehrer = Future<List<Fund?>> Function(List<Suchauftrag>);
List<Fund?> rechneAuftraege(List<Suchauftrag> l) => [for (final a in l) rechneAuftrag(a)];

/// Verteilt Auftraege auf [kerne], hoechstens [je] auf einmal. null bei [abbruch]. [fertig] bekommt nach jedem Teil die Zahl der erledigten Varianten.
Future<List<Fund?>?> verteile(List<Suchauftrag> l, Ausfuehrer rechne, {int kerne = 1, int je = 1, void Function(int)? fertig, bool Function()? abbruch}) async {
  final o = List<Fund?>.filled(l.length, null);
  var i = 0;
  Future<void> arbeite() async {
    while (i < l.length && !(abbruch?.call() ?? false)) {
      final a = i, teil = l.sublist(a, i = m.min(a + je, l.length));
      o.setAll(a, await rechne(teil));
      if (!(abbruch?.call() ?? false)) fertig?.call(teil.fold(0, (n, x) => n + m.max(1, x.versuche)));
    }
  }

  await Future.wait([for (var k = 0; k < m.max(1, kerne); k++) arbeite()]);
  return abbruch?.call() ?? false ? null : o;
}
