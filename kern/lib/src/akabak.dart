/// Entwurf als AKABAK-Skript (Version 2) schreiben. Schreibweise an Exporten aus Hornresp abgelesen, mit AKABAK selbst nicht geprueft.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'text.dart';
import 'filter.dart';
import 'kanal.dart';
import 'kennzahlen.dart';
import 'komplex.dart';
import 'loeser.dart';
import 'netzbau.dart';

/// Flaeche (m²) eines Kanalstuecks an der Stelle [x] von 0 bis 1.
double _flaeche(Stueck e, double x) {
  if (e.par) return e.a + (e.b - e.a) * x;
  final q = e.m * e.L * x, r = e.m == 0 ? e.a + e.da * e.L * x : e.a * cosh(q) + e.da / e.m * sinh(q);
  return r * r;
}


String _rein(String s) => s.replaceAllMapped(
    RegExp(r'[^\x20-\x7e]'), (x) => const {'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'Ä': 'Ae', 'Ö': 'Oe', 'Ü': 'Ue', 'ß': 'ss', '²': '2', '³': '3', '·': ' '}[x[0]] ?? ' ');

/// Geprueften Entwurf als Skript. Hinweise nennen alles, was es nicht enthaelt.
({String text, List<String> hinweise}) schreibeAkabak(Json d) {
  if (d['type'] == 'pm') throw Fehler(meldung('Eine Passivmembran laesst sich nicht in ein AKABAK-Skript schreiben, das kann Hornresp auch nicht.'));
  final N = netz(d), D = ersatztreiber(d['drv']), E = d['env'] as Map, note = <String>{}, z = <String>[], n = zahl(D, 'n').toInt();
  double w(String k) => zahl(D, k);
  String u(double v, [int st = 2]) => v.toStringAsFixed(st);
  String sci(double v) => v.toStringAsExponential(3).toUpperCase();
  int kn(int i) => 10 + i;
  var nr = 0, frei = 10 + N.n, oeffnung = 0;

  if (w('leb') > 0 || w('ke') > 0 || w('rss') > 0) note.add(meldung('Die genauere Schwingspule ist nicht enthalten, nur Le.'));
  if (w('vl') > 0) note.add(meldung('Die Verluste der Spule sind nicht enthalten.'));
  if (w('ams') > 0) note.add(meldung('Die Daempfung der Einspannung ist nicht enthalten.'));
  if (N.teile.any((e) => e is Kammer && (e.fr > 0 || e.eta > 0) || e is Kanal && e.st.any((p) => p.fr > 0))) note.add(meldung('Daemmstoff ist nicht enthalten.'));
  if (N.teile.any((e) => e is Leck)) note.add(meldung('Die Undichtigkeit ist nicht enthalten.'));
  if (zahl(E, 'rg') > 0) note.add(meldung('Der Kabelwiderstand ist nicht enthalten.'));
  if (filterAus(E['filter'] as Map?) != null || weichenteile(d).any((p) => p.wirkt)) note.add(meldung('Filter und Weiche sind nicht enthalten.'));
  if (zahl(E, 'raumf') > 0) note.add(meldung('Der Raum ist nicht enthalten.'));
  if (n > 1) note.add(meldung('{0} Treiber stehen einzeln im Skript.', [n]));

  z.addAll([
    '|${_rein(d['name'])}', '|Geschrieben vom Open Horn Designer', //
    '|In AKABAK einstellen: c = ${u(zahl(E, 'c'), 1)} m/s, rho = ${u(zahl(E, 'rho'), 3)} kg/m3, Spannung ${u(zahl(E, 'u'))} V, Abstrahlung in ${u(raumwinkel(d))} Pi', '',
    "Def_Driver 'Treiber'", '  Sd=${u(w('sd'))}cm2', '  Bl=${u(w('bl'))}Tm', '  Cms=${sci(w('cms') / 1e3)}m/N', '  Rms=${u(w('rms'))}Ns/m',
    '  fs=${u(thieleSmall(d['drv'], c: zahl(E, 'c'), rho: zahl(E, 'rho')).fs)}Hz  |entspricht Mmd = ${u(w('mmd'))} g', '  Le=${u(w('le'))}mH', '  Re=${u(w('re'))}ohm', '  ExpoLe=1', '',
    "System 'Box'", '',
  ]);
  final reihe = n > 1 && D['wiring'] == 'seriell', T = N.treiber;
  for (var i = 0; i < n; i++) {
    final el = reihe ? '${i > 0 ? 100 + i : 1}=${i == n - 1 ? 0 : 101 + i}' : '1=0';
    z.addAll(["  Driver 'T${i + 1}' Def='Treiber'", '    Node=$el=${kn(T.hinten)}=${kn(T.vorn)}', '']);
  }
  void rohrstueck(String name, int a, int b, double s, double l) =>
      z.addAll(["  Duct '$name'", '    Node=$a=$b', '    SD=${u(s * 1e4)}cm2', '    Len=${u(l * 100)}cm', '    Visc=0', '']);
  // Ein Waveguide laeuft immer vom kleinen zum grossen Ende. [t] null: konisch
  void trichter(String name, int a, int b, double x, double y, double l, [double? t]) {
    if (x > y) (a, b, x, y) = (b, a, y, x);
    z.addAll([
      "  Waveguide '$name'", '    Node=$a=$b', '    STh=${u(x * 1e4)}cm2', '    SMo=${u(y * 1e4)}cm2', '    Len=${u(l * 100)}cm', //
      if (t == null) '    Conical' else if ((t - 1).abs() >= 1e-6) '    T=${u(t, 3)}', '',
    ]);
  }

  void stueck(int a, int b, Stueck e) {
    final k = ++nr;
    if (e.par && (e.a - e.b).abs() > 1e-9 * e.a) {
      // Flaeche waechst linear: aus kurzen Kegeln zusammengesetzt
      var i = a;
      for (var q = 0; q < 8; q++) {
        final j = q == 7 ? b : frei++;
        trichter('Kanal $k.${q + 1}', i, j, _flaeche(e, q / 8), _flaeche(e, (q + 1) / 8), e.L / 8);
        i = j;
      }
      return;
    }
    final x = _flaeche(e, 0), y = _flaeche(e, 1), g = e.m.abs();
    if ((x / y - 1).abs() < 1e-9 && g == 0) return rohrstueck('Kanal $k', a, b, x, e.L);
    trichter('Kanal $k', a, b, x, y, e.L, g == 0 ? null : (y > x ? e.da / (g * m.sqrt(x)) : -e.db / (g * m.sqrt(y))));
  }

  for (final e in N.teile) {
    switch (e) {
      case Kammer(:final v):
        if (!(v > 0)) continue;
        final a = m.pow(v, 1 / 3).toDouble();
        rohrstueck('Kammer ${u(v * 1000, 1)} L', frei++, kn(e.i), a * a, a);
      case Kanal(:final st):
        if (st.isEmpty) continue;
        if (st.any((p) => p.par && (p.a - p.b).abs() > 1e-9 * p.a) || st.length > 40) note.add(meldung('Parabolische Abschnitte, Traktrix und OS-Waveguide sind aus kurzen Stuecken zusammengesetzt.'));
        var i = e.um ? frei++ : kn(e.i);
        final ziel = e.um ? kn(e.i) : (e.j < 0 ? frei++ : kn(e.j));
        for (final (k, p) in st.indexed) {
          final j = k == st.length - 1 ? ziel : frei++;
          stueck(i, j, p);
          i = j;
        }
      case Oeffnung():
        z.addAll(["  Radiator '${_rein(e.name)}'", '    Node=${kn(e.i)}', '    SD=${u(e.s * 1e4)}cm2', '    Label=${++oeffnung}', '']);
      case Leck():
    }
  }
  note.add(meldung('Kammern stehen als Rohr mit gleichem Inhalt im Skript. Mit AKABAK selbst ist das Skript nicht geprueft, nur gegen die Schreibweise von Hornresp.'));
  return (text: z.join('\r\n'), hinweise: note.toList());
}
