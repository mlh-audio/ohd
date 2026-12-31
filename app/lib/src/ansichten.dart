/// Diagramme: Namen, Achsen und welche Kurven aus dem Rechenkern sie zeigen.
library;

import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';

import 'modell.dart';

/// Achsenart: Pegel, Filter, Phasen, Laufzeit, ab null, mit Vorzeichen, Winkel, eigenes Bild.
enum Achse { db, filter, phase, zPhase, laufzeit, null_, plusMinus, winkel, bild }

final class Ansicht {
  final String vorlage, einheit, achsenvorlage;
  final int stellen;
  final Achse art;
  const Ansicht(this.vorlage, this.einheit, this.achsenvorlage, this.stellen, this.art);
  String get name => tr(vorlage);
  String get achse => tr(achsenvorlage);
  bool get istDb => art == Achse.db || art == Achse.filter;
}

const ansichten = <String, Ansicht>{
  'spl': Ansicht('Pegel', 'dB', 'Pegel in dB', 1, Achse.db),
  'z': Ansicht('Impedanz', 'Ω', 'Impedanz in Ω', 1, Achse.null_),
  'x': Ansicht('Auslenkung', 'mm', 'Auslenkung in mm', 2, Achse.null_),
  'max': Ansicht('Maximalpegel', 'dB', 'Maximalpegel in dB', 1, Achse.db),
  'out': Ansicht('Öffnungen einzeln', 'dB', 'Pegel in dB', 1, Achse.db),
  'ax': Ansicht('Pegel auf Achse', 'dB', 'Pegel auf Achse in dB', 1, Achse.db),
  'ph': Ansicht('Schallphase', '°', 'Phase in Grad', 0, Achse.phase),
  'gd': Ansicht('Gruppenlaufzeit', 'ms', 'Laufzeit in ms', 1, Achse.laufzeit),
  'eta': Ansicht('Wirkungsgrad', '%', 'Wirkungsgrad in %', 1, Achse.null_),
  'imp': Ansicht('Impuls und Sprung', '%', 'Antwort in % vom Höchstwert', 0, Achse.bild),
  'hall': Ansicht('Nachschwingen', 'dB', 'Zeit in ms', 0, Achse.bild),
  'bw': Ansicht('Abstrahlwinkel', '°', 'Winkel bis −6 dB in Grad', 0, Achse.winkel),
  'di': Ansicht('Bündelungsmaß', 'dB', 'Bündelungsmaß in dB', 1, Achse.null_),
  'pol': Ansicht('Abstrahlkarte', 'dB', 'Winkel in Grad', 0, Achse.bild),
  'zp': Ansicht('Impedanzphase', '°', 'Phase in Grad', 0, Achse.zPhase),
  'pel': Ansicht('Leistungsaufnahme', 'W', 'Leistung in W', 2, Achse.null_),
  'i': Ansicht('Strom', 'A', 'Strom in A', 2, Achse.null_),
  'filt': Ansicht('Filterkurve', 'dB', 'Spannung an der Box in dB', 1, Achse.filter),
  'v': Ansicht('Luftgeschwindigkeit', 'm/s', 'Luft in m/s', 1, Achse.null_),
  'vm': Ansicht('Membrangeschwindigkeit', 'm/s', 'Membran in m/s', 3, Achse.null_),
  'druck': Ansicht('Druck an der Membran', 'Pa', 'Druck in Pa', 1, Achse.null_),
  'zak': Ansicht('Akustische Impedanz', '', 'Impedanz, bezogen auf ρc/S', 2, Achse.plusMinus),
  'k2': Ansicht('Klirr der Luft (k2)', '%', 'Klirr k2 in %', 2, Achse.null_),
  'komp': Ansicht('Leistungskompression', 'dB', 'Verlust in dB', 1, Achse.null_),
};

const ansichtGruppen = <(String, List<String>)>[
  ('Schall', ['out', 'ax', 'ph', 'gd', 'eta']),
  ('Zeit', ['imp', 'hall']),
  ('Abstrahlung, Richtwert', ['bw', 'di', 'pol']),
  ('Elektrisch', ['zp', 'pel', 'i', 'filt']),
  ('Luft und Membran', ['v', 'vm', 'druck', 'zak']),
  ('Bei vollem Pegel', ['k2', 'komp']),
];
const hauptansichten = ['spl', 'z', 'x', 'max'], bilder = {'imp', 'hall', 'pol'}, mehrlinig = {'out', 'zak', 'druck'}, glaettbar = {'spl', 'max', 'out', 'ax'};
const bereiche = [(20.0, 200.0), (20.0, 500.0), (20.0, 1000.0), (10.0, 2000.0), (20.0, 20000.0)];
String bereichText(int i, [String zwischen = '–']) => '${fmt(bereiche[i].$1, 0)}$zwischen${fmt(bereiche[i].$2, 0)} Hz';

typedef Punkte = ({List<double> x, List<double> y});
Punkte punkte(List<double> x, List<double> y) => (x: x, y: y);

