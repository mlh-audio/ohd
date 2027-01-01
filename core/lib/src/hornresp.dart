/// Hornresp-Exportdateien lesen und schreiben. Nur Datenaustausch: Feldnamen und Zahlen wie im Export, sonst nichts aus Hornresp.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'filter.dart';
import 'kanal.dart' show hypT;
import 'netzbau.dart';
import 'tabellen.dart';
import 'text.dart';

/// Luftwerte, mit denen Hornresp ab Werk rechnet.
const hornrespC = 344.0, hornrespRho = 1.205;

const _familie = {'BP4': 'bp', 'BP6S': 'bp6s', 'BP6P': 'bp6p', 'BP8S': 'bp8s', 'BP8P': 'bp8p', 'BPA': 'bpa', 'BPB': 'bpb', 'BPC': 'bpc', 'DBR': 'dbr', 'ABC': 'abc'};
final _bekannt = ['Nd', 'OD', 'OD1', 'OD2', 'TH', 'TH1', 'PH1', 'PH2', 'PH3', 'PH4', 'CH', 'CH1', ..._familie.keys];

typedef _Feld = (String, String);

/// {Abschnitt: [(Schluessel, Wert)]}
Map<String, List<_Feld>> _zerlege(String text) {
  final out = <String, List<_Feld>>{}, zeile = RegExp(r'^(.+?) = (.*)$'), rand = RegExp(r'^[|: ]+|[|: ]+$');
  var ab = '';
  for (final z in text.replaceAll('\r', '').split('\n')) {
    if (z.startsWith('|')) {
      final k = z.replaceAll(rand, '');
      if (k.isNotEmpty) ab = k.split(RegExp(r'\s+')).first;
      if (z.contains('SEMI') || z.contains('DAMPING')) ab = 'ADVANCED';
      continue;
    }
    if (zeile.firstMatch(z) case final t?) (out[ab] ??= []).add((t[1]!.trim(), t[2]!.trim()));
  }
  if (!['HORN', 'TRADITIONAL', 'CHAMBER'].every(out.containsKey)) throw Fehler(meldung('Das ist keine Hornresp-Exportdatei.'));
  return out;
}

double _z(Map<String, String> o, String k, [double sonst = 0]) {
  final v = o.containsKey(k) ? double.tryParse(o[k]!) : sonst;
  if (v == null || !v.isFinite) throw Fehler(meldung('Hornresp-Datei: {0} = {1} ist keine Zahl', [k, pyRepr(o[k])]));
  return v;
}

