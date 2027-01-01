/// Startwerte aus Lehrbuchformeln und Aendern der Groesse.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'text.dart';
import 'kennzahlen.dart';
import 'netzbau.dart';

const auslegbar = {
  'closed': 'Volumen fuer Qtc 0,71 (nach Small)',
  'br': 'Volumen und Abstimmung nach Margolis und Small',
  'horn': 'Exponentialhorn nach Keele, Rueckkammer gleicht den Hals aus (Leach)',
  'tl': 'Viertelwelle auf fs, Flaeche 1,25 Sd',
  'od': 'Offset-Horn, Viertelwelle auf die Zielfrequenz',
  'th': 'Tapped Horn, Viertelwelle auf die Zielfrequenz',
};

/// Entwurf auf seinen Treiber auslegen. [f]: Zielfrequenz in Hz, gebraucht von horn, od und th.
Json auslegen(Json d0, [double f = 40]) {
  final d = kopie(d0) as Json, typ = d['type'] as String, b = d[typ] as Json, c = zahl(d['env'], 'c'), rho = zahl(d['env'], 'rho');
  if (!auslegbar.containsKey(typ)) throw Fehler(meldung('Auslegen geht mit {0}, nicht mit {1}', [auslegbar.keys.join(', '), typ]));
  if (!(f >= 10 && f <= 500)) throw Fehler(meldung('Die Zielfrequenz muss zwischen 10 und 500 Hz liegen'));
  final D = ersatztreiber(d['drv']), T = thieleSmall(d['drv'], c: c, rho: rho), n = zahl(D, 'n'), S = zahl(D, 'sd') * n, vas = T.vas * n;
  double r(double x, [int stellen = 0]) => double.parse(x.toStringAsFixed(stellen));
  double vol(double x, double min) => r(m.min(3000, m.max(min, x)), 1);
  final qts = T.qts.toStringAsFixed(2).replaceFirst('.', ',');
  b.removeWhere((k, _) => const ['atc', 'pa', 'pl', 'pq', 'zu'].contains(k) || typ != 'od' && k == 'tal' || typ == 'closed' && k == 'lrc');
  for (final k in ['fill', 'fr', 'lrc']) if (b.containsKey(k) && typ != 'od') b[k] = 0;
  switch (typ) {
    case 'closed':
      final a = m.pow(.7071 / T.qts, 2) - 1;
      if (!(a > .05)) throw Fehler(meldung('Der Treiber hat Qts {0}. Fuer eine geschlossene Box mit Qtc 0,71 ist das zu hoch.', [qts]));
      b['vb'] = vol(vas / a, 1);
    case 'br':
      if (T.qts > .7) throw Fehler(meldung('Der Treiber hat Qts {0}. Diese Faustformel gilt nur bis etwa 0,7.', [qts]));
      b['vb'] = vol(15 * m.pow(T.qts, 2.87) * vas, 1);
      final fb = .42 * m.pow(T.qts, -.9) * T.fs, np = portEckig(b) ? b['np'] as num : m.max(1, m.min(4, n.toInt() * 2));
      b['np'] = np;
      b['d'] = r(m.sqrt(S * .3 / np * 4 / m.pi), 1);
      b['lp'] = r(portlaenge(d, fb), 1);
      while (b['lp'] > 60 && b['d'] > 4) {
        b['d'] = r(b['d'] * .9, 1);
        b['lp'] = r(portlaenge(d, fb), 1);
      }
      // Ein eckiger Port behaelt Anzahl und Breite, die gibt meist die Box vor
      if (portEckig(b)) {
        b['ph'] = r(m.pi * zahl(b, 'd') * zahl(b, 'd') / 4 / zahl(b, 'pb'), 1).clamp(1.5, 200);
        b['lp'] = r(portlaenge(d, fb), 1);
      }
      if (!(b['lp'] >= .5)) b['lp'] = .5;
    case 'horn':
      // Muendung: Umfang = Wellenlaenge im freien Raum, im kleineren Raumwinkel entsprechend kleiner
      final lam = c / f, hals = m.min(S * 1.5, m.max(S * .15, 2 * m.pi * T.fs * T.qes * vas / 1000 / c * 1e4)), mund = lam * lam / (4 * m.pi) * raumwinkel(d) / 4 * 1e4;
      if (mund <= hals) throw Fehler(meldung('Bei {0} Hz waere die Muendung kleiner als der Hals. Nimm eine tiefere Zielfrequenz.', [r(f)]));
      final l = m.log(mund / hals) * c / (4 * m.pi * f) * 100;
      b['a0'] = r(hals);
      b['vtc'] = 0;
      b['segs'] = [for (var i = 1; i < 4; i++) <String, dynamic>{'s': r(hals * m.pow(mund / hals, i / 3)), 'l': r(l / 3, 1), 'form': 'exp'}];
      final k = 2 * m.pi * f * rho * c / (hals / 1e4) - n / (zahl(D, 'cms') / 1e3 * m.pow(S / 1e4, 2));
      b['vrc'] = k > 0 ? vol(rho * c * c / k * 1000, .5) : 3000.0;
    case 'tl':
      final l = c / (4 * T.fs) * 100 - .6 * m.sqrt(S * 1.25 / m.pi);
      b['a0'] = r(S * 1.25);
      b['segs'] = [<String, dynamic>{'s': r(S * 1.25), 'l': r(l, 1), 'form': 'con'}];
    default:
      final l = c / (4 * f) * 95, a = S * .9, q = typ == 'th' ? 4 / .9 : 5 / .9;
      Json teil(double bis, double laenge) => {'s': r(a * m.pow(q, bis)), 'l': r(l * laenge, 1), 'form': 'con'};
      b['a0'] = r(a);
      if (typ == 'th') {
        b.addAll({'tap1': 1, 'tap2': 2, 'segs': [teil(.08, .08), teil(.86, .78), teil(1, .14)]});
      } else {
        b.addAll({'tap': 1, 'segs': [teil(.08, .08), teil(1, .92)]});
      }
  }
  return pruefe(d);
}

