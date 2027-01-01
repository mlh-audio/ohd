/// Treibersuche: passt die Masse einer Bauform an jeden Treiber einzeln an und sortiert danach, wie gut er das Ziel erreicht.
///
/// Zuerst bekommen alle Treiber gleich viele Versuche, dann die besten noch einmal deutlich mehr auf feinerem Raster.
/// Gerechnet wird in Teilen, die der Aufrufer auf Prozessorkerne verteilt. Das Ergebnis haengt nicht von ihrer Zahl ab.
library;

import 'dart:math' as m;

import 'auslegung.dart';
import 'auswertung.dart';
import 'entwurf.dart';
import 'kennzahlen.dart';
import 'loeser.dart';
import 'netzbau.dart';
import 'regler.dart';
import 'tabellen.dart';

enum Suchziel { tief, laut, glatt }

/// Was die Box koennen muss, null = egal.
final class Vorgaben {
  /// Luftvolumen hoechstens (L), untere Grenze f3 hoechstens (Hz), Maximalpegel von 45 bis 120 Hz mindestens (dB), Impedanz mindestens (Ohm).
  final double? volumen, f3, pegel, impedanz;
  const Vorgaben({this.volumen, this.f3, this.pegel, this.impedanz});

  /// 0 = alles eingehalten, sonst wie weit daneben.
  double daneben(Kennzahlen z) {
    double zuViel(double? x, double? grenze) => grenze == null ? 0 : x == null ? 5 : m.max(0.0, x / grenze - 1);
    final v = zuViel(z.volumen, volumen) + zuViel(z.f3, f3) + (pegel == null ? 0 : m.max(0.0, pegel! - z.maxSpl) / 6) + (impedanz == null ? 0 : m.max(0.0, impedanz! / z.zMin - 1));
    return z.f3 == null ? v + 5 : v < 1e-4 ? 0 : v;
  }
}

/// Ein Treiber mit seinen besten Massen. [punkte]: mehr ist besser, nur innerhalb einer Suche vergleichbar.
typedef Treffer = ({int treiber, Json block, Kennzahlen z, double punkte, bool passt});

/// Arbeit fuer einen Prozessorkern. [stand]: Treffer der ersten Runde, auf denen die zweite aufbaut.
typedef Suchteil = ({Json basis, Suchziel ziel, Vorgaben vorgaben, List<(int, Json)> treiber, Map<int, Json> stand, int versuche, bool fein});

const suchversuche = 600, suchversucheFein = 6000, suchfinale = 48;
final _grob = logRaster(16, 300, 80), _fein = logRaster(15, 400, 170);

/// Umgebungswerte, die aus einem Entwurf in die Suche uebergehen. Filter, Weiche und Raum gehoeren zum alten Treiber oder Aufbau.
const _umgebung = ['ang', 'u', 'rg', 'umax', 'c', 'rho', 'pamp', 'iamp', 'wirk', 'boxen'];

/// Ausgangspunkt der Suche aus einem Entwurf: Bauform, Masse, Zahl der Treiber und Umgebung, ohne Filter.
Json suchbasis(Json d) => pruefe({
      'name': d['name'], 'type': d['type'], d['type'] as String: d[d['type']], //
      'drv': {for (final k in [...drvFelder.keys, 'wiring', 'label']) if (d['drv'][k] != null) k: d['drv'][k]},
      'env': {for (final k in _umgebung) if (d['env'][k] != null) k: d['env'][k]},
    });

/// Der fertige Entwurf zu einem Treffer, [drv] ist der Treiber aus der Liste.
Json trefferEntwurf(Json basis, Json drv, Json block) => pruefe({...basis, 'drv': {...drv, 'n': basis['drv']['n'], 'wiring': basis['drv']['wiring']}, basis['type'] as String: block});

/// Hoechste Luftgeschwindigkeit, ab der ein Port Punkte kostet (m/s, bei vollem Pegel).
const _portGrenze = 20;
double _portstrafe(double x) => .2 * x + .02 * x * x;

/// Hoechster Pegel ueber dem Bezugspegel zwischen f3 und 150 Hz (dB). Die Welligkeit sieht nur ab 60 Hz hin, ein droehnender Buckel darunter faellt erst hier auf.
double _buckel(Kurven k, Kennzahlen z) {
  var o = double.negativeInfinity;
  for (var i = 0; i < k.f.length && k.f[i] <= 150; i++) if (k.f[i] >= (z.f3 ?? 0) && k.spl[i] > o) o = k.spl[i];
  return o - z.bezug;
}