/// Exportdatei (Text) zu Entwurf und Hinweisen. Was nicht uebernommen werden kann, ist ein Fehler, kein stilles Weglassen.
///
/// [rohr]: Rueckkammer als Rohr der Laenge Lrc statt als reines Volumen. [endstufe]: auch Pamp und Iamp uebernehmen und die Waerme ueber
/// die Wirkleistung begrenzen, wie Hornresp es tut.
({Json entwurf, List<String> hinweise}) leseHornresp(String text, {String? name, String dateiname = 'Hornresp', bool rohr = false, bool endstufe = false}) {
  final R = _zerlege(text);
  Map<String, String> teil(String k) => {for (final (a, b) in R[k] ?? const <_Feld>[]) a: b};
  final T = teil('TRADITIONAL'), C = teil('CHAMBER'), X = teil('MAXIMUM'), A = teil('RADIATION,'), S = teil('STATUS');

  final (cfg, zv) = R['TRADITIONAL']!.last;
  if (!_bekannt.contains(cfg)) throw Fehler(meldung('Der Aufbau "{0}" wird noch nicht gelesen. Moeglich: {1}', [cfg, _bekannt.join(', ')]));
  final anzahl = RegExp(r'^([1-9])([SP]?)$').firstMatch(zv.isEmpty || zv == cfg ? '1' : zv);
  if (anzahl == null) throw Fehler(meldung('Die Treiberanordnung "{0}" wird noch nicht gelesen', [zv]));
  for (final k in ['Sd', 'Bl', 'Cms', 'Mmd', 'Re']) if (!(_z(T, k) > 0)) throw Fehler(meldung('Hornresp-Datei: Treiberwert {0} fehlt oder ist 0', [k]));

  final zu = _z(S, 'Closed Mouth Flag') != 0;
  // Dinge, die das Ergebnis aendern und hier fehlen
  final nein = <String>[
    if (zu && !(cfg == 'Nd' || cfg.startsWith('OD'))) meldung('geschlossene Muendung bei dieser Bauform'),
  ];
  final fuell = teil('ABSORBENT'), fuellung = [for (var i = 1; i < 5; i++) (_z(fuell, 'Fr$i'), _z(fuell, 'Tal$i', 100))];
  final sp = C.keys.where(RegExp(r'^Sp[1-9]$').hasMatch).firstOrNull;
  if (!cfg.startsWith('PH')) {
    final eigen = {
      'Vrc', 'Lrc', 'Fr', 'Tal', 'Vtc', 'Atc', 'Ap', 'Lpt', 'Acoustic Path Length', //
      if (cfg.startsWith('CH')) ...['Ap1', 'Lp'] else if (sp != null && cfg == 'Nd') ...[sp, 'Cmp', 'Mmp', 'Rmp'],
    };
    final fremd = [for (final k in C.keys) if (!eigen.contains(k) && _z(C, k) != 0) k]..sort();
    if (fremd.isNotEmpty) nein.add(meldung('Kammerwerte {0}', [fremd.join(', ')]));
  }
  if (nein.isNotEmpty) throw Fehler(meldung('Diese Datei nutzt etwas, das dieses Programm noch nicht kann: {0}', [nein.join('; ')]));

  // Hornabschnitte, je vier Zeilen
  final seg = _familie.containsKey(cfg) ? const <_Feld>[] : R['HORN']!, ss = <Json>[], tw = teil('HORN')['T'];
  Json? horn2;
  double? a0, vor;
  for (var i = 0; i < seg.length - 3; i += 4) {
    final s1 = double.tryParse(seg[i].$2), s2 = double.tryParse(seg[i + 1].$2), form = seg[i + 2].$1, l = double.tryParse(seg[i + 2].$2);
    if (s1 == null || s2 == null || l == null) throw Fehler(meldung('Hornresp-Datei: Hornabschnitt nicht lesbar'));
    if (l <= 0) continue;
    final k = const {'Con': 'con', 'Exp': 'exp', 'Par': 'par', 'Hyp': 'hyp'}[form] ?? (throw Fehler(meldung('Die Hornform "{0}" wird noch nicht gelesen', [form])));
    final (fr, fa) = fuellung[i ~/ 4];
    final s = <String, dynamic>{'s': s2, 'l': l, 'form': k, if (k == 'hyp') 't': double.tryParse(tw ?? '$hypT') ?? hypT, if (fr != 0) 'fr': fr, if (fr != 0) 'fa': fa};
    if (cfg.startsWith('CH') && i == 12) {
      horn2 = {'a5': s1, 'segs2': [s]};
      continue;
    }
    if (vor != null && (s1 - vor).abs() > .005 + 1e-6 * vor) s['von'] = s1; // Flaechensprung
    a0 = a0 == null || a0 == 0 ? s1 : a0;
    vor = s2;
    ss.add(s);
  }

  final vtc = _z(C, 'Vtc') / 1000, vrc = _z(C, 'Vrc'), hin = <String>[], port = _z(C, 'Ap') > 0 && _z(C, 'Lpt') > 0;
  // Daemmstoff als Schicht an der Rueckwand
  final belegt = !port && vrc > 0 && _z(C, 'Fr') > 0 && _z(C, 'Tal') > 0;
  // ohne Muendung fragt Hornresp nicht nach "masked" und rechnet die Kammer mit Port als Rohr
  final lrc = rohr || belegt || zu && port ? _z(C, 'Lrc') : 0.0;
  final ang = double.tryParse((A['Ang'] ?? '2.0 x Pi').split('x').first.trim()) ?? (throw Fehler(meldung('Abstrahlwinkel "{0}" wird nicht gelesen', [A['Ang']])));
  if (port && cfg != 'Nd') throw Fehler(meldung('Einen Port der Rueckkammer (Ap, Lpt) gibt es hier nur beim Bassreflex und beim Horn mit Treiber am Hals'));
  if (vtc > 0 && !(const ['Nd', 'CH', 'CH1'].contains(cfg) && ss.isNotEmpty)) throw Fehler(meldung('Vorkammer Vtc wird nur beim Horn mit Treiber am Hals gelesen'));
  final String typ;
  final Json b;
  if (_familie[cfg] case final t?) {
    typ = t;
    final h = teil('HORN');
    const ql = 7;
    if ((_z(A, 'QL', 7) - 7).abs() > .005) hin.add(meldung('QL ist als 7 gelesen: Damit rechnet Hornresp Bandpaesse immer, egal was in der Datei steht.'));
    if (!h.containsKey('Vc1')) throw Fehler(meldung('Die Datei nennt den Aufbau "{0}", enthaelt aber keine Kammerwerte (Vc1 ...)', [cfg]));
    b = typ == 'bp'
        ? {'vf': _z(h, 'Vc1'), 'vr': _z(h, 'Vc2'), 'np': 1, 'd': m.sqrt(4 * _z(h, 'Ap1') / m.pi), 'lp': _z(h, 'Lp1'), 'ek': .6133, 'ql': ql}
        : {for (final k in typen[typ]!.felder.keys) k: k == 'ql' ? ql : _z(h, '${const {'v': 'Vc', 'a': 'Ap', 'l': 'Lp'}[k[0]]}${k[1]}')};
    if (const ['bpa', 'bpc', 'abc'].contains(typ)) {
      hin.add(meldung('Bei diesem Aufbau rechnet Hornresp selbst widerspruechlich: Pegel und Hub passen dort nicht zu seiner eigenen Impedanz. Dieses Programm weicht deshalb ab.'));
    }
  } else if (sp != null && cfg == 'Nd' && _z(C, sp) > 0) {
    if (ss.isNotEmpty || vrc <= 0) throw Fehler(meldung('Passivmembran wird nur im Gehaeuse ohne Horn gelesen'));
    typ = 'pm';
    b = {'vb': vrc, 'np': int.parse(sp[2]), 'sp': _z(C, sp), 'mmp': _z(C, 'Mmp'), 'mz': _z(teil('PASSIVE'), 'Added Mass'), 'cmp': _z(C, 'Cmp') * 1e3, 'rmp': _z(C, 'Rmp')};
  } else if (cfg.startsWith('CH')) {
    if (ss.isEmpty || horn2 == null) throw Fehler(meldung('Compound Horn ohne vollstaendige Hoerner wird nicht gelesen'));
    if (lrc != 0) throw Fehler(meldung('Compound Horn: Kammer hinten nur als reines Volumen (rear_chamber "volume")'));
    typ = 'ch';
    b = {'tap': cfg == 'CH1' ? 1 : 0, 'vtc': vtc, 'vrc': vrc, ...horn2, if (vtc > 0 && _z(C, 'Ap1') > 0) 'ap': _z(C, 'Ap1'), if (vtc > 0 && _z(C, 'Ap1') > 0) 'lp': _z(C, 'Lp')};
  } else if (ss.isEmpty) {
    if (vrc <= 0 || cfg != 'Nd') throw Fehler(meldung('Ohne Horn und ohne Rueckkammer (Schallwand) wird noch nicht gelesen'));
    typ = port ? 'br' : 'closed';
    if (port) {
      // innere Endkorrektur wie Hornresp: 0,1952 pi r, auf den Raumwinkel umgerechnet. Guete QL steckt im Feld Cir
      final cir = _z(A, 'Cir', -170), ql = cir <= -300.5 ? 0.0 : rund((-cir - 100) / 10, 2)!;
      if (!(ql >= 0 && ql <= 20)) throw Fehler(meldung('Hornresp-Datei: Guete QL nicht lesbar'));
      b = {
        'vb': vrc, 'np': 1, 'd': m.sqrt(4 * _z(C, 'Ap') / m.pi), 'lp': _z(C, 'Lpt'), 'ql': ql, //
        'ek': _z(S, 'End Correction Flag', 1) != 0 ? rund(.1952 * m.pi * m.sqrt(2 / ang), 6) : 0,
      };
    } else {
      b = {'vb': vrc};
    }
  } else if (cfg == 'Nd') {
    typ = 'horn';
    b = {'vrc': vrc, 'lrc': lrc, 'vtc': vtc};
  } else if (cfg.startsWith('OD')) {
    typ = 'od';
    b = {'vrc': vrc, 'lrc': lrc, 'tap': const {'OD': 1, 'OD1': 2, 'OD2': 3}[cfg]};
  } else if (cfg.startsWith('TH')) {
    if (vrc > 0) throw Fehler(meldung('Tapped Horn mit Kammer wird noch nicht gelesen'));
    typ = 'th';
    b = {'tap1': 1, 'tap2': cfg == 'TH1' || ss.length == 3 ? 2 : 3};
  } else {
    final w = R['CHAMBER']!.take(6).toList(), k = [for (final x in w) x.$1];
    final f = [for (final i in const [1, 3, 5]) const ['Con', 'Exp', 'Par'].indexOf(k.elementAtOrNull(i) ?? '')];
    if (k.length != 6 || k[0] != 'S6' || k[2] != 'S8' || k[4] != 'S9' || f.contains(-1) || f[0] != f[1]) {
      throw Fehler(meldung('Diese Paraflex-Variante (Form der Abschnitte 5 bis 7) wird noch nicht gelesen'));
    }
    typ = 'ph';
    b = {for (final (i, n) in const ['s6', 'l5', 's8', 'l6', 's9', 'l7'].indexed) n: _z({n: w[i].$2}, n), 'art': int.parse(cfg[2]), 'f6': f[1], 'f7': f[2]};
  }
  if (ss.isNotEmpty) b.addAll({'a0': a0, 'segs': ss});
  if (zu && (typ == 'horn' || typ == 'od')) b['zu'] = 1;
  if (port && typ == 'horn') b.addAll({'pa': _z(C, 'Ap'), 'pl': _z(C, 'Lpt'), 'pq': 0});
  if (belegt) {
    if (!const ['closed', 'horn', 'od'].contains(typ)) throw Fehler(meldung('Eine Rueckkammer mit Daemmstoff (Fr, Tal) wird bei dieser Bauform noch nicht gelesen'));
    b.addAll({'fr': _z(C, 'Fr'), 'tal': _z(C, 'Tal'), 'lrc': lrc});
    hin.add(meldung('Die belegte Rueckwand rechnet dieses Programm als echte Daemmstoffschicht, Hornresp nur grob und nur ohne "Masked". Oberhalb von 100 Hz koennen die Kurven abweichen.'));
  }
  if (ss.any((s) => s.containsKey('fr'))) {
    hin.add(meldung('Daemmstoff in Hornabschnitten uebernommen. Hornresp selbst rechnet ihn nur im Loudspeaker Wizard mit eingeschalteter Fuellung.'));
  }
  double oder(double x, double sonst) => x == 0 ? sonst : x;
  final semi = _z(S, 'Semi-Inductance Model Flag') != 0, daempf = _z(S, 'Damping Model Flag') != 0, V = teil('ADVANCED'), T2 = semi ? V : T;
  final drv = {
    'label': 'Treiber aus Hornresp-Datei', 're': _z(T2, semi ? "Re'" : 'Re'), 'le': _z(T2, 'Le'), 'bl': _z(T, 'Bl'), 'mmd': _z(T, 'Mmd'), 'cms': _z(T, 'Cms') * 1e3, //
    'rms': _z(daempf ? V : T, 'Rms'), 'sd': _z(T, 'Sd'), 'xmax': oder(_z(X, 'Xmax'), 5), 'pe': oder(_z(X, 'Pmax'), 100), 'n': int.parse(anzahl[1]!),
    'wiring': anzahl[2] == 'S' ? 'seriell' : 'parallel',
    if (semi) ...{'leb': _z(V, 'Leb'), 'ke': _z(V, 'Ke'), 'rss': _z(V, 'Rss')},
    if (daempf) 'ams': _z(V, 'Ams') * 1e3,
    if (_z(S, 'Lossy Inductance Model Flag') != 0) 'vl': 1,
  };
  final d = neu(name ?? teil('')['Comment'] ?? dateiname, typ, drv, {
    'ang': ang, 'u': oder(_z(A, 'Eg'), 2.83), 'rg': _z(A, 'Rg'), 'c': hornrespC, 'rho': hornrespRho, 'umax': oder(_z(X, 'Vamp'), 60), //
    if (endstufe) ...{'pamp': _z(X, 'Pamp'), 'iamp': _z(X, 'Iamp'), 'wirk': 1},
  });
  (d[typ] as Json).addAll(b);
  if (_z(C, 'Acoustic Path Length') case final x when x != 0) d['env']['abst'] = x.abs();
  _leseFilter(teil('ACTIVE'), teil('EQUALISER'), teil('PASSIVE'), teil('OTHER'), R['LE'] ?? const [], d['env'], hin);
  final out = pruefe(d);
  if (vrc > 0 && !belegt && !(zu && port) && (typ == 'horn' || typ == 'od')) {
    hin.add(meldung('Rueckkammer als {0} gelesen. Die Hornresp-Datei sagt nicht, welche Einstellung (masked/unmasked) aktiv war.', [rohr ? meldung('rohr') : meldung('volumen')]));
  }
  for (final k in ['Xmax', 'Pmax', 'Vamp']) if (_z(X, k) == 0) hin.add(meldung('{0} fehlt in der Datei, Standardwert genommen. Maximalpegel nicht belastbar.', [k]));
  if (!endstufe) hin.add(meldung('Verstaerkergrenzen Pamp und Iamp aus der Datei werden nicht uebernommen.'));
  return (entwurf: out, hinweise: hin);
}

