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
        'f3_hz': f3, 'f6_hz': f6, 'f10_hz': f10, 'bezugspegel_db': bezug, 'welligkeit_db': welligkeit, 'max_spl_db': maxSpl, 'max_spl_bei_hz': maxSplF, //
        'z_min_ohm': zMin, 'z_min_bei_hz': zMinF, 'fb_hz': fb, 'luftvolumen_l': volumen, 'v_max_ms': vMax, 'v_max_bei_hz': vMaxF,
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
    h.add('$typ.$li.${i - 1}: Die Traktrix ist zu kurz. Zwischen diesen Flaechen braucht sie mindestens ${n0(cm)} cm. Gerechnet wird eine gestauchte Form.');
  }
  if (z.zMin < 3) h.add('Impedanz faellt auf ${z.zMin.toStringAsFixed(1)} Ohm bei ${n0(z.zMinF)} Hz. Pruefen, ob die Endstufe das aushaelt.');
  var i = 0;
  while (i < f.length && f[i] < (z.f3 ?? 40)) i++;
  if (i < f.length && k.grenze[i] == 0) h.add('Der Hub begrenzt schon bei ${n0(f[i])} Hz: dort hoechstens ${n0(k.uMax[i])} V. Ein Hochpass knapp darunter hilft.');
  if ((typ == 'br' || typ == 'bp' || familie.containsKey(typ)) && z.vMax > 17) {
    h.add('Luft im Port wird bei vollem Pegel ${n0(z.vMax)} m/s schnell (${n0(z.vMaxF)} Hz). Ab etwa 17 m/s hoerbar, groesserer Port hilft.');
  }
  if (z.f3 == null) h.add('Keine untere Grenze (-3 dB) im berechneten Bereich gefunden.');
  if (zahl(b, 'fill') > 0) h.add('Die Wirkung der Daemmung ist nur geschaetzt.');
  if (zahl(b, 'fr') > 0) {
    h.add(zahl(b, 'tal') > 0
        ? 'Daemmstoff als Schicht an der Rueckwand: Stoffmodell nach Wilson. Hornresp rechnet das groeber, die Kurven weichen dort ab.'
        : zahl(b, 'lrc') > 0
        ? 'Kammer voll Daemmstoff: Stoffmodell nach Wilson im Rohr der Laenge lrc.'
        : 'Kammer voll Daemmstoff: Stoffmodell nach Wilson, die Kammer ist als Wuerfel angenommen (geschaetzt, nicht gegen Hornresp geprueft).');
  }
  if (zahl(b, 'zu') > 0 && zahl(b, 'vrc') > 0 && !(zahl(b, 'pa') > 0)) {
    h.add('Die Rueckkammer ist ausser Betrieb: Bei geschlossener Muendung strahlt die Rueckseite frei, sonst kaeme kein Schall heraus. Mit einem Port (pa) wird sie mitgerechnet.');
  }
  if (typ == 'pm') {
    h.add('Die Passivmembran hubt bei vollem Pegel bis ${n0(k.hubPm.reduce(m.max))} mm (eine Richtung). Mit dem erlaubten Hub im Datenblatt vergleichen.');
  }
  final e = d['env'] as Map;
  if (zahl(e, 'raumf') > 0) h.add('Der Einfluss des Raums ist nur geschaetzt.');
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