double _punkte(Suchziel ziel, Vorgaben g, String typ, Kennzahlen z, double buckel) {
  final daneben = g.daneben(z);
  if (daneben > 0) return -1e6 * (1 + daneben);
  final port = typ == 'br' || typ == 'bp' || familie.containsKey(typ) ? _portstrafe(m.max(0.0, z.vMax - _portGrenze)) : 0.0;
  return switch (ziel) {
    // Unter 20 Hz bringt mehr Tiefgang nichts mehr, dann zaehlt der Pegel
    Suchziel.tief => -m.max(20.0, z.f3!) + .02 * z.maxSpl - 2 * (m.max(0.0, z.welligkeit - 4) + m.max(0.0, buckel - 3)) - port,
    Suchziel.laut => z.maxSpl - .3 * m.max(0.0, z.welligkeit - 6) - m.max(0.0, buckel - 4) - port,
    Suchziel.glatt => -z.welligkeit - m.max(0.0, buckel - 1.5) - .02 * z.f3! - port,
  };
}

/// Grenzen eines Reglers fuer diesen Treiber. Die Regler sind fuer 12 bis 18 Zoll gemacht, kleinere Treiber brauchen kleinere Masse.
(double, double) _grenzen(Regler s, double flaeche, double? volumen) {
  final k = (flaeche / 530).clamp(.02, 1.0);
  return switch (s.einheit) {
    'L' => (s.min * k, m.max(s.min * k, m.min(s.max, volumen ?? s.max))),
    'cm²' => (s.min * k, s.max * m.min(1, 1.5 * k)),
    'g' => (s.min * k, s.max),
    _ when s.id.endsWith('.d') => (s.min * m.sqrt(k), s.max * m.min(1, 1.3 * m.sqrt(k))),
    _ => (s.min, s.max),
  };
}

/// Kleine Werte zehnmal feiner rasten, sonst springt eine 5-Liter-Box in Stufen von 20 %.
double _raste(Regler s, double v) {
  final q = v.abs() < 20 * s.schritt ? s.schritt / 10 : s.schritt;
  return double.parse(((v / q).round() * q).toStringAsFixed(3));
}

Treffer? _einTreiber(Suchteil a, int nr, Json drv, Rechner R) {
  final typ = a.basis['type'] as String, r = regler[typ]!, n = zahl(a.basis['drv'], 'n'), flaeche = zahl(drv, 'sd') * n, vmax = a.vorgaben.volumen;
  final grenzen = [for (final s in r) _grenzen(s, flaeche, vmax)];
  Json? beste;
  Kennzahlen? z;
  var punkte = double.negativeInfinity;
  void versuch(Json Function() bau) {
    try {
      final d = bau(), q = R.rechne(netz(d), umgebung(d), wiederverwenden: true), k = kennzahlen(d, q);
      if (!k.bezug.isFinite || !k.zMin.isFinite || !k.maxSpl.isFinite) return;
      final p = _punkte(a.ziel, a.vorgaben, typ, k, _buckel(q, k));
      if (p > punkte) (beste, z, punkte) = (d, k, p);
    } on Fehler {
      // Masse, die es nicht gibt: Versuch auslassen
    }
  }

  Json aus(Json block) => trefferEntwurf(a.basis, drv, block);
  // Zu grosse Anfaenge auf das erlaubte Volumen verkleinern
  Json passend(Json d) {
    final v = luftvolumen(d);
    return vmax == null || v <= vmax ? d : skaliere(d, m.pow(.97 * vmax / v, 1 / 3).clamp(.1, 1).toDouble());
  }

  if (a.stand[nr] case final block?) {
    versuch(() => aus(block));
  } else {
    final Json start;
    try {
      start = aus(a.basis[typ]);
    } on Fehler {
      return null; // Treiberwerte ausserhalb der Grenzen des Kerns
    }
    versuch(() => start);
    versuch(() => passend(start));
    versuch(() => passend(skaliere(start, m.sqrt(flaeche / (zahl(a.basis['drv'], 'sd') * n)).clamp(.1, 10).toDouble())));
    if (auslegbar.containsKey(typ)) for (final f in [?a.vorgaben.f3, 35.0, 60.0]) versuch(() => passend(auslegen(start, f.clamp(10, 500))));
    beste ??= start;
  }
  // Gleicher Treiber, gleicher Zufall, egal welche anderen Treiber dabei sind
  var saat = a.fein ? 7 : 3;
  for (final c in '${drv['label']}'.codeUnits) saat = (saat * 31 + c) & 0x3fffffff;
  final zufall = m.Random(saat);
  for (var i = 0; i < a.versuche; i++) {
    // Die zweite Runde faengt dreimal weit an, damit sie aus einer Sackgasse herauskommt
    final t = a.fein ? (3 * i / a.versuche) % 1 : i / a.versuche, weite = .5 * m.pow(.02, t);
    versuch(() {
      final d = kopie(beste) as Json;
      for (final (j, s) in r.indexed) {
        if (r.length > 1 && zufall.nextDouble() >= .6) continue;
        final (lo, hi) = grenzen[j];
        final alt = s.wert(d).clamp(lo, hi), u = (zufall.nextDouble() * 2 - 1) * weite;
        s.setze(d, _raste(s, (lo > 0 ? alt * m.pow(hi / lo, u) : alt + u * (hi - lo)).clamp(lo, hi).toDouble()).clamp(s.schritt / 10, double.infinity));
      }
      return pruefe(d);
    });
  }
  return z == null ? null : (treiber: nr, block: beste![typ] as Json, z: z!, punkte: punkte, passt: punkte > -1e6);
}

