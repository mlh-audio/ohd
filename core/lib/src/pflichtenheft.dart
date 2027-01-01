/// Pflichtenheft einer Box und ihre Bewertung: was sie koennen muss, was sie kann und wie weit sie daneben liegt.
library;

import 'dart:math' as m;
import 'dart:typed_data';

import 'entwurf.dart';
import 'loeser.dart';
import 'netzbau.dart';
import 'tabellen.dart';
import 'text.dart';

/// Wonach gesucht wird, wenn alles Geforderte eingehalten ist. [luft] und [impedanz] dienen nur der Frage, wie viel ueberhaupt geht.
enum Suchziel { tief, laut, glatt, klein, ausgewogen, luft, impedanz }

/// Die Forderungen, einzeln lockerbar. [von] meint den Beginn des Einsatzbereichs.
enum Muss { volumen, pegel, von, welligkeit, luft, impedanz }

/// Ab hier geht eine Box als 4-Ohm-Box durch. Viele Treiber mit 4 Ohm Nennimpedanz haben nur 2,5 bis 3 Ohm Gleichstromwiderstand, zwei davon parallel oder 2 Ohm liegen klar darunter.
const vierOhm = 2.4;

/// Was die Box koennen muss. Alles sind Grenzen, kein Gewinn an anderer Stelle wiegt sie auf. null = egal.
final class Pflichtenheft {
  /// Einsatzbereich (Hz). Nur hier zaehlen Pegel, Welligkeit und Luft. Der Pegel darf am unteren Ende hoechstens 3 dB unter dem Mittel liegen.
  final double von, bis;

  /// Luftvolumen hoechstens (L), Maximalpegel ueberall im Bereich mindestens (dB), Welligkeit hoechstens (dB von Spitze zu Tal),
  /// Impedanz mindestens (Ohm), Luft in Ports und Kanaelen hoechstens (m/s).
  final double? volumen, pegel, welligkeit, impedanz, luft;
  const Pflichtenheft({this.von = 40, this.bis = 120, this.volumen, this.pegel, this.welligkeit = 6, this.impedanz = vierOhm, this.luft = 17});

  double? operator [](Muss x) => switch (x) {
        Muss.volumen => volumen,
        Muss.pegel => pegel,
        Muss.von => von,
        Muss.welligkeit => welligkeit,
        Muss.luft => luft,
        Muss.impedanz => impedanz,
      };

  /// Kopie mit einem anderen Grenzwert, null = egal. Bei [Muss.von] steht null fuer "moeglichst tief" und laesst 2 Oktaven Luft.
  Pflichtenheft mit(Muss x, double? w) => Pflichtenheft(
      von: x == Muss.von ? w ?? m.min(bis / 1.5, von * 4) : von, bis: bis, volumen: x == Muss.volumen ? w : volumen, pegel: x == Muss.pegel ? w : pegel,
      welligkeit: x == Muss.welligkeit ? w : welligkeit, impedanz: x == Muss.impedanz ? w : impedanz, luft: x == Muss.luft ? w : luft);

  void pruefe() {
    if (!(von >= 15 && bis <= 1000 && bis >= von * 1.3)) throw Fehler(meldung('Der Einsatzbereich muss zwischen 15 und 1000 Hz liegen und oben mindestens 1,3-mal so hoch enden, wie er unten beginnt'));
    for (final x in [volumen, pegel, welligkeit, impedanz, luft]) if (x != null && !(x > 0 && x.isFinite)) throw Fehler(meldung('Grenzwerte muessen groesser als 0 sein'));
  }
}

/// Was ein Entwurf im Einsatzbereich leistet.
final class Leistung {
  /// Pegel: schwaechste Stelle des Maximalpegels im Bereich (dB) bei [pegelF] (Hz). [bremse]: was dort begrenzt, Index in [grenzen].
  /// [von]: tiefste Frequenz, bis zu der alles eingehalten ist (Hz). [hubPm]: Weg der Passivmembran (mm).
  final double pegel, pegelF, von, welligkeit, luft, impedanz, volumen, hubPm;
  final int bremse;
  const Leistung({required this.pegel, required this.pegelF, required this.bremse, required this.von, required this.welligkeit, required this.luft, required this.impedanz,
      required this.volumen, required this.hubPm});

