/// Viele Varianten auf allen Prozessorkernen. Jeder Kern baut, prueft und rechnet seinen Teil, das Ergebnis haengt nicht von ihrer Zahl ab.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:math' as m;
import 'dart:typed_data';

import '../entwurf.dart';
import '../kennzahlen.dart';
import '../loeser.dart';
import '../netzbau.dart';
import '../text.dart';
import 'ausgabesprache.dart';

/// Kennzahlen einer Variante, in dieser Reihenfolge. Nach den ersten [kzRegeln] laesst sich filtern und sortieren.
const kzRegeln = 10;
const kzFelder = ['f3_hz', 'f6_hz', 'f10_hz', 'reference_level_db', 'ripple_db', 'max_spl_db', 'z_min_ohm', 'fb_hz', 'air_volume_l', 'v_max_ms', 'max_spl_at_hz', 'z_min_at_hz', 'v_max_at_hz'];

/// Was zu rechnen ist: je Treiber alle Kombinationen der [achsen], oder zeilenweise die [spalten] eines Zufallsplans.
final class Auftrag {
  final Json basis;
  final List<Json> treiber;
  final Map<String, List> achsen;
  final int zufall;
  final List<double> f;
  final (double, double) bezug;
  const Auftrag(this.basis, this.treiber, this.achsen, this.zufall, this.f, this.bezug);

  int get jeTreiber => zufall > 0 ? zufall : achsen.values.fold(1, (n, w) => n * w.length);
  int get anzahl => treiber.length * jeTreiber;

  /// Werte der Variante [i], die letzte Achse laeuft am schnellsten.
  Map<String, dynamic> werte(int i) {
    var k = i % jeTreiber;
    if (zufall > 0) return {for (final e in achsen.entries) e.key: e.value[k]};
    final v = List<dynamic>.filled(achsen.length, null), a = achsen.values.toList();
    for (var j = a.length - 1; j >= 0; j--) {
      v[j] = a[j][k % a[j].length];
      k ~/= a[j].length;
    }
    return Map.fromIterables(achsen.keys, v);
  }

  Json treiberVon(int i) => treiber[i ~/ jeTreiber];
  Json bau(int i) => pruefe(setze({...basis, 'drv': treiberVon(i)}, werte(i)));
}

/// Ergebnis: [kz] je Variante [kzFelder] auf 3 Stellen (NaN = keine Zahl), [gebaut] je Variante 1 oder 0.
typedef Ergebnis = ({Float64List kz, Uint8List gebaut, int nichtBaubar, String? grund});
typedef _Teil = ({List<int> nr, Float64List kz, Uint8List gebaut, int schlecht, String? grund, bool feldFehlt});

/// Rechnet jeden [schritt]-ten Block ab Block [start].
_Teil _rechneTeil(Auftrag a, int start, int schritt, int block) {
  final nr = [for (var b = start * block; b < a.anzahl; b += schritt * block) for (var i = b; i < m.min(b + block, a.anzahl); i++) i];
  final R = Rechner(a.f), K = kzFelder.length, kz = Float64List(nr.length * K), gebaut = Uint8List(nr.length);
  var schlecht = -1;
  String? grund;
  for (final (z, i) in nr.indexed) {
    final Json d;
    try {
      d = a.bau(i);
    } on Fehler catch (e) {
      if (e.feldFehlt) return (nr: const [], kz: kz, gebaut: gebaut, schlecht: i, grund: e.text, feldFehlt: true);
      if (schlecht < 0) (schlecht, grund) = (i, e.text);
      continue;
    }
    final k = kennzahlen(d, R.rechne(netz(d), umgebung(d), wiederverwenden: true), a.bezug);
    gebaut[z] = 1;
    for (final (j, x) in [k.f3, k.f6, k.f10, k.bezug, k.welligkeit, k.maxSpl, k.zMin, k.fb, k.volumen, k.vMax, k.maxSplF, k.zMinF, k.vMaxF].indexed) kz[z * K + j] = rund(x) ?? double.nan;
  }
  return (nr: nr, kz: kz, gebaut: gebaut, schlecht: schlecht, grund: grund, feldFehlt: false);
}

Future<Ergebnis> rechneVarianten(Auftrag a, {int? kerne}) async {
  final n = a.anzahl, K = kzFelder.length, p = m.max(1, m.min(kerne ?? m.min(Platform.numberOfProcessors, 16), n ~/ 50)), block = m.max(1, m.min(64, n ~/ (p * 4)));
  final teile = p == 1 ? [_rechneTeil(a, 0, 1, block)] : await Future.wait([for (var i = 0; i < p; i++) _start(a, i, p, block)]);
  final fehlt = [for (final t in teile) if (t.feldFehlt) t]..sort((x, y) => x.schlecht - y.schlecht);
  if (fehlt.isNotEmpty) throw Fehler(fehlt.first.grund!, feldFehlt: true);
  final kz = Float64List(n * K), gebaut = Uint8List(n);
  for (final t in teile) {
    for (final (z, i) in t.nr.indexed) {
      gebaut[i] = t.gebaut[z];
      for (var j = 0; j < K; j++) kz[i * K + j] = t.kz[z * K + j];
    }
  }
  final schlecht = [for (final t in teile) if (t.schlecht >= 0) t]..sort((x, y) => x.schlecht - y.schlecht);
  return (kz: kz, gebaut: gebaut, nichtBaubar: n - gebaut.fold<int>(0, (x, y) => x + y), grund: schlecht.firstOrNull?.grund);
}

/// Ein neuer Isolate faengt ohne Uebersetzung an, die Meldungen brauchen sie.
Future<_Teil> _start(Auftrag a, int i, int p, int block) {
  final s = ausgabesprache;
  return Isolate.run(() {
    setzeAusgabesprache(s);
    return _rechneTeil(a, i, p, block);
  });
}

/// Zufallszahlen in [0, 1), auf jedem Rechner gleich (Mulberry32).
double Function() zufallszahlen(int saat) {
  var z = saat & 0xffffffff;
  int mul(int a, int b) => ((a & 0xffff) * b + ((((a >> 16) * b) & 0xffff) << 16)) & 0xffffffff;
  int naechste() {
    z = (z + 0x6d2b79f5) & 0xffffffff;
    var t = mul(z ^ (z >> 15), z | 1);
    t ^= (t + mul(t ^ (t >> 7), t | 61)) & 0xffffffff;
    return (t ^ (t >> 14)) & 0xffffffff;
  }

  return () => (naechste() * 2097152.0 + (naechste() >> 11)) / 9007199254740992.0;
}

/// Zufallsplan: Jede Groesse ist in [n] gleiche Faecher geteilt, in jedes faellt genau ein Wert (Latin Hypercube).
Map<String, List> zufallsplan(Map<String, List> achsen, int n, int saat) {
  final g = zufallszahlen(saat);
  return {
    for (final MapEntry(key: k, value: w) in achsen.entries)
      k: () {
        final lo = w.cast<num>().reduce(m.min), hi = w.cast<num>().reduce(m.max), fach = List.generate(n, (i) => i);
        for (var i = n - 1; i > 0; i--) {
          final j = (g() * (i + 1)).floor(), t = fach[i];
          fach[i] = fach[j];
          fach[j] = t;
        }
        final rund = ganz.contains(k.split('.').last);
        return [
          for (final x in fach)
            () {
              final u = lo + (hi - lo) * (x + g()) / n;
              return rund ? u.round() : double.parse(u.toStringAsPrecision(5));
            }(),
        ];
      }(),
  };
}
