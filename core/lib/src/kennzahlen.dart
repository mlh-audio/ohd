/// Kennzahlen und Hinweise zu gerechneten Kurven.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'entwurf.dart';
import 'loeser.dart';
import 'netzbau.dart';
import 'tabellen.dart';
import 'text.dart';

/// Band (Hz), dessen Mittel der Bezugspegel fuer f3, f6, f10 ist.
const standardBezug = (60.0, 150.0);

final class Kennzahlen {
  final double? f3, f6, f10, fb;
  final double bezug, welligkeit, maxSpl, maxSplF, zMin, zMinF, volumen, vMax, vMaxF;
  const Kennzahlen({this.f3, this.f6, this.f10, this.fb, required this.bezug, required this.welligkeit, required this.maxSpl, required this.maxSplF, required this.zMin,
      required this.zMinF, required this.volumen, required this.vMax, required this.vMaxF});
  Map<String, double?> toJson() => {
        'f3_hz': f3, 'f6_hz': f6, 'f10_hz': f10, 'reference_level_db': bezug, 'ripple_db': welligkeit, 'max_spl_db': maxSpl, 'max_spl_at_hz': maxSplF, //
        'z_min_ohm': zMin, 'z_min_at_hz': zMinF, 'fb_hz': fb, 'air_volume_l': volumen, 'v_max_ms': vMax, 'v_max_at_hz': vMaxF,
      };
}

double? _ecke(Float64List f, Float64List spl, double grenze, double start) {
  var i = 0;
  while (i < f.length && !(f[i] >= start && spl[i] >= grenze)) i++;
  if (i == f.length) return null;
  for (; i > 0; i--) {
    if (spl[i - 1] < grenze) return f[i - 1] * m.pow(f[i] / f[i - 1], (grenze - spl[i - 1]) / (spl[i] - spl[i - 1]));
  }
  return null;
}

/// Kennzahlen im Band [bezug].
Kennzahlen kennzahlen(Json d, Kurven k, [(double, double) bezug = standardBezug]) {
  final f = k.f, spl = k.spl;
  final (lo, hi) = bezug;
  var n = 0, s = 0.0, a = double.infinity, b = double.negativeInfinity;
  for (var i = 0; i < f.length; i++) {
    if (f[i] < lo || f[i] > hi) continue;
    n++;
    s += spl[i];
    if (spl[i] < a) a = spl[i];
    if (spl[i] > b) b = spl[i];
  }
  if (n < 3) throw Fehler(meldung('Das Bezugsband liegt nicht im berechneten Bereich'));
  final ref = s / n, start = lo * 4 / 3, f3 = _ecke(f, spl, ref - 3, start);
  var zi = -1, mi = -1, vi = -1;
  final vab = f3 ?? lo / 2;
  for (var i = 0; i < f.length; i++) {
    if (f[i] >= 20 && (zi < 0 || k.z[i] < k.z[zi])) zi = i;
    if (f[i] >= lo * .75 && f[i] <= hi * .8 && (mi < 0 || k.splMax[i] < k.splMax[mi])) mi = i;
    if (f[i] >= vab && f[i] <= hi * .8 && (vi < 0 || k.v[i] > k.v[vi])) vi = i;
  }
  if (mi < 0) throw Fehler(meldung('Das Bezugsband liegt nicht im berechneten Bereich'));
  if (zi < 0) for (var i = zi = 0; i < f.length; i++) if (k.z[i] < k.z[zi]) zi = i;
  if (vi < 0) vi = 0;
  return Kennzahlen(f3: f3, f6: _ecke(f, spl, ref - 6, start), f10: _ecke(f, spl, ref - 10, start), fb: abstimmung(d), bezug: ref, welligkeit: b - a, maxSpl: k.splMax[mi], maxSplF: f[mi],
      zMin: k.z[zi], zMinF: f[zi], volumen: luftvolumen(d), vMax: k.v[vi], vMaxF: f[vi]);
}