  double operator [](Muss x) => switch (x) {
        Muss.volumen => volumen,
        Muss.pegel => pegel,
        Muss.von => von,
        Muss.welligkeit => welligkeit,
        Muss.luft => luft,
        Muss.impedanz => impedanz,
      };

  /// Wie weit [x] verfehlt ist, 0 = eingehalten. Etwa vergleichbar: 1 entspricht 1 dB.
  double daneben(Pflichtenheft g, Muss x) {
    final w = g[x];
    if (w == null) return 0;
    final d = switch (x) {
      Muss.volumen => 30 * m.log(volumen / w),
      Muss.pegel => w - pegel,
      Muss.von => 13 * m.log(von / w),
      Muss.welligkeit => welligkeit - w,
      Muss.luft => 15 * m.log(luft / w),
      Muss.impedanz => 15 * m.log(w / impedanz),
    };
    return d < 1e-6 ? 0 : d;
  }

  List<Muss> verfehlt(Pflichtenheft g) => [for (final x in Muss.values) if (daneben(g, x) > 0) x];
}

/// Pegel, den die Treiber ohne Gehaeuse oberhalb ihrer Resonanz bei der Messspannung machen (dB in 1 m).
double grundpegel(Json d) {
  final D = d['drv'] as Map, e = d['env'] as Map, n = zahl(D, 'n', 1), sd = zahl(D, 'sd') / 1e4, r = m.sqrt(sd / m.pi), rho = zahl(e, 'rho', 1.205);
  final masse = zahl(D, 'mmd') / 1000 + 16 / 3 * rho * r * r * r, seriell = D['wiring'] == 'seriell' && n > 1;
  final p = rho * zahl(D, 'bl') * sd * (seriell ? 1 : n) * zahl(e, 'u', 2.83) / (zahl(e, 'ang', 2) * m.pi * zahl(D, 're') * masse);
  return 20 * m.log(p / 2e-5) / m.ln10;
}

double _zuViel(double x, double grenze) => m.max(0, x / grenze - 1);
double _zuWenig(double x, double grenze) => m.max(0, grenze / m.max(x, 1e-9) - 1);

/// Membranflaeche eines Treibers und aller zusammen (cm²).
(double, double) membran(Json d) {
  final sd = zahl(d['drv'], 'sd');
  return (sd, sd * zahl(d['drv'], 'n', 1));
}

/// Kleinste Kammer, in die Korb und Magnet passen (L), aus der Membranflaeche geschaetzt: etwa 15 L hinter einem 18-Zoeller, 4 L hinter einem 12-Zoeller.
/// Vor der Membran reicht weniger.
double mindestkammer(Json d, {bool hinten = true}) {
  final (s1, s) = membran(d);
  return (hinten ? .35 : .2) * m.pow(s1, 1.5) * (s / s1) / 1000;
}

/// Wie weit ein Weg davon entfernt ist, ein Horn zu sein, 0 = ist eins.
double _rohr(List segs, double hals) {
  var rest = .75 * segs.fold(0.0, (x, s) => x + zahl(s, 'l')), a = hals, hier = hals;
  for (final s in segs) {
    final l = zahl(s, 'l'), von = zahl(s, 'von', a), e = zahl(s, 's'), x = (rest / l).clamp(0.0, 1.0);
    if (rest > 0) hier = m.pow(m.sqrt(von) + (m.sqrt(e) - m.sqrt(von)) * x, 2).toDouble();
    rest -= l;
    a = e;
  }
  return _zuWenig(a / hals, 2) + _zuWenig(hier, m.sqrt(hals * a));
}

