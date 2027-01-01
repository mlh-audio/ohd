/// Die Regler jeder Bauform: welche Masse sich verstellen lassen und in welchen Grenzen. App und Treibersuche benutzen dieselben.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'netzbau.dart';
import 'tabellen.dart';

/// Ganze Zahlen ohne ".0" ablegen, damit gleiche Entwuerfe gleich aussehen.
num glatt(num v) => v == v.roundToDouble() && v.abs() < 1e15 ? v.round() : v;

dynamic lese(Json d, String pfad) {
  dynamic o = d;
  for (final k in pfad.split('.')) o = o is List ? o[int.parse(k)] : o[k];
  return o;
}

void setzeWert(Json d, String pfad, Object v) {
  final t = pfad.split('.'), k = t.removeLast();
  final o = t.isEmpty ? d : lese(d, t.join('.')), w = v is num ? glatt(v) : v;
  o is List ? o[int.parse(k)] = w : o[k] = w;
}

double hole(Json d, String pfad) => (lese(d, pfad) as num).toDouble();
/// [vorlage] ist der deutsche Name mit Platzhaltern fuer [werte]. Die App uebersetzt ihn.
final class Regler {
  final String vorlage, id, einheit;
  final List<Object?> werte;
  final double min, max, schritt;
  final double Function(Json) wert;
  final void Function(Json, double) setze;
  const Regler(this.vorlage, this.id, this.min, this.max, this.schritt, this.einheit, this.wert, this.setze, [this.werte = const []]);
  double raste(double v) => double.parse(((v / schritt).round() * schritt).toStringAsFixed(3));
}

Regler _p(String name, String pfad, double min, double max, double schritt, String einheit, [List<Object?> werte = const []]) =>
    Regler(name, pfad, min, max, schritt, einheit, (d) => hole(d, pfad), (d, v) => setzeWert(d, pfad, v), werte);

/// Muendung setzen: alle Abschnitte wachsen im gleichen Verhaeltnis mit.
void _setzeMund(Json x, double v) {
  final l = x['segs'] as List, a0 = (x['a0'] as num).toDouble(), e = (l.last['s'] as num).toDouble();
  for (var i = 0; i < l.length; i++) {
    final s = l[i]['s'] as num, w = i == l.length - 1 || e == a0 ? v : (a0 * m.pow(s / a0, m.log(v / a0) / m.log(e / a0))).roundToDouble();
    l[i]['s'] = glatt(w.isFinite ? w : v);
  }
}

void _setzeLaenge(Json x, double v) {
  final l = x['segs'] as List;
  double r(num y) => (y * 10).round() / 10;
  final q = v / l.fold<num>(0, (a, s) => a + (s['l'] as num));
  for (final s in l) s['l'] = glatt(r((s['l'] as num) * q));
  final rest = v - l.fold<num>(0, (a, s) => a + (s['l'] as num));
  l.last['l'] = glatt(r((l.last['l'] as num) + rest));
}

List<Regler> _horn(String t, double mn, double mx, double l0, double l1, [String mund = 'Mündung']) => [
      Regler(mund, '$t.mund', mn, mx, 50, 'cm²', (d) => ((d[t]['segs'] as List).last['s'] as num).toDouble(), (d, v) => _setzeMund(d[t], v)),
      Regler('Länge', '$t.laenge', l0, l1, 2, 'cm', (d) => (d[t]['segs'] as List).fold(0.0, (a, s) => a + (s['l'] as num)), (d, v) => _setzeLaenge(d[t], v)),
    ];

String _kammername(String t, int k) => k == familie[t]!.$1.$1 ? 'Kammer {0} (vor der Membran)' : k == familie[t]!.$1.$2 ? 'Kammer {0} (hinter der Membran)' : 'Kammer {0}';

/// Port eckig oder rund machen. Die Flaeche bleibt (auf 0,1 cm genau), also auch die Abstimmung.
void setzePortform(Json b, bool eckig) {
  double r(double v) => (v * 10).round() / 10;
  if (eckig) {
    final s = m.pi * zahl(b, 'd') * zahl(b, 'd') / 4, h = m.max(1.5, r(m.sqrt(s / 5)));
    b['ph'] = glatt(h);
    b['pb'] = glatt(r(s / h).clamp(.5, 200));
  } else {
    b['d'] = glatt(r(portD(b)).clamp(1, 80));
    b['pb'] = b['ph'] = 0;
  }
}

