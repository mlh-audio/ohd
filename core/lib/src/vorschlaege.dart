/// "Optimieren": sucht zu einem Entwurf mit festem Treiber mehrere verschiedene Vorschlaege und erklaert, was sie begrenzt.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'pflichtenheft.dart';
import 'suche.dart';
import 'tabellen.dart';
import 'text.dart';

/// Ein Vorschlag. [arten]: worin er unter allen Vorschlaegen der beste ist, z. B. der lauteste und zugleich der tiefste.
typedef Vorschlag = ({List<Suchziel> arten, Json entwurf, Leistung leistung});

/// Was eine lockerere Vorgabe bringt: [muss] auf [wert] aendern gibt [gewinn] dB mehr Pegel.
typedef Hebel = ({Muss muss, double wert, double gewinn});

/// Ein Weg aus einer unloesbaren Aufgabe: nur das in [lockern] auf den genannten Wert setzen, dann geht [entwurf].
/// Meist ist das eine Vorgabe. Reicht keine allein, kommt der Pegel dazu.
typedef Ausweg = ({List<(Muss, double)> lockern, Json entwurf, Leistung leistung});

final class Suchergebnis {
  /// Leer, wenn das Pflichtenheft nicht zu erfuellen ist.
  final List<Vorschlag> vorschlaege;
  final List<Hebel> hebel;
  final List<Ausweg> auswege;

  /// Was am naechsten herankam, wenn nichts passt.
  final Fund? naechster;
  const Suchergebnis({this.vorschlaege = const [], this.hebel = const [], this.auswege = const [], this.naechster});
}

double _auf(double v, double q) => double.parse(((v / q - 1e-6).ceil() * q).toStringAsFixed(3));
double _ab(double v, double q) => double.parse(((v / q + 1e-6).floor() * q).toStringAsFixed(3));

/// Grenzwert so gerundet, dass der gefundene Entwurf ihn sicher einhaelt.
double gerundeteGrenze(Muss x, double v) => switch (x) {
      Muss.volumen => _auf(v, v < 20 ? .1 : 1),
      Muss.pegel || Muss.impedanz => _ab(v, .1),
      Muss.von || Muss.welligkeit || Muss.luft => _auf(v, .1),
    };

/// Sind zwei Vorschlaege praktisch derselbe?
bool _fastGleich(Leistung a, Leistung b) =>
    (a.volumen / b.volumen - 1).abs() < .05 && (a.pegel - b.pegel).abs() < .5 && (a.von / b.von - 1).abs() < .03 && (a.welligkeit - b.welligkeit).abs() < .5;