/// Verstoesse gegen Regeln, ohne die sich die Box nicht bauen laesst oder die Rechnung nicht mehr stimmt. 0 = alles gut, sonst Summe der Abweichungen.
/// Die Grenzen sind Erfahrungswerte, keine Normen.
double regelverstoss(Json d) {
  final typ = d['type'] as String, b = d[typ] as Map;
  final (s1, s) = membran(d);
  double w(String k) => zahl(b, k);
  var o = 0.0;
  // Port: nicht laenger als anderthalb Kantenlaengen der Kammer, sonst passt er auch gewinkelt kaum hinein. Hoechstens halb so gross wie sie.
  // Das Loch passt in eine Wand der kleineren Kammer, sonst waeren es gar keine zwei Kammern.
  void port(double flaeche, double laenge, double liter, [double? kleiner]) => o += _zuViel(laenge, 1.5 * m.pow(liter * 1000, 1 / 3)) +
      _zuViel(flaeche * laenge / 1000, .5 * liter) +
      _zuViel(flaeche, .7 * m.pow((kleiner ?? liter) * 1000, 2 / 3));
  double rohre() => w('np') * m.pi * w('d') * w('d') / 4;
  // Trichter: nicht steiler als etwa 35 Grad und nirgends staerker verengt, sonst gilt die Rechnung mit ebenen Wellen nicht mehr
  void trichter(double a, double e, double l, double enger) => o += _zuViel((m.sqrt(e / m.pi) - m.sqrt(a / m.pi)).abs() / l, .7) + _zuWenig(e / a * 1.0001, enger);
  double weg(String liste, String anfang, double enger) {
    var a = w(anfang), l = 0.0;
    for (final s in b[liste] as List) {
      trichter(zahl(s, 'von', a), zahl(s, 's'), zahl(s, 'l'), enger);
      a = zahl(s, 's');
      l += zahl(s, 'l');
    }
    o += _zuViel(l, 600);
    return l;
  }

  final hinten = mindestkammer(d);
  if (familie[typ] case ((final v, final h), final ports)) {
    for (final k in kammern(typ)) o += _zuWenig(w('v$k'), k == h ? hinten : k == v ? mindestkammer(d, hinten: false) : hinten / 4);
    for (final MapEntry(key: i, value: (x, y, _)) in ports.entries) port(w('a$i'), w('l$i'), y > 0 ? m.max(w('v$x'), w('v$y')) : w('v$x'), y > 0 ? m.min(w('v$x'), w('v$y')) : null);
    return o;
  }
  switch (typ) {
    case 'closed' || 'pm':
      o += _zuWenig(w('vb'), hinten);
    case 'br':
      o += _zuWenig(w('vb'), hinten);
      port(rohre(), w('lp'), w('vb'));
    case 'bp':
      o += _zuWenig(w('vr'), hinten) + _zuWenig(w('vf'), mindestkammer(d, hinten: false));
      port(rohre(), w('lp'), w('vf'));
    case 'tl':
      weg('segs', 'a0', .3);
    case 'pf':
      // Die Kammer sitzt vor der Membran. Das Mass fuer hinten ist groesser und bleibt als Sicherheit
      o += _zuWenig(w('vc'), hinten);
      trichter(w('ss'), w('sm'), w('ls'), .5);
    default:
      // Ein Horn wird nach aussen weiter. Nur die Wege im Paraflex duerfen sich etwas verengen
      weg('segs', 'a0', typ == 'ph' ? .7 : 1);
      final segs = b['segs'] as List, r = m.sqrt(s1 / m.pi);
      double flaeche(int i) => i == 0 ? w('a0') : zahl(segs[i - 1], 's');
      double laenge(int i, int j) => [for (var k = i; k < j; k++) zahl(segs[k], 'l')].fold(0, (a, x) => a + x);
      if (const ['horn', 'od', 'ch'].contains(typ) && w('vrc') > 0) o += _zuWenig(w('vrc'), hinten);
      if (typ == 'horn' && w('vrc') == 0 && w('vtc') > 0) o += _zuWenig(w('vtc'), hinten);
      if (typ == 'ch') weg('segs2', 'a5', 1);
      // Erst mit deutlicher Oeffnung wirkt es als Horn, sonst ist es ein Rohr: Die Muendung ist mindestens so gross wie die Membran und doppelt so gross wie der Hals.
      // Nach drei Vierteln des Wegs ist es mindestens halb offen (in Oktaven der Flaeche), ein Rohr mit Trichter am Ende zaehlt nicht
      if (typ != 'ph') {
        final muendung = zahl(segs.last, 's') + (typ == 'ch' ? zahl((b['segs2'] as List).last, 's') : 0);
        o += _zuWenig(muendung, s) + m.min(_rohr(segs, w('a0')), typ == 'ch' ? _rohr(b['segs2'] as List, w('a5')) : double.infinity);
      }
      if (typ == 'ph') {
        trichter(w('s6'), w('s8'), w('l5') + w('l6'), .3);
        trichter(w('s8'), w('s9'), w('l7'), .3);
      }
      // Sitzt der Treiber am Kanal, braucht er dort Platz. Vor der Membran hoechstens etwa 3,3-fache Verdichtung, sonst leidet sie.
      // Auf der anderen Seite stecken Korb und Magnet im Kanal: etwa so breit wie der Korb und so tief wie der halbe Korb.
      // Tapped Horn und Paraflex haben keine eigene Kammer dafuer, dort muss eine der beiden Seiten so viel Platz bieten.
      final an = switch (typ) { 'od' => [w('tap').toInt()], 'th' => [w('tap1').toInt(), w('tap2').toInt()], _ => const <int>[] };
      final art = typ == 'ph' ? w('art').toInt() : 0;
      final seiten = switch (art) { 0 => [for (final i in an) flaeche(i)], 1 => [flaeche(1), phS7(b)], 2 => [flaeche(3), phS7(b)], 3 => [w('s8'), phS7(b)], _ => [w('s8'), flaeche(3)] };
      for (final x in seiten) o += _zuWenig(x, .3 * s);
      if (seiten.length == 2) o += _zuWenig(seiten.reduce(m.max), .8 * s1);
      // Die Oeffnung, durch die der hintere Weg ins Horn muendet, passt in die Wand des Horns
      if (typ == 'ph') o += _zuViel(w(art == 3 || art == 4 ? 's6' : 's9'), 2 * flaeche(art.isOdd ? 3 : 1));
      if (an.isNotEmpty) o += _zuWenig(laenge(0, an.first), r);
      if (typ == 'th') o += _zuWenig(laenge(an.last, segs.length), .7 * r) + _zuWenig(laenge(an.first, an.last), 2 * r);
  }
  return o;
}