/// Rechnet einen Teil der Suche. Laeuft auch in einem eigenen Isolate.
List<Treffer> rechneSuchteil(Suchteil a) {
  final R = Rechner(a.fein ? _fein : _grob);
  return [for (final (nr, drv) in a.treiber) ?_einTreiber(a, nr, drv, R)];
}

/// Sucht in [treiber] (Treiberteile von Entwuerfen) die [anzahl] besten. [basis] kommt aus [suchbasis].
///
/// [rechne] fuehrt [rechneSuchteil] aus, am besten in einem eigenen Isolate, hoechstens [kerne] zugleich. [fortschritt] bekommt den Anteil von 0 bis 1.
/// Liefert null, wenn [abbruch] wahr wird.
Future<List<Treffer>?> sucheTreiber(Json basis, List<Json> treiber, Suchziel ziel, Vorgaben vorgaben,
    {required Future<List<Treffer>> Function(Suchteil) rechne, int kerne = 1, int anzahl = 10, void Function(double)? fortschritt, bool Function()? abbruch}) async {
  final finale = m.max(suchfinale, anzahl), fein = m.min(finale, treiber.length) * suchversucheFein * 2, gesamt = treiber.length * suchversuche + fein;
  var getan = 0;
  Future<List<Treffer>?> runde(List<int> nummern, Map<int, Json> stand, bool istFein) async {
    final je = istFein ? 2 : 10, versuche = istFein ? suchversucheFein : suchversuche, o = <Treffer>[];
    var i = 0;
    Future<void> arbeite() async {
      while (i < nummern.length && !(abbruch?.call() ?? false)) {
        final teil = nummern.sublist(i, m.min(i + je, nummern.length));
        i += je;
        o.addAll(await rechne((basis: basis, ziel: ziel, vorgaben: vorgaben, treiber: [for (final n in teil) (n, treiber[n])], stand: {for (final n in teil) n: ?stand[n]}, versuche: versuche, fein: istFein)));
        getan += teil.length * versuche * (istFein ? 2 : 1);
        if (!(abbruch?.call() ?? false)) fortschritt?.call(getan / gesamt);
      }
    }

    await Future.wait([for (var k = 0; k < m.max(1, kerne); k++) arbeite()]);
    if (abbruch?.call() ?? false) return null;
    return o..sort((x, y) => x.punkte == y.punkte ? x.treiber - y.treiber : y.punkte.compareTo(x.punkte));
  }

  final erste = await runde([for (var i = 0; i < treiber.length; i++) i], const {}, false);
  if (erste == null) return null;
  final beste = erste.take(finale).toList(), zweite = await runde([for (final t in beste) t.treiber], {for (final t in beste) t.treiber: t.block}, true);
  return zweite?.take(anzahl).toList();
}