const _filterArt = ['bu', 'lr', 'be', 'q', 'q'], _filterFeld = {'bu': 'Butterworth', 'lr': 'Linkwitz-Riley', 'be': 'Bessel'};
const _eqArt = {'glocke': -11, 'tief': -12, 'hoch': -13};

/// Aktive Filter, Equalizer und passive Weiche nach [env]. Bedeutung der Felder an Exporten abgelesen: Filter Type 1 = aus, 2 = aktiv, 3 = Weiche.
void _leseFilter(Map<String, String> A, Map<String, String> E, Map<String, String> P, Map<String, String> O, List<_Feld> lc, Json env, List<String> hin) {
  double z(Map<String, String> o, String k, [double sonst = 0]) => (o[k] ?? '').isEmpty ? sonst : _z(o, k);
  final art = z(O, 'Filter Type', 1).round(), aktiv = art == 2, F = neuerFilter()..['an'] = aktiv ? 1 : 0;
  final ali = z(A, 'Active Filter Alignment', 1).round().clamp(1, 5), schalter = z(A, 'Active Filter On / Off Switch', 1) == 3;
  var da = false;
  for (final (k, w) in const [('hp', 'High'), ('lp', 'Low')]) {
    var f = z(A, '$w Pass Frequency');
    if (!(f > 0)) continue;
    da = true;
    if (aktiv && !schalter) continue;
    final a = _filterArt[ali - 1], n = a == 'q' ? (ali == 5 ? 4 : 2) : z(A, '${_filterFeld[a]} $w Pass Order', 2).round();
    if (!filterArten[a]!.$2.contains(n)) {
      hin.add(meldung('Den {0} aus der Datei gibt es hier nicht, er fehlt im Entwurf.', [k == 'hp' ? meldung('Hochpass') : meldung('Tiefpass')]));
      continue;
    }
    if (a == 'be') f = rund(k == 'lp' ? f * besselFaktor(n) : f / besselFaktor(n), 4)!;
    F[k] = {'f': f, 'art': a, 'n': n, 'q': a == 'q' ? z(A, '${n == 4 ? '4th' : '2nd'} Order $w Pass Q', .5) : .71};
  }
  if (da && aktiv && !schalter) hin.add(meldung('Hoch- und Tiefpass sind in der Datei ausgeschaltet und nicht uebernommen.'));
  for (var i = 1; i <= 6; i++) {
    final t = z(E, 'Band $i Type', -1), f = z(E, 'Band $i Frequency'), g = z(E, 'Band $i Gain'), q = z(E, 'Band $i Q Factor', 1);
    final name = _eqArt.entries.where((e) => e.value == t).firstOrNull?.key;
    if (f > 0 && g != 0 && name != null) (F['eq'] as List).add({'art': name, 'f': f, 'g': g, 'q': q == 0 ? .01 : q});
  }
  if (filterWirkt(F)) {
    env['filter'] = F;
    if (!aktiv) hin.add(meldung('Die aktiven Filter sind in der Datei ausgeschaltet, hier auch.'));
  }
  final teile = [
    for (var i = 1; i <= 4; i++)
      {'wo': i.isOdd ? 's' : 'p', 'innen': P['Series / Parallel $i'] == 'P' ? 'p' : 'r', 'r': z(P, 'Passive R$i'), 'l': z(P, 'Passive L$i'), 'c': z(P, 'Passive C$i')},
  ].where((e) => ['r', 'l', 'c'].any((k) => (e[k] as double) > 0)).toList();
  if (teile.isNotEmpty) art == 3 ? env['passiv'] = teile : hin.add(meldung('Die passive Weiche ist in der Datei ausgeschaltet und nicht uebernommen.'));
  if (lc.any((x) => (double.tryParse(x.$2) ?? 0) != 0)) hin.add(meldung('Die Weiche nach Le Cleac\'h ist nicht uebernommen. Trag ihre Bauteile als env.passiv ein.'));
}

