/// Treibersuche: passt die Masse einer Bauform an jeden Treiber einzeln an und sortiert danach, wie gut er das Ziel erreicht.
///
/// Zuerst bekommen alle Treiber gleich viele Versuche, dann die besten eine volle Suche mit Baumassen. Beides macht der gemeinsame Suchkern.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'pflichtenheft.dart';
import 'suche.dart';

/// Ein Treiber mit seinem besten Entwurf.
typedef Treffer = ({int treiber, Fund fund});

const suchfinale = 48;

/// Versuche je Treiber in der ersten Runde. Hoerner mit vielen Massen brauchen mehr, sonst ist die Vorauswahl Zufall.
int suchversuche(int masse) => masse > 6 ? 900 : 600;

/// Rang in der ersten Runde. Nach so wenigen Versuchen fehlt guten Treibern oft nur ein Hauch zu den Vorgaben, das darf sie nicht hinter alle anderen werfen.
double _vorrang(Fund f) => f.punkte - 3 * f.verstoss;

/// Entwurf [basis] mit einem anderen Treiber, Zahl und Schaltung bleiben.
Json mitTreiber(Json basis, Json drv) => pruefe({...basis, 'drv': {...drv, 'n': basis['drv']['n'], 'wiring': basis['drv']['wiring']}});

/// Gleicher Treiber, gleicher Zufall, egal welche anderen Treiber dabei sind.
int _saat(Json drv) {
  var s = 3;
  for (final c in '${drv['label']}'.codeUnits) s = (s * 31 + c) & 0x3fffffff;
  return s;
}

/// Sucht in [treiber] (Treiberteile von Entwuerfen) die [anzahl] besten. [basis] kommt aus [suchbasis].
/// [fortschritt] bekommt den Anteil von 0 bis 1. Liefert null, wenn [abbruch] wahr wird.
Future<List<Treffer>?> sucheTreiber(Json basis, List<Json> treiber, Suchziel ziel, Pflichtenheft heft,
    {required Ausfuehrer rechne, int kerne = 1, int anzahl = 10, void Function(double)? fortschritt, bool Function()? abbruch}) async {
  heft.pruefe();
  final vorher = membran(basis).$2, finale = m.max(suchfinale, anzahl);
  final versuche = suchversuche(suchmasse(basis, heft).length), nummern = <int>[], auftraege = <Suchauftrag>[];
  for (final (i, drv) in treiber.indexed) {
    try {
      final b = mitTreiber(basis, drv);
      auftraege.add((basis: b, ziel: ziel, heft: heft, start: startwerte(b, heft, flaecheVorher: vorher), versuche: versuche, saat: _saat(drv)));
      nummern.add(i);
    } on Fehler {
      // Treiberwerte ausserhalb der Grenzen des Kerns
    }
  }
  if (auftraege.isEmpty) return [];
  final n2 = suchumfang(auftraege.first.basis, heft), gesamt = auftraege.length * versuche + m.min(finale, auftraege.length) * n2 * 1.5;
  var getan = 0.0;
  Future<List<(int, Fund)>?> runde(List<Suchauftrag> l, List<int> nr, int je, double gewicht, int Function(Fund, Fund) ordnung) async {
    final o = await verteile(l, rechne, kerne: kerne, je: je, abbruch: abbruch, fertig: (n) => fortschritt?.call(m.min(1, (getan += n * gewicht) / gesamt)));
    if (o == null) return null;
    final f = [for (final (i, x) in o.indexed) if (x != null) (nr[i], x)];
    return f..sort((x, y) => switch (ordnung(x.$2, y.$2)) { 0 => x.$1 - y.$1, final c => c });
  }

  final erste = await runde(auftraege, nummern, 12, 1, (x, y) => _vorrang(y).compareTo(_vorrang(x)));
  if (erste == null) return null;
  final beste = erste.take(finale).toList();
  final zweite = await runde([
    for (final (i, f) in beste)
      () {
        final a = auftraege[nummern.indexOf(i)];
        return (basis: a.basis, ziel: ziel, heft: heft, start: [f.entwurf, ...a.start], versuche: n2, saat: a.saat + 1);
      }(),
  ], [for (final (i, _) in beste) i], 1, 1.5, (x, y) => besser(x, y) ? -1 : besser(y, x) ? 1 : 0);
  return zweite == null ? null : [for (final (i, f) in zweite.take(anzahl)) (treiber: i, fund: f)];
}