final _laenge = RegExp(r'^(l\d|lrc|lp|pl|pb|ph|tal|d|ls|ll|le)$'), _flaeche = RegExp(r'^(a\d|ap|pa|atc|s\d|ss|sl|sm|sp)$'), _volumen = RegExp(r'^(v\d|vb|vr|vf|vrc|vtc|vc)$');

/// Alle Laengen mal [k], Flaechen mal k², Volumen mal k³. Der Treiber bleibt.
Json skaliere(Json d0, double k) {
  if (!(k >= .1 && k <= 10)) throw Fehler(meldung('Der Faktor muss zwischen 0,1 und 10 liegen'));
  final d = kopie(d0) as Json, b = d[d['type']] as Json;
  double r(num x) => double.parse(x.toStringAsPrecision(5));
  for (final e in b.entries.toList()) {
    if (e.value case final num v) {
      if (_laenge.hasMatch(e.key)) b[e.key] = r(v * k);
      if (_flaeche.hasMatch(e.key)) b[e.key] = r(v * k * k);
      if (_volumen.hasMatch(e.key)) b[e.key] = r(v * k * k * k);
    }
  }
  for (final s in [...(b['segs'] ?? const []) as List, ...(b['segs2'] ?? const []) as List]) {
    s['l'] = r(s['l'] * k);
    s['s'] = r(s['s'] * k * k);
    if (s['von'] != null) s['von'] = r(s['von'] * k * k);
  }
  return pruefe(d);
}

/// Luft (L) in einem Kegelstumpf mit Durchmessern [d1], [d2] und Hoehe [h] in cm, z. B. vor der Membran.
double kegelstumpf(double d1, double d2, double h) => m.pi * h / 12 * (d1 * d1 + d1 * d2 + d2 * d2) / 1000;