/// Ergebnis einer Bewertung. [glatt]: fliessende Punktzahl fuer die Suche. [hart]: Punkte des Ziels ohne Abzuege. [verstoss]: 0 = alles eingehalten.
/// [regel]: Abweichung von den Bauregeln, steckt schon in [verstoss].
typedef Bewertung = ({double glatt, double hart, double verstoss, double regel, Leistung leistung});

/// Bewertet Entwuerfe nach einem Pflichtenheft. Zwischenspeicher werden wiederverwendet, deshalb je Isolate ein eigener Pruefer.
final class Pruefer {
  final Pflichtenheft heft;
  final Suchziel ziel;
  final Rechner _r;
  final int _a, _e, _k, _n;

  /// Wie eng die fliessenden Ersatzwerte am echten Minimum und Maximum liegen. 1 zum Suchen, mehr fuer den Schluss.
  double schaerfe = 1;

  /// So viel Abweichung von den Bauregeln zaehlt nicht. Eine fertige Box ist schon gebaut, nur was ein Treiber verschlechtert, spricht gegen ihn.
  double nachsicht = 0;
  late final Float64List _rand = Float64List(_n), _luft = Float64List(_n), _anteil = Float64List(_n);

  Pruefer._(this.heft, this.ziel, List<double> f, this._a, this._e, this._k) : _r = Rechner(f), _n = f.length;