/// Zahl ohne ueberfluessige Nullen, hoechstens [n] Stellen.
String _kurz(num v, int n) {
  final x = double.parse(v.toStringAsFixed(n));
  return x == x.truncateToDouble() ? x.toStringAsFixed(0) : '$x';
}

typedef _Abschnitt = (String, List<(String, Object)?>);

/// Filterabschnitte der Datei, dazu Filter Type und Filter Type Index.
(List<_Abschnitt>, int, int) _schreibeFilter(Map E, void Function(String) note) {
  final F = E['filter'] as Map?, an = filterAus(F) != null, P = [for (final p in (E['passiv'] ?? const []) as List) if (zahl(p, 'r') > 0 || zahl(p, 'l') > 0 || zahl(p, 'c') > 0) p as Map];
  final f = {'hp': '0', 'lp': '0'}, steil = {'hp': 1, 'lp': 1}, bu = [1, 1], lr = [2, 2], be = [1, 1], q2 = ['0.5', '0.5'], q4 = ['0.5', '0.5'], eq = <List<Object>>[];
  var ali = 1, schalter = 1, typ = 1, idx = 0;
  var S = List.filled(4, 'S'), T = List.generate(4, (_) => [0.0, 0.0, 0.0]);
  void ganzeHz(double x) {
    if ((x - x.roundToDouble()).abs() > .05) note(meldung('Hornresp nimmt Filterfrequenzen nur in ganzen Hertz.'));
  }

  if (an) {
    int gruppe(String k) => F![k]['art'] == 'q' ? (F[k]['n'] > 2 ? 5 : 4) : _filterArt.indexOf(F[k]['art']) + 1;
    var drin = [for (final k in ['hp', 'lp']) if (zahl(F![k], 'f') > 0) k];
    if (drin.length == 2 && gruppe('hp') != gruppe('lp')) {
      drin = ['hp'];
      note(meldung('Hornresp nimmt fuer Hoch- und Tiefpass nur dieselbe Filterart, der Tiefpass fehlt in der Datei.'));
    }
    for (final k in drin) {
      final p = F![k] as Map, n = (p['n'] as num).toInt(), i = k == 'hp' ? 0 : 1, art = p['art'];
      var x = zahl(p, 'f');
      if (art == 'be') x = k == 'lp' ? x / besselFaktor(n) : x * besselFaktor(n);
      ali = gruppe(k);
      schalter = 3;
      f[k] = _kurz(x, 0);
      ganzeHz(x);
      steil[k] = n;
      if (art == 'q') {
        (n > 2 ? q4 : q2)[i] = _n2(zahl(p, 'q'));
      } else {
        (art == 'bu' ? bu : art == 'lr' ? lr : be)[i] = n;
      }
    }
    final B = [for (final b in F!['eq'] as List) if (zahl(b, 'g') != 0) b as Map];
    if (B.length > 6) note(meldung('Hornresp hat 6 Equalizer-Baender, die uebrigen fehlen.'));
    for (final b in B.take(6)) {
      eq.add([_kurz(zahl(b, 'f'), 0), _n2(zahl(b, 'q')), zahl(b, 'g').toStringAsFixed(1), _eqArt[b['art']]!]);
      ganzeHz(zahl(b, 'f'));
    }
    if (zahl(F['lt'], 'an') > 0) note(meldung('Die Linkwitz-Transformation ist nicht enthalten.'));
    if (zahl(F, 'gain') != 0) note(meldung('Die Verstaerkung des Filters ist nicht enthalten.'));
    if (drin.isNotEmpty || eq.isNotEmpty) {
      typ = 2;
      idx = drin.isNotEmpty ? 0 : 1;
    }
    if (P.isNotEmpty) note(meldung('Hornresp rechnet entweder mit aktiven Filtern oder mit der Weiche. Die Weiche fehlt in der Datei.'));
  } else if (P.isNotEmpty) {
    // vier Gruppen, abwechselnd in Reihe und parallel zur Box
    var i = -1;
    for (final p in P) {
      do {
        i++;
      } while (i % 2 != (p['wo'] == 'p' ? 1 : 0));
      if (i > 3) break;
      S[i] = p['innen'] == 'p' ? 'P' : 'S';
      T[i] = [zahl(p, 'r'), zahl(p, 'c'), zahl(p, 'l')];
    }
    if (i <= 3) {
      typ = 3;
      idx = 2;
      if (T.any((t) => t.any((v) => (v * 10 - (v * 10).roundToDouble()).abs() > 1e-6))) note(meldung('Hornresp nimmt die Werte der Weiche nur mit einer Nachkommastelle.'));
    } else {
      S = List.filled(4, 'S');
      note(meldung('Die Weiche ist nicht enthalten, Hornresp nimmt hoechstens vier Gruppen, abwechselnd in Reihe und parallel.'));
    }
  }
  while (eq.length < 6) eq.add(['0', '0.01', '0.0', -1]);
  final reihe = [for (var i = 0; i < 4; i++) ('Series / Parallel ${i + 1}', S[i])];
  return (
    [
      ('ACTIVE BAND PASS FILTER PARAMETER VALUES', [
        ('High Pass Frequency', f['hp']!), ('High Pass Slope', steil['hp']!), ('Low Pass Frequency', f['lp']!), ('Low Pass Slope', steil['lp']!), null, //
        ('Butterworth High Pass Order', bu[0]), ('Butterworth Low Pass Order', bu[1]), ('Linkwitz-Riley High Pass Order', lr[0]), ('Linkwitz-Riley Low Pass Order', lr[1]),
        ('Bessel High Pass Order', be[0]), ('Bessel Low Pass Order', be[1]), null, ('2nd Order High Pass Q', q2[0]), ('2nd Order Low Pass Q', q2[1]), ('4th Order High Pass Q', q4[0]),
        ('4th Order Low Pass Q', q4[1]), null, ('Active Filter Alignment', ali), ('Active Filter On / Off Switch', schalter),
      ]),
      if (typ == 3) ...[
        ('PASSIVE FILTER PARAMETER VALUES', [
          ...reihe, null, //
          for (final (i, t) in T.indexed) ...[('Passive R${i + 1}', _kurz(t[0], 1)), ('Passive C${i + 1}', _kurz(t[1], 1)), ('Passive L${i + 1}', _kurz(t[2], 1))],
        ]),
        ("LE CLEAC'H PASSIVE FILTER PARAMETER VALUES", [for (final k in ['R1', 'C1', 'C2', 'L1', 'R2', 'C3', 'R3', 'C4', 'L2', 'R4', 'C5', 'L3']) ("Le Cleac'h $k", '0.0')]),
      ] else ...[
        ('PASSIVE FILTER PARAMETER VALUES', reihe),
        ('EQUALISER FILTER PARAMETER VALUES', [
          for (final (i, b) in eq.indexed) ...[('Band ${i + 1} Frequency', b[0]), ('Band ${i + 1} Q Factor', b[1]), ('Band ${i + 1} Gain', b[2]), ('Band ${i + 1} Type', b[3])],
        ]),
      ],
    ],
    typ,
    idx,
  );
}

