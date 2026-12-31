// Dart-Kern gegen die Hornresp-Exporte. Aufruf: dart run pruefung/golden.dart test/golden
// Danach jede Datei lesen, wieder schreiben, Zeile fuer Zeile vergleichen und noch einmal rechnen.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import 'package:horn_kern/src/hornresp.dart';
import 'package:horn_kern/src/loeser.dart';
import 'package:horn_kern/src/netzbau.dart';

double w(List<double> a, List<double> b, bool Function(int) mit, double Function(double, double) f) {
  var x = 0.0;
  for (var i = 0; i < a.length; i++) if (mit(i)) x = m.max(x, f(a[i], b[i]));
  return x;
}

double wink(double a, double b) => (a - b - 360 * ((a - b) / 360).round()).abs();
Map<String, List<double>> kurven(String p) {
  final z = [for (final x in File(p).readAsStringSync(encoding: latin1).replaceAll('\r', '').split('\n')) if (x.trim().isNotEmpty) x.split('\t')];
  return {for (var i = 0; i < z[0].length; i++) z[0][i].trim(): [for (final y in z.skip(1)) double.parse(y[i])]};
}

void main(List<String> a) {
  final g = a[0], bes = jsonDecode(File('$g/besonderes.json').readAsStringSync()) as Map;
  var schlecht = 0, n = 0;
  final namen = [for (final x in Directory(g).listSync()) if (x.path.endsWith('_record.txt')) x.uri.pathSegments.last.replaceFirst('_record.txt', '')]..sort();
  for (final k in namen) {
    final b = (bes[k] ?? const {}) as Map, text = File('$g/${k}_record.txt').readAsStringSync(encoding: latin1), out = <String>[k.padRight(9)];
    final d = leseHornresp(text, name: k, rohr: k == 'caseU').entwurf, h = kurven('$g/${k}_out.txt'), f = h['Freq (hertz)']!;
    out.add((d['type'] as String).padRight(6));
    if (b['ausgelassen'] != true) {
      n++;
      final r = Rechner(f).rechne(netz(d), umgebung(d), alles: true), M = r.mehr!, bis = (b['bis_hz'] ?? 20001) as num, s = h['SPL (dB)']!, sm = s.reduce(m.max), gr = (b['grenze_db'] ?? .05) as num;
      bool im(int i) => f[i] <= bis;
      final ds = b['nur_impedanz'] == true ? null : w(r.spl, s, (i) => im(i) && s[i] >= sm - ((b['ab_max_db'] ?? 1e9) as num), (x, y) => (x - y).abs());
      final dz = w(r.z, h['Ze (ohms)']!, im, (x, y) => (20 * m.log(x / y) / m.ln10).abs());
      out.add('Pegel ${ds?.toStringAsFixed(4) ?? '-'} dB, Impedanz ${dz.toStringAsFixed(4)} dB (Grenze $gr)');
      if ((ds ?? 0) > gr || dz > gr) {
        schlecht++;
        out.add('FEHLER');
      }
      if (h.containsKey('Efficiency (%)') && ds != null) {
        double rel(double x, double y) => (x / y - 1).abs();
        double max(String s, List<double> x, double ab) => w(x, h[s]!, (i) => f[i] < 20001 && h[s]![i].abs() >= ab, rel);
        final e = {'eta': max('Efficiency (%)', M.wirkungsgrad, .01), 'U': max('Vout (volts)', M.spannung, 0), 'P': max('Pout (watts)', M.leistung, .001), 'I': max('Iout (amps)', M.strom, .001)};
        final p1 = w(r.phase, h['CPhase (deg)']!, (i) => true, wink), p2 = w(r.phase, h['CPhase (deg)']!, (i) => true, (x, y) => wink(x + 180, y)), ph = m.min(p1, p2);
        final gd = w(r.gd, h['Delay (msec)']!, (i) => i > 1 && i < f.length - 2 && f[i] < 1000, (x, y) => (x - y).abs() / (x.abs() + 1));
        out.add('${e.entries.map((x) => '${x.key} ${x.value.toStringAsFixed(4)}').join(' ')} Phase ${ph.toStringAsFixed(3)} Laufzeit ${gd.toStringAsFixed(4)}');
        if (e['eta']! > .005 || e['U']! > .002 || e['P']! > .005 || e['I']! > .002 || ph > .5) {
          schlecht++;
          out.add('FEHLER');
        }
      }
      if (k == 'vbr2') {
        // Maximalpegel wie Hornresp: Hub oder Wirkleistung
        final q = kurven('$g/vbr2_maximalpegel.txt'), d2 = leseHornresp(text, endstufe: true).entwurf;
        d2['env']..remove('pamp')..remove('iamp')..['umax'] = 1e6;
        final x = Rechner(f).rechne(netz(d2), umgebung(d2)), u = w(x.splMax, q['SPL (dB)']!, (i) => true, (x, y) => (x - y).abs());
        out.add('Maximalpegel ${u.toStringAsFixed(4)} dB');
        if (u > .05) schlecht++;
      }
    }
    final W = schreibeHornresp(d).text, x = text.replaceAll('\r', '').split('\n'), y = W.replaceAll('\r', '').split('\n');
    var anders = (x.length - y.length).abs();
    for (var i = 0; i < m.min(x.length, y.length); i++) {
      if (x[i] == y[i]) continue;
      anders++;
      if (a.length > 1) out.add('\n     ${x[i]} | ${y[i]}');
    }
    final F = [for (var i = 0; i < 60; i++) 10 * m.pow(500, i / 59).toDouble()], d3 = leseHornresp(W, rohr: k == 'caseU').entwurf;
    final r1 = Rechner(F).rechne(netz(d), umgebung(d)), r2 = Rechner(F).rechne(netz(d3), umgebung(d3)), u = w(r1.spl, r2.spl, (i) => true, (x, y) => (x - y).abs());
    out.add('zurueck: $anders andere Zeilen, ${u.toStringAsFixed(4)} dB');
    if (u > .01) {
      schlecht++;
      out.add('FEHLER');
    }
    print(out.join('  '));
  }
  print('$n Faelle, $schlecht Fehler');
  exitCode = schlecht > 0 ? 1 : 0;
}