/// Sucht Vorschlaege zu [entwurf] (Bauform, Treiber und Endstufe bleiben). [gruendlich] 1 ist normal, groesser sucht laenger.
/// Liefert null, wenn [abbruch] wahr wird.
Future<Suchergebnis?> optimiere(Json entwurf, Pflichtenheft g,
    {required Ausfuehrer rechne, int kerne = 1, double gruendlich = 1, int saat = 1, void Function(double)? fortschritt, bool Function()? abbruch}) async {
  g.pruefe();
  final basis = suchbasis(entwurf), n = (suchumfang(basis, g) * gruendlich).round();
  // Geschlossene Boxen haben ein Mass, da reicht ein Anlauf
  final inseln = basis['type'] == 'closed' ? 1 : 4;
  var getan = 0.0, gesamt = 1.0;
  Suchauftrag auftrag(Suchziel z, Pflichtenheft h, int nr, [List<Fund> von = const []]) {
    final start = [for (final f in von) f.entwurf];
    return (basis: basis, ziel: z, heft: h, start: [...start, ...startwerte(basis, h)], versuche: n, saat: saat * 1000 + z.index * 50 + nr);
  }

  Future<List<Fund?>?> runde(List<Suchauftrag> l, double bis) async {
    final von = getan, alle = l.fold(0, (a, x) => a + x.versuche);
    var fertig = 0;
    final o = await verteile(l, rechne, kerne: kerne, abbruch: abbruch, fertig: (k) {
      fertig += k;
      fortschritt?.call((von + (bis - von) * fertig / alle) / gesamt);
    });
    getan = bis;
    return o;
  }

  Fund? bester(Iterable<Fund?> l) {
    Fund? b;
    for (final f in l) if (f != null && besser(f, b)) b = f;
    return b;
  }

  final erste = await runde([for (var i = 0; i < inseln; i++) auftrag(Suchziel.laut, g, i)], .25);
  if (erste == null) return null;
  final laut = bester(erste);
  if (laut == null) throw Fehler(meldung('Diese Bauform laesst sich mit dem Treiber nicht rechnen'));

  if (laut.verstoss > 0) {
    final auf = <(Muss, Pflichtenheft, Suchauftrag)>[];
    for (final x in Muss.values) {
      if (g[x] == null) continue;
      if (x == Muss.von) {
        for (var q = 1.06; g.von * q * 1.3 < g.bis && q < 3; q *= q < 1.3 ? 1.06 : 1.15) {
          final h = g.mit(x, _auf(g.von * q, .5));
          auf.add((x, h, auftrag(Suchziel.laut, h, 20 + auf.length, [laut])));
        }
      } else {
        final z = switch (x) {
          Muss.volumen => Suchziel.klein,
          Muss.pegel => Suchziel.laut,
          Muss.welligkeit => Suchziel.glatt,
          Muss.luft => Suchziel.luft,
          _ => Suchziel.impedanz,
        };
        for (var i = 0; i < m.min(3, inseln); i++) auf.add((x, g.mit(x, null), auftrag(z, g.mit(x, null), i, [laut])));
      }
    }
    final o = await runde([for (final a in auf) a.$3], g.pegel == null ? 1 : .6);
    if (o == null) return null;
    final wege = <Ausweg>[];
    for (final x in Muss.values) {
      final l = [for (final (i, a) in auf.indexed) if (a.$1 == x && o[i] != null && o[i]!.verstoss == 0) (a.$2, o[i]!)];
      if (l.isEmpty) continue;
      // Der Einsatzbereich wurde in Stufen geprueft, die erste erfuellbare zaehlt
      final f = x == Muss.von ? l.first.$2 : bester([for (final e in l) e.$2])!;
      wege.add((lockern: [(x, x == Muss.von ? l.first.$1.von : gerundeteGrenze(x, f.leistung[x]))], entwurf: f.entwurf, leistung: f.leistung));
    }
    if (wege.isEmpty && g.pegel != null) {
      // Zu viel auf einmal verlangt: mehr Volumen oder ein spaeterer Anfang, und dann so laut, wie es geht
      final h0 = g.mit(Muss.pegel, null), stufen = <(Muss, double, Suchauftrag)>[
        if (g.volumen != null) for (final q in const [1.25, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.5, 8.0]) (Muss.volumen, q * g.volumen!, auftrag(Suchziel.laut, h0.mit(Muss.volumen, q * g.volumen!), 30, [laut])),
        for (var q = 1.1; g.von * q * 1.3 < g.bis && q < 4; q *= 1.1) (Muss.von, _auf(g.von * q, .5), auftrag(Suchziel.laut, h0.mit(Muss.von, _auf(g.von * q, .5)), 40, [laut])),
      ];
      final o = await runde([for (final s in stufen) s.$3], 1);
      if (o == null) return null;
      for (final x in const [Muss.volumen, Muss.von]) {
        for (final (i, s) in stufen.indexed) {
          final f = o[i];
          if (s.$1 != x || f == null || f.verstoss > 0) continue;
          wege.add((lockern: [(x, s.$2), (Muss.pegel, gerundeteGrenze(Muss.pegel, f.leistung.pegel))], entwurf: f.entwurf, leistung: f.leistung));
          break;
        }
      }
    }
    fortschritt?.call(1);
    return Suchergebnis(auswege: wege, naechster: laut);
  }

  // Die anderen Ziele duerfen etwas Pegel kosten, aber nicht beliebig viel. Ein geforderter Pegel gilt genau so, wie er dasteht.
  Pflichtenheft ab(double x) => g.mit(Muss.pegel, g.pegel ?? _ab(laut.leistung.pegel - x, .1));
  final ziele = <(Suchziel, Pflichtenheft)>[(Suchziel.laut, g), (Suchziel.ausgewogen, ab(6)), (Suchziel.tief, ab(6)), (Suchziel.glatt, ab(3)), (Suchziel.klein, ab(3))];
  final l = [for (final (z, h) in ziele.skip(1)) for (var i = 0; i < m.min(3, inseln); i++) auftrag(z, h, i, [laut])];
  // Zugleich: was bringt es, eine Vorgabe zu lockern, die gerade bremst?
  final L = laut.leistung, locker = <(Muss, double)>[
    if (g.volumen != null && L.volumen > .9 * g.volumen!) (Muss.volumen, _auf(g.volumen! * 1.5, g.volumen! < 20 ? .5 : 5)),
    if (g.bis > g.von * 1.5) (Muss.von, _auf(g.von * 1.1, 1)),
    if (g.welligkeit != null && L.welligkeit > g.welligkeit! - .5) (Muss.welligkeit, g.welligkeit! + 2),
    if (g.luft != null && L.luft > .9 * g.luft!) (Muss.luft, g.luft! + 5),
    if (g.impedanz != null && L.impedanz < 1.05 * g.impedanz!) (Muss.impedanz, _ab(g.impedanz! * .8, .1)),
  ];
  for (final (x, w) in locker) for (var i = 0; i < m.min(2, inseln); i++) l.add(auftrag(Suchziel.laut, g.mit(x, w), 10 + i, [laut]));
  final o = await runde(l, .99);
  if (o == null) return null;

  // Jeder Fund tritt bei jedem Ziel an. Manchmal stolpert die Suche nach einem Ziel ueber das bessere Ergebnis fuer ein anderes.
  final alle = [for (final f in [...erste, ...o]) ?f], sieger = <(Suchziel, Fund)>[];
  for (final (z, h) in ziele) {
    final p = Pruefer(h, z, fein: true);
    Fund? b;
    for (final f in alle) {
      final e = p.pruefe(f.entwurf);
      if (e == null) continue;
      final k = (entwurf: f.entwurf, leistung: e.leistung, punkte: e.hart, verstoss: e.verstoss);
      if (besser(k, b)) b = k;
    }
    if (b != null && b.verstoss == 0) sieger.add((z, b));
  }
  final v = <Vorschlag>[];
  for (final (z, f) in sieger) {
    final da = v.indexWhere((x) => _fastGleich(x.leistung, f.leistung));
    da < 0 ? v.add((arten: [z], entwurf: f.entwurf, leistung: f.leistung)) : v[da].arten.add(z);
  }
  final bestPegel = sieger.first.$2.leistung.pegel, hebel = <Hebel>[];
  var i = l.length - locker.length * m.min(2, inseln).toInt();
  for (final (x, w) in locker) {
    final f = bester([for (var k = 0; k < (inseln > 1 ? 2 : 1); k++) o[i++]]);
    // Unter 0,2 dB ist es Streuung der Suche, kein Rat
    if (f != null && f.verstoss == 0 && f.leistung.pegel > bestPegel + .2) hebel.add((muss: x, wert: w, gewinn: f.leistung.pegel - bestPegel));
  }
  hebel.sort((a, b) => b.gewinn.compareTo(a.gewinn));
  fortschritt?.call(1);
  return Suchergebnis(vorschlaege: v, hebel: hebel);
}

/// Umgebungswerte, die aus einem Entwurf in die Suche uebergehen. Filter, Weiche und Raum gehoeren zum alten Treiber oder Aufbau.
const _umgebung = ['ang', 'u', 'rg', 'umax', 'c', 'rho', 'pamp', 'iamp', 'wirk', 'boxen'];

/// Ausgangspunkt der Suche aus einem Entwurf: Bauform, Masse, Zahl der Treiber und Umgebung, ohne Filter.
Json suchbasis(Json d) => pruefe({
      'name': d['name'], 'type': d['type'], d['type'] as String: d[d['type']], //
      'drv': {for (final k in [...drvFelder.keys, ...drvZusatz.keys, 'wiring', 'label']) if (d['drv'][k] != null) k: d['drv'][k]},
      'env': {for (final k in _umgebung) if (d['env'][k] != null) k: d['env'][k]},
    });