/// Zwischenspeicher fuer alle Rechnungen. Schluessel: Entwurf und Bereich.
final class Rechenspeicher {
  final _alt = <String, Object?>{};
  T _merk<T>(String k, T Function() f) {
    if (_alt.containsKey(k)) {
      final v = _alt.remove(k); // zuletzt benutzt nach hinten
      _alt[k] = v;
      return v as T;
    }
    while (_alt.length > 160) _alt.remove(_alt.keys.first);
    final v = f();
    _alt[k] = v;
    return v;
  }

  void leere() => _alt.clear();
  Json entwurf(Json d) => _merk('r${rechenschluessel(d)}', () => rein(d));
  Ergebnis kennzahlen(Json d) => _merk('k${rechenschluessel(d)}', () => kennwerte(entwurf(d)));
  Kurven kurven(Json d, (double, double) r) => _merk('f$r${rechenschluessel(d)}', () => feineKurven(entwurf(d), logRaster(r.$1, r.$2, (125 * m.log(r.$2 / r.$1) / m.ln2).round()), alles: true));
  ({List<double> t, List<double> impuls, List<double> sprung}) impuls(Json d) => _merk('i${rechenschluessel(d)}', () => impulsantwort(entwurf(d)));
  ({List<double> f, List<double> t, double bisMs, List<List<double>> db}) nachhall(Json d, (double, double) r) => _merk('n$r${rechenschluessel(d)}', () => nachschwingen(entwurf(d), r.$1, r.$2));

  /// Farbkarte des Nachschwingens als Pegel (dB) bei Frequenz und Zeit (ms, ab -20).
  double Function(double, double) nachhallWert(Json d, (double, double) r) {
    final q = nachhall(d, r), z = _zwischen(q.db);
    return (f, t) => z(m.log(f / r.$1) / m.log(r.$2 / r.$1), (t - q.t.first) / (q.t.last - q.t.first));
  }

  /// Farbkarte der Abstrahlung als Pegel (dB, ab -30) bei Frequenz und Winkel (Grad).
  double Function(double, double) richtWert(Json d, (double, double) r) => _merk('w$r${rechenschluessel(d)}', () {
        final x = entwurf(d), z = _zwischen([for (final f in logRaster(r.$1, r.$2, 160)) [for (var w = 0; w <= 90; w += 2) m.max(-30.0, richtwirkung(x, f, w.toDouble()))]]);
        return (f, w) => z(m.log(f / r.$1) / m.log(r.$2 / r.$1), w.abs() / 90);
      });

  /// Zwischenwerte in einem gleichmaessigen Gitter, u und v von 0 bis 1.
  static double Function(double, double) _zwischen(List<List<double>> g) {
    final n = g.length - 1, k = g[0].length - 1;
    return (u, v) {
      final a = (u * n).clamp(0, n - 1e-6), b = (v * k).clamp(0, k - 1e-6), i = a.floor(), j = b.floor(), p = a - i, q = b - j;
      return (g[i][j] * (1 - q) + g[i][j + 1] * q) * (1 - p) + (g[i + 1][j] * (1 - q) + g[i + 1][j + 1] * q) * p;
    };
  }

  /// Linien einer Ansicht mit Namen. Leer, wenn es die Ansicht fuer diese Bauform nicht gibt.
  List<(String, Punkte)> linien(Json d, (double, double) r, String v) {
    if (v == 'komp') {
      return _merk('c$r${rechenschluessel(d)}', () {
        final f = logRaster(r.$1, r.$2, 200);
        return [('', punkte(f, kompression(entwurf(d), f)))];
      });
    }
    final k = kurven(d, r), q = k.mehr!, x = entwurf(d);
    List<(String, Punkte)> eine(List<double>? y) => [if (y != null) ('', punkte(k.f, y))];
    return switch (v) {
      'out' => [for (final (i, n) in q.namen.indexed) (kernwort(n), punkte(k.f, q.pegel[i]))],
      'zak' => [(tr('Realteil'), punkte(k.f, q.halsR)), (tr('Imaginärteil'), punkte(k.f, q.halsX))],
      'druck' => [(tr('Vorderseite'), punkte(k.f, q.druckVorn)), if (q.druckHinten.any((x) => x != 0)) (tr('Rückseite'), punkte(k.f, q.druckHinten))],
      'z' => eine(k.z), 'x' => eine(k.hub), 'max' => eine(k.splMax), 'ax' => eine(q.achse), 'ph' => eine(k.phase), 'gd' => eine(k.gd), 'eta' => eine(q.wirkungsgrad),
      'zp' => eine(k.zPhase), 'pel' => eine(q.leistung), 'i' => eine(q.strom), 'v' => eine(k.v), 'vm' => eine(q.schnelle),
      'filt' => eine([for (final u in q.spannung) 20 * m.log(u / zahl(x['env'], 'u')) / m.ln10]),
      'k2' => eine(klirrLuft(x, k)), 'bw' => eine(oeffnungswinkel(x, k.f)), 'di' => eine(buendelung(x, k.f)),
      _ => eine(k.spl),
    };
  }
}