/// Die Regler eines Entwurfs. Ein eckiger Port hat Breite und Hoehe statt des Durchmessers.
List<Regler> reglerFuer(Json d) {
  final t = d['type'] as String, l = regler[t]!;
  if (!portEckig(d[t] as Map)) return l;
  return [
    for (final r in l)
      if (r.id == '$t.d') ...[_p('Portbreite', '$t.pb', 5, 60, .5, 'cm'), _p('Porthöhe', '$t.ph', 1.5, 20, .1, 'cm')] else r,
  ];
}

final regler = <String, List<Regler>>{
  'closed': [_p('Volumen', 'closed.vb', 10, 300, 1, 'L')],
  'br': [_p('Volumen', 'br.vb', 20, 400, 1, 'L'), _p('Port-Durchmesser', 'br.d', 5, 25, .5, 'cm'), _p('Portlänge', 'br.lp', 1, 60, .5, 'cm')],
  'bp': [_p('Kammer hinten', 'bp.vr', 10, 250, 1, 'L'), _p('Kammer vorn', 'bp.vf', 10, 250, 1, 'L'), _p('Port-Durchmesser', 'bp.d', 5, 25, .5, 'cm'), _p('Portlänge', 'bp.lp', 1, 60, .5, 'cm')],
  'tl': [_p('Fläche am Treiber', 'tl.a0', 200, 3000, 25, 'cm²'), ..._horn('tl', 150, 3000, 80, 400, 'Öffnung')],
  'horn': [..._horn('horn', 800, 8000, 80, 450), _p('Hals', 'horn.a0', 100, 1200, 10, 'cm²'), _p('Rückkammer', 'horn.vrc', 5, 250, 1, 'L')],
  'th': [..._horn('th', 800, 6000, 120, 450), _p('Anfang', 'th.a0', 100, 1500, 10, 'cm²')],
  'pm': [_p('Volumen', 'pm.vb', 10, 300, 1, 'L'), _p('Fläche Passivmembran', 'pm.sp', 50, 2000, 10, 'cm²'), _p('Masse Passivmembran', 'pm.mmp', 10, 1500, 5, 'g')],
  'od': [..._horn('od', 800, 8000, 80, 450), _p('Anfang', 'od.a0', 100, 1500, 10, 'cm²'), _p('Rückkammer', 'od.vrc', 5, 250, 1, 'L')],
  'ch': [..._horn('ch', 500, 6000, 60, 450, 'Mündung vorn'), _p('Rückkammer', 'ch.vrc', 0, 150, 1, 'L'), _p('Anfang Horn hinten', 'ch.a5', 100, 1500, 10, 'cm²')],
  'ph': [..._horn('ph', 500, 5000, 80, 450), _p('Anfang', 'ph.a0', 100, 1500, 10, 'cm²'), _p('Kammerlänge hinten', 'ph.l5', 5, 120, 1, 'cm'), _p('Weg hinten', 'ph.l6', 10, 300, 1, 'cm')],
  'pf': [_p('Kurzer Weg (Rückseite)', 'pf.ls', 20, 160, 1, 'cm'), _p('Langer Weg (Vorderseite)', 'pf.ll', 120, 400, 2, 'cm'), _p('Kammer', 'pf.vc', 5, 100, 1, 'L'), _p('Mündung', 'pf.sm', 800, 5000, 50, 'cm²')],
  for (final t in familie.keys)
    t: [
      for (final k in kammern(t)) _p(_kammername(t, k), '$t.v$k', 5, 300, 1, 'L', [k]),
      for (final i in familie[t]!.$2.keys.toList()..sort()) ...[_p('Kanal {0} Fläche', '$t.a$i', 20, 1200, 5, 'cm²', [i]), _p('Kanal {0} Länge', '$t.l$i', 1, 100, 1, 'cm', [i])],
    ],
};