  /// Die Grenzen des Bereichs liegen genau auf dem Raster. [fein]: doppelt so dicht, fuer das Endergebnis.
  factory Pruefer(Pflichtenheft heft, Suchziel ziel, {bool fein = false}) {
    final q = fein ? 2.4 : 1.0, von = heft.von, bis = heft.bis, unten = m.max(10.0, m.min(18.0, von / 1.5));
    List<double> teil(double a, double b, double jeOktave) {
      final n = m.max(4, (m.log(b / a) / m.ln2 * jeOktave * q).ceil());
      return [for (var i = 0; i < n; i++) a * m.pow(b / a, i / n)];
    }

    final u = teil(unten, von, 14), band = teil(von, bis, m.max(20, 30 / (m.log(bis / von) / m.ln2))), f = [...u, ...band, bis, ...teil(bis, m.max(300, bis * 2), 5).skip(1)];
    final a = u.length, e = a + band.length;
    var k = a;
    while (k < e && f[k] < von * 4 / 3) k++;
    return Pruefer._(heft, ziel, f, a, e, k);
  }

  Bewertung? pruefe(Json d) {
    final g = heft, typ = d['type'] as String, K = _r.rechne(netz(d), umgebung(d), wiederverwenden: true, innen: familie.containsKey(typ)), f = K.f, spl = K.spl;
    final liter = luftvolumen(d);
    // Muendungen und Ports zugleich, innere Kanaele dazu
    for (var i = 0; i < _n; i++) _luft[i] = m.max(K.v[i], K.vInnen[i]);
    var summe = 0.0, lo = double.infinity, hi = double.negativeInfinity, mi = _a, v = 0.0, pm = 0.0;
    for (var i = _a; i <= _e; i++) {
      summe += spl[i];
      if (spl[i] < lo) lo = spl[i];
      if (spl[i] > hi) hi = spl[i];
      if (K.splMax[i] < K.splMax[mi]) mi = i;
      if (_luft[i] > v) v = _luft[i];
      if (K.hubPm[i] > pm) pm = K.hubPm[i];
    }
    final n = _e - _a + 1, mittel = summe / n, pegel = K.splMax[mi];
    if (!mittel.isFinite || !pegel.isFinite) return null;
    var z = double.infinity;
    for (var i = 0; i < _n; i++) if (f[i] >= 20 && K.z[i] < z) z = K.z[i];

    // Abstand zum Abfall, in dB. Ueber dem Bereich zaehlt nur das untere Ende, darunter auch Pegel und Luft.
    double rand(int i) {
      var r = spl[i] - mittel + 3;
      if (i < _a) {
        if (g.pegel != null) r = m.min(r, K.splMax[i] - g.pegel!);
        if (g.luft != null) r = m.min(r, 20 * m.log(g.luft! / m.max(_luft[i], 1e-9)) / m.ln10);
      }
      return r;
    }

    var tiefste = f[_k], i = _k, kante = double.infinity, oktaven = 0.0, lauf = double.infinity, buckel = 0.0, drin = true;
    for (; i >= 0; i--) {
      final r = _rand[i] = rand(i);
      if (i >= _a && r < kante) kante = r;
      if (r < lauf) lauf = r;
      if (drin) {
        if (r < 0) {
          drin = false;
          // Springt die Bedingung am Rand des Bereichs, gibt es zwischen den Punkten nichts zu teilen
          if (i < _k) tiefste = f[i + 1] * m.pow(f[i] / f[i + 1], (_rand[i + 1] / (_rand[i + 1] - r)).clamp(0, 1));
          if (i == _a - 1 && tiefste > f[_a]) tiefste = f[_a];
        } else {
          tiefste = f[i];
        }
      }
      if (i < _a) {
        final c = _anteil[i] = 1 / (1 + m.exp(-lauf / .4));
        if (f[i] >= 20) oktaven += c * m.log(f[i + 1] / f[i]) / m.ln2;
        if (f[i] >= g.von / 2) buckel = m.max(buckel, spl[i] - mittel);
      }
    }
    final L = Leistung(pegel: pegel, pegelF: f[mi], bremse: K.grenze[mi], von: tiefste, welligkeit: hi - lo, luft: v, impedanz: z, volumen: liter, hubPm: pm);

    // Wie Bauregeln zaehlen: ein droehnender Buckel unter dem Bereich, eine ueberforderte Passivmembran und eine Box, die ihre Treiber nur abwuergt.
    // Die ist zwar gleichmaessig, aber im Mittel mehr als 12 dB leiser als die Treiber ohne Gehaeuse
    final xmax = zahl(d['drv'], 'xmax'), roh = regelverstoss(d) + _zuViel(grundpegel(d) - mittel, 12) + _zuViel(buckel, m.max(3, (g.welligkeit ?? 6) / 2 + 1)) + (typ == 'pm' ? _zuViel(pm, 2 * xmax) : 0);

    final regel = m.max(0.0, roh - nachsicht);

    // Fliessende Ersatzwerte: kein Knick, wenn die schwaechste Stelle den Ort wechselt
    var sp = 0.0, sl = 0.0, sh = 0.0, sv = 0.0;
    final bezugV = g.luft ?? m.max(v, 1e-9), tp = .5 / schaerfe, tw = .35 / schaerfe, hoch = 16 * schaerfe;
    for (var i = _a; i <= _e; i++) {
      sp += m.exp((pegel - K.splMax[i]) / tp);
      sl += m.exp((lo - spl[i]) / tw);
      sh += m.exp((spl[i] - hi) / tw);
      sv += m.pow(_luft[i] / bezugV, hoch);
    }
    final norm = n / 6;
    final pegelG = pegel - tp * m.log(sp / norm), welligG = hi - lo + tw * (m.log(sl / norm) + m.log(sh / norm));
    final v0 = bezugV * m.pow(sv, 1 / hoch);
    final lg = m.log(liter) / m.ln2;
    double punkte(double p, double w, double okt) => switch (ziel) {
          Suchziel.laut => p - .1 * lg - .02 * w,
          // Unter 20 Hz bringt mehr Tiefgang nichts mehr, dann zaehlt der Pegel
          Suchziel.tief => 9 * okt + .1 * p - .05 * w - .1 * lg,
          Suchziel.glatt => -w + .02 * p - .05 * lg,
          Suchziel.klein => -3 * lg + .02 * p - .02 * w,
          // Hoffmanns Regel: 3 dB Pegel, doppeltes Volumen oder eine Drittel Oktave Tiefgang sind gleich viel wert
          Suchziel.ausgewogen => p + 9 * okt - 3 * lg - .3 * w,
          Suchziel.luft => -20 * m.log(v0) / m.ln10 - .02 * w,
          Suchziel.impedanz => 20 * m.log(z) / m.ln10 + .02 * p,
        };
    double strafe(double x, double k) => x <= 0 ? 0 : k * (x + x * x);
    var ab = strafe(regel, 60) + strafe(-kante, 4);
    if (g.volumen != null) ab += strafe(liter / g.volumen! - 1, 60);
    if (g.pegel != null) ab += strafe(g.pegel! - pegelG, 3);
    if (g.welligkeit != null) ab += strafe(welligG - g.welligkeit!, 3);
    if (g.luft != null) ab += strafe(v0 / g.luft! - 1, 40);
    if (g.impedanz != null) ab += strafe(g.impedanz! / z - 1, 60);
    var verstoss = regel < 1e-6 ? 0.0 : 20 * regel;
    for (final x in Muss.values) verstoss += L.daneben(g, x);
    final okt = m.max(0.0, m.log(g.von / m.max(20, tiefste)) / m.ln2);
    return (glatt: punkte(pegelG, welligG, oktaven) - ab, hart: punkte(pegel, hi - lo, okt), verstoss: verstoss, regel: regel, leistung: L);
  }
}