String _n2(num v) => v.toStringAsFixed(2);
String _sci(double v) => v.toStringAsExponential(2).toUpperCase().replaceFirstMapped(RegExp(r'E([+-])(\d)$'), (t) => 'E${t[1]}0${t[2]}');

/// Formfrequenz (Hz) eines Exponential- oder Hyperbelabschnitts: darunter kommt kaum Schall durch. null bei anderen Formen.
double? grenzfrequenz(double s1, double s2, double cm, String form, {double t = hypT, double c = 343}) {
  final g = m.sqrt(m.max(s2 / s1, s1 / s2));
  final u = switch (form) { 'exp' => m.log(g), 'hyp' => m.log((g + m.sqrt(m.max(g * g - 1 + t * t, 0))) / (1 + t)), _ => 0.0 };
  return u == 0 ? null : u / (cm / 100) * c / (2 * m.pi);
}

/// Geprueften Entwurf als Hornresp-Datei schreiben. Fehler, wenn es den Aufbau dort nicht gibt. Hinweise nennen, was fehlt.
({String text, List<String> hinweise}) schreibeHornresp(Json d) {
  final t = d['type'] as String, b = d[t] as Json, D = ersatztreiber(d['drv']), E = d['env'] as Map, note = <String>[];
  double w(String k) => zahl(b, k);
  Never stop(String x) => throw Fehler(x);
  final fam = {for (final e in _familie.entries) e.value: e.key};
  final n = zahl(D, 'n').toInt(), seriell = D['wiring'] == 'seriell', ang = raumwinkel(d);
  if (t == 'pf') stop(meldung('Die vereinfachte Paraflex gibt es in Hornresp nicht. Nimm dafuer die Bauform ph (PH1 bis PH4).'));
  if (n > 9) stop(meldung('Hornresp nimmt hoechstens 9 Treiber.'));
  List<Json> kette(String li, String an) {
    final out = <Json>[];
    num a = b[an] ?? 0;
    for (final s in (b[li] ?? const []) as List) {
      if (s['form'] == 'tra' || s['form'] == 'os') stop(meldung('Traktrix und OS-Waveguide lassen sich nicht in eine Hornresp-Datei schreiben. Nimm dafuer eine andere Form.'));
      out.add({...s as Json, 'a': s['von'] ?? a});
      a = s['s'];
    }
    return out;
  }

  final seg = kette('segs', 'a0'), seg2 = kette('segs2', 'a5'), hoechstens = t == 'ch' ? 3 : 4;
  if (seg.length > hoechstens) stop(meldung('Hornresp nimmt hier hoechstens {0} Abschnitte, dieser Entwurf hat {1}.', [hoechstens, seg.length]));
  if (seg2.length > 1) stop(meldung('Hornresp nimmt beim hinteren Horn nur einen Abschnitt.'));
  final hyp = [for (final s in [...seg, ...seg2]) if (s['form'] == 'hyp') zahl(s, 't', hypT)];
  if (hyp.isNotEmpty && (seg.length > 1 || t == 'ch')) stop(meldung('Hornresp nimmt die Hyperbelform nur fuer ein Horn aus einem einzigen Abschnitt.'));
  final tap = w('tap').toInt();
  String tapped() {
    if (w('tap1') != 1) stop(meldung('In Hornresp sitzt der Treiber beim Tapped Horn vorn immer nach Abschnitt 1.'));
    return switch ((w('tap2').toInt(), seg.length)) {
      (2, 3) || (3, 4) => 'TH',
      (2, 4) => 'TH1',
      _ => stop(meldung('Diese Aufteilung kennt Hornresp nicht. Noetig sind 3 oder 4 Abschnitte, der Treiber hinten vor dem letzten.')),
    };
  }

  final cfg = fam[t] ??
      switch (t) {
        'od' => const ['', 'OD', 'OD1', 'OD2'][tap],
        'th' => tapped(),
        'ph' => 'PH${b['art']}',
        'ch' => tap > 1 ? stop(meldung('Hornresp kennt den Treiber beim Compound Horn nur am Hals oder nach Abschnitt 1.')) : (tap == 1 ? 'CH1' : 'CH'),
        _ => 'Nd',
      };
  double drv(String k) => zahl(D, k);
  var W = {for (final k in ['re', 'le', 'leb', 'ke', 'rss', 'bl', 'mmd', 'cms', 'rms', 'ams', 'sd', 'pe', 'xmax']) k: drv(k)};
  if (cfg != 'Nd' && n > 1) {
    note.add(meldung('Mehrere Treiber sind als ein gleichwertiger Treiber eingetragen.'));
    final el = seriell ? n.toDouble() : 1 / n;
    W = {
      ...W, for (final k in ['re', 'le', 'leb', 'ke', 'rss']) k: drv(k) * el, 'bl': drv('bl') * (seriell ? n : 1), //
      for (final k in ['mmd', 'rms', 'sd', 'pe']) k: drv(k) * n, 'cms': drv('cms') / n, 'ams': drv('ams') / n,
    };
  }
  final z = <String>['ID = 55.30', ''];
  void sek(String h, List<(String, Object)?> l) => z.addAll(['|$h:', '', for (final e in l) e == null ? '' : '${e.$1} = ${e.$2}', '']);
  List<(String, Object)> leer(int k, [String? s1, String? s2]) => [(s1 ?? 'S$k', '0.00'), (s2 ?? 'S${k + 1}', '0.00'), ('L$k${k + 1}', '0.00'), ('F$k${k + 1}', '0.00')];
  List<(String, Object)> ein(int k, Json? s) => s == null
      ? leer(k)
      : [('S$k', _n2(s['a'])), ('S${k + 1}', _n2(s['s'])), (const {'con': 'Con', 'exp': 'Exp', 'hyp': 'Hyp', 'par': 'Par'}[s['form']]!, _n2(s['l'])), ('F$k${k + 1}', '0.00')];
  double quer(double v, [double l = 0]) => l > 0 ? l : m.pow(v * 1000, 1 / 3).toDouble();
  final schicht = w('fr') > 0 && w('tal') > 0;
  void ohneDaemmung([bool port = false]) {
    if (w('fill') > 0 || w('fr') > 0 && (port || !schicht)) note.add(meldung('Daemmung der Kammer ist nicht enthalten.'));
  }

  List<(String, Object)> kam(int i, double v, [double? ap, double? lp]) =>
      [('Vc$i', _n2(v)), ('Lc$i', '1.00'), if (ap == null) ...[('L23', '0.00'), ('F23', '0.00')] else ...[('Ap$i', _n2(ap)), ('Lp$i', _n2(lp!))]];
  final flaeche = portflaeche(b), H = <(String, Object)>[], K = <(String, Object)>[];
  final vtc = [('Vtc', _n2(w('vtc') * 1000)), ('Atc', _n2(w('vtc') > 0 ? (w('atc') > 0 ? w('atc') : drv('sd') * n) : 0))];
  void portHinweis(double ek) {
    if (portEckig(b)) note.add(meldung('Hornresp kennt nur die Portflaeche. Breite und Hoehe stehen nicht in der Datei.'));
    if (w('np') > 1) note.add(meldung('Die Ports sind zu einem gleich grossen zusammengefasst.'));
    if ((w('ek') - ek).abs() > .01) note.add(meldung('Hornresp rechnet mit seiner eigenen Endkorrektur des Ports.'));
  }

  List<(String, Object)> belag() {
    if (schicht) note.add(meldung('Die belegte Rueckwand rechnet Hornresp nur grob und nur ohne "Masked".'));
    return [('Fr', _n2(schicht ? w('fr') : 0)), ('Tal', _n2(schicht ? w('tal') : 0))];
  }

  String? cir;
  if (fam.containsKey(t)) {
    if (t == 'bp') {
      portHinweis(.6133);
      ohneDaemmung();
      H.addAll([...kam(1, w('vf'), flaeche, w('lp')), ...kam(2, w('vr')), ...leer(3, 'S3', 'Lo1'), ...leer(4, 'S4', 'Lo2')]);
    } else {
      H.addAll([...kam(1, w('v1'), w('a1'), w('l1')), ...b.containsKey('a2') ? kam(2, w('v2'), w('a2'), w('l2')) : kam(2, w('v2'))]);
      if (b.containsKey('v3')) {
        H.addAll([...kam(3, w('v3'), w('a3'), w('l3')), ...leer(4)]);
      } else if (b.containsKey('a3')) {
        H.addAll([('S3', '0.00'), ('S4', '0.00'), ('Ap3', _n2(w('a3'))), ('Lp3', _n2(w('l3'))), ...leer(4)]);
      } else {
        H.addAll(t == 'dbr' ? [...leer(3), ...leer(4)] : [...leer(3, 'S3', 'Lo1'), ...leer(4, 'S4', 'Lo2')]);
      }
    }
    K.addAll([('Vrc', '0.00'), ('Lrc', '0.00'), ('Fr', '0.00'), ('Tal', '0.00'), ('Vtc', '0.00'), ('Atc', '0.00')]);
  } else {
    for (var i = 1; i <= hoechstens; i++) H.addAll(ein(i, seg.elementAtOrNull(i - 1)));
    if (t == 'ch') H.addAll(ein(5, seg2.first));
    if (hyp.isNotEmpty) {
      final s = seg.first, f = grenzfrequenz(zahl(s, 'a'), zahl(s, 's'), zahl(s, 'l'), 'hyp', t: hyp.first, c: hornrespC) ?? 0;
      H[3] = (H[3].$1, _n2(f));
      H[7] = ('T', _n2(hyp.first));
      H[11] = ('AT', _n2(m.atan(m.sqrt(zahl(s, 'a') / m.pi) * f * 2 * m.pi / (hornrespC * 100) * hyp.first) * 180 / m.pi));
    }
    switch (t) {
      case 'closed' || 'br':
        K.addAll([('Vrc', _n2(w('vb'))), ('Lrc', _n2(quer(w('vb'), w('lrc'))))]);
        ohneDaemmung();
        if (t == 'br') {
          K.addAll([('Ap', _n2(flaeche)), ('Lpt', _n2(w('lp')))]);
          portHinweis(.1952 * m.pi * m.sqrt(2 / ang));
          cir = _n2(w('ql') > 0 && w('ql') <= 20 ? -100 - 10 * w('ql') : -301);
        } else {
          K.addAll(belag());
        }
        K.addAll(vtc);
      case 'pm':
        K.addAll([('Vrc', _n2(w('vb'))), ('Lrc', _n2(quer(w('vb')))), ('Sp${b['np']}', _n2(w('sp'))), ('Cmp', _sci(w('cmp') / 1e3)), ('Mmp', _n2(w('mmp'))), ('Rmp', _n2(w('rmp')))]);
        ohneDaemmung();
      case 'ch':
        final k = w('vtc') > 0 && w('ap') > 0;
        K.addAll([('Vrc', _n2(w('vrc'))), ('Lrc', _n2(w('vrc') > 0 ? quer(w('vrc')) : 0)), ('Ap1', _n2(k ? w('ap') : 0)), ('Lp', _n2(k ? w('lp') : 0)), ...vtc]);
      case 'ph':
        if (w('fr5') > 0 || w('fr6') > 0 || w('fr7') > 0) note.add(meldung('Der Daemmstoff in den Abschnitten 5 bis 7 fehlt in der Datei. Hornresp kann ihn nur im Loudspeaker Wizard einstellen, nicht speichern.'));
        final f6 = const ['Con', 'Exp', 'Par'][w('f6').toInt()], f7 = const ['Con', 'Exp', 'Par'][w('f7').toInt()];
        K.addAll([('S6', _n2(w('s6'))), (f6, _n2(w('l5'))), ('S8', _n2(w('s8'))), (f6, _n2(w('l6'))), ('S9', _n2(w('s9'))), (f7, _n2(w('l7')))]);
      default:
        final v = rueckOffen(b) ? 0.0 : w('vrc'), port = v > 0 && w('pa') > 0;
        if (v == 0 && w('vrc') > 0) note.add(meldung('Die Rueckkammer fehlt in der Datei, bei geschlossener Muendung strahlt die Rueckseite frei.'));
        K.addAll([('Vrc', _n2(v)), ('Lrc', _n2(v > 0 ? quer(v, w('lrc')) : 0))]);
        if (port) {
          K.addAll([('Ap', _n2(w('pa'))), ('Lpt', _n2(zahl(b, 'pl', 20)))]);
          cir = '-301.00';
          if (w('pq') > 0) note.add(meldung('Hornresp rechnet das Horn mit Port ohne Undichtigkeit.'));
        } else {
          K.addAll(v > 0 ? belag() : const [('Fr', '0.00'), ('Tal', '0.00')]);
        }
        K.addAll(vtc);
        if (v > 0) ohneDaemmung(port);
    }
  }
  final (filter, filterTyp, filterIndex) = _schreibeFilter(E, (x) {
    if (!note.contains(x)) note.add(x);
  });
  if (zahl(E, 'raumf') > 0) note.add(meldung('Der Raum ist nicht enthalten.'));
  if (zahl(E, 'weg') != 0) note.add(meldung('Der Mehrweg der Oeffnungen zum Hoerer (weg) ist nicht enthalten.'));
  if ((zahl(E, 'c') - hornrespC).abs() > .05) note.add(meldung('Hornresp rechnet ab Werk mit 344 m/s.'));
  if (fam.containsKey(t) && (w('ql') - 7).abs() > .005) note.add(meldung('Hornresp rechnet Bandpaesse immer mit der Undichtigkeit QL 7, das glaettet schmale Spitzen.'));
  if (t == 'br' && w('ql') > 20) note.add(meldung('QL ueber 20 kennt die Datei nicht, geschrieben ist eine dichte Box.'));
  if (zahl(E, 'boxen', 1) > 1) note.add(meldung('Mehrere Boxen sind ueber den Raumwinkel eingerechnet.'));
  if ([...seg, ...seg2].any((s) => zahl(s, 'fr') > 0 && zahl(s, 'fa', 100) < 0)) note.add(meldung('Pruefe die Fuellung, der negative Anteil heisst vom Ende her.'));
  const um = {'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'Ä': 'Ae', 'Ö': 'Oe', 'Ü': 'Ue', 'ß': 'ss'};
  z.addAll(['Comment = ${kuerze((d['name'] as String).replaceAllMapped(RegExp(r'[^\x20-\x7e]'), (x) => um[x[0]] ?? ' '), 45)}', '']);
  final fta = cfg.startsWith('OD') || cfg.startsWith('PH') || cfg.startsWith('CH');
  sek('RADIATION, SOURCE AND MOUTH PARAMETER VALUES', [
    ('Ang', '${ang < 1 && ang != .5 ? ang.toStringAsFixed(2) : ang.toStringAsFixed(1)} x Pi'), ('Eg', _n2(zahl(E, 'u'))), ('Rg', _n2(zahl(E, 'rg'))), //
    fam.containsKey(t) ? ('QL', '7.00') : (fta ? 'Fta' : 'Cir', fta ? '0.00' : cir ?? '1.00'),
  ]);
  sek('HORN PARAMETER VALUES', H);
  final nd = cfg == 'Nd' && n > 1 ? '$n${seriell ? 'S' : 'P'}' : '1', semi = W['leb']! > 0 || W['ke']! > 0 || W['rss']! > 0, fdd = W['ams']! > 0;
  sek('TRADITIONAL DRIVER PARAMETER VALUES', [
    ('Sd', _n2(W['sd']!)), ('Bl', _n2(W['bl']!)), ('Cms', _sci(W['cms']! / 1e3)), ('Rms', _n2(W['rms']!)), ('Mmd', _n2(W['mmd']!)), ('Le', _n2(W['le']!)), ('Re', _n2(W['re']!)), //
    (cfg, cfg.startsWith('OD') || cfg.startsWith('TH') ? cfg : nd),
  ]);
  String wenn(bool an, String s) => an ? s : '0.00';
  sek('ADVANCED DRIVER PARAMETER VALUES FOR SEMI-INDUCTANCE MODEL', [
    ("Re'", wenn(semi, _n2(W['re']!))), ('Leb', wenn(semi, W['leb']!.toStringAsFixed(3))), ('Le', wenn(semi, _n2(W['le']!))), //
    ('Ke', wenn(semi, W['ke']!.toStringAsFixed(4))), ('Rss', wenn(semi, _n2(W['rss']!))),
  ]);
  sek('ADVANCED DRIVER PARAMETER VALUES FOR FREQUENCY-DEPENDENT DAMPING MODEL', [('Rms', wenn(fdd, _n2(W['rms']!))), ('Ams', wenn(fdd, _sci(W['ams']! / 1e3)))]);
  sek('PASSIVE RADIATOR PARAMETER VALUE', [('Added Mass', _n2(w('mz')))]);
  sek('CHAMBER PARAMETER VALUES', [...K, null, ('Acoustic Path Length', zahl(E, 'abst').toStringAsFixed(1))]);
  final umax = zahl(E, 'umax'), pamp = zahl(E, 'pamp'), iamp = zahl(E, 'iamp');
  sek('MAXIMUM SPL PARAMETER VALUES', [
    ('Pamp', (pamp > 0 ? pamp : m.min(99999, umax * umax / 4)).round()), ('Vamp', umax.round()), ('Iamp', (iamp > 0 ? iamp : m.min(999, umax / 2)).round()), //
    ('Pmax', W['pe']!.round()), ('Xmax', W['xmax']!.toStringAsFixed(1)), null, ('Maximum SPL Setting', 3),
  ]);
  final alle = [for (var i = 0; i < hoechstens; i++) seg.elementAtOrNull(i), if (t == 'ch') seg2.first];
  sek('ABSORBENT FILLING MATERIAL PARAMETER VALUES', [
    for (final (i, s) in alle.indexed) ('Fr${i + 1}', _n2(s == null ? 0 : zahl(s, 'fr'))), null, //
    for (final (i, s) in alle.indexed) ('Tal${i + 1}', (s == null || zahl(s, 'fr') == 0 ? 100 : zahl(s, 'fa', 100)).round()),
  ]);
  for (final (h, l) in filter) sek(h, l);
  sek('STATUS FLAGS', [
    ('Auto Path Flag', 0), ('Lossy Inductance Model Flag', drv('vl') > 0 && drv('le') > 0 && !semi ? 1 : 0), ('Semi-Inductance Model Flag', semi ? 1 : 0), ('Damping Model Flag', fdd ? 1 : 0), ('Closed Mouth Flag', w('zu').toInt()), //
    ('Continuous Flag', seg.any((s) => s.containsKey('von')) ? 0 : 1), ('End Correction Flag', 1),
  ]);
  sek('OTHER SETTINGS', [('Filter Type Index', filterIndex), ('Filter Input Index', 0), ('Filter Output Index', filterTyp == 3 ? 1 : 0), null, ('Filter Type', filterTyp), null, ('MEH Configuration', 0), ('ME Amplifier Polarity Value', 1)]);
  z.removeLast();
  return (text: '${z.join('\r\n')}\r\n', hinweise: note);
}