List<String> hinweise(Json d, Kurven k, Kennzahlen z) {
  final h = <String>[], typ = d['type'] as String, b = d[typ] as Map, f = k.f;
  String n0(double x) => x.toStringAsFixed(0);
  for (final (li, i, cm) in zuKurzeTraktrix(d)) {
    h.add(meldung('{0}: Die Traktrix ist zu kurz. Zwischen diesen Flächen braucht sie mindestens {1} cm. Gerechnet wird eine gestauchte Form.', ['$typ.$li.${i - 1}', n0(cm)]));
  }
  if (z.zMin < 3) h.add(meldung('Impedanz fällt auf {0} Ohm bei {1} Hz. Prüfen, ob die Endstufe das aushält.', [z.zMin.toStringAsFixed(1), n0(z.zMinF)]));
  var i = 0;
  while (i < f.length && f[i] < (z.f3 ?? 40)) i++;
  if (i < f.length && k.grenze[i] == 0) h.add(meldung('Der Hub begrenzt schon bei {0} Hz: dort höchstens {1} V. Ein Hochpass knapp darunter hilft.', [n0(f[i]), n0(k.uMax[i])]));
  if ((typ == 'br' || typ == 'bp' || familie.containsKey(typ)) && z.vMax > 17) {
    h.add(meldung('Luft im Port wird bei vollem Pegel {0} m/s schnell ({1} Hz). Ab etwa 17 m/s hörbar, größerer Port hilft.', [n0(z.vMax), n0(z.vMaxF)]));
  }
  if (portEckig(b)) {
    final lang = m.max(zahl(b, 'pb'), zahl(b, 'ph')), kurz = m.min(zahl(b, 'pb'), zahl(b, 'ph'));
    h.add(meldung('Der eckige Port ist wie ein runder mit gleicher Fläche gerechnet. Liegt er an einer Boxenwand, stimmt er etwas tiefer ab. Länge nach einer Messung anpassen.'));
    if (kurz < 2 || lang / kurz > 10) h.add(meldung('Der Port ist sehr flach. Die Reibung an den Wänden ist nicht mitgerechnet, in echt arbeitet er schwächer.'));
  }
  if (z.f3 == null) h.add(meldung('Keine untere Grenze (-3 dB) im berechneten Bereich gefunden.'));
  if (zahl(b, 'fill') > 0) h.add(meldung('Die Wirkung der Dämmung ist nur geschätzt.'));
  if (zahl(b, 'fr') > 0) {
    h.add(zahl(b, 'tal') > 0
        ? meldung('Dämmstoff als Schicht an der Rückwand: Stoffmodell nach Wilson. Hornresp rechnet das gröber, die Kurven weichen dort ab.')
        : zahl(b, 'lrc') > 0
        ? meldung('Kammer voll Dämmstoff: Stoffmodell nach Wilson im Rohr der Länge lrc.')
        : meldung('Kammer voll Dämmstoff: Stoffmodell nach Wilson, die Kammer ist als Würfel angenommen (geschätzt, nicht gegen Hornresp geprüft).'));
  }
  if (zahl(b, 'zu') > 0 && zahl(b, 'vrc') > 0 && !(zahl(b, 'pa') > 0)) {
    h.add(meldung('Die Rückkammer ist außer Betrieb: Bei geschlossener Mündung strahlt die Rückseite frei, sonst käme kein Schall heraus. Mit einem Port (pa) wird sie mitgerechnet.'));
  }
  if (typ == 'pm') {
    h.add(meldung('Die Passivmembran bewegt sich bei vollem Pegel bis {0} mm (eine Richtung). Mit dem erlaubten Hub im Datenblatt vergleichen.', [n0(k.hubPm.reduce(m.max))]));
  }
  final e = d['env'] as Map;
  if (zahl(e, 'raumf') > 0) h.add(meldung('Der Einfluss des Raums ist nur geschätzt.'));
  final q = d['drv']['quelle'];
  if (q is Map && q['hinweise'] is List) h.addAll([for (final x in q['hinweise'] as List) pyStr(x)]);
  return h;
}

/// Thiele/Small-Werte mit Luftlast auf beiden Seiten: fs (Hz), Qms, Qes, Qts, Vas (L).
({double fs, double qms, double qes, double qts, double vas}) thieleSmall(Json drv, {double c = 343, double rho = 1.205}) {
  final D = ersatztreiber(drv), s = zahl(D, 'sd') / 1e4, mm = zahl(D, 'mmd') / 1e3 + 8 / 3 * rho * m.pow(s / m.pi, 1.5), w = 1 / m.sqrt(mm * zahl(D, 'cms') / 1e3);
  final qms = w * mm / zahl(D, 'rms'), qes = w * mm * zahl(D, 're') / (zahl(D, 'bl') * zahl(D, 'bl'));
  return (fs: w / 2 / m.pi, qms: qms, qes: qes, qts: qms * qes / (qms + qes), vas: rho * c * c * s * s * zahl(D, 'cms'));
}
