/// Die Befehle selbst. Eingang ist immer [ausfuehren], fuer Kommandozeile, MCP-Server und spaeter die App.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as m;
import 'dart:typed_data';

import '../akabak.dart';
import '../auslegung.dart' as aus;
import '../auswertung.dart' as w;
import '../entwurf.dart';
import '../hornresp.dart' as hr;
import '../kennzahlen.dart';
import '../loeser.dart';
import '../netzbau.dart';
import '../pflichtenheft.dart';
import '../suche.dart';
import '../tabellen.dart';
import '../text.dart';
import '../treiber.dart';
import '../treiberauswahl.dart';
import '../treibersuche.dart';
import '../vorschlaege.dart';
import 'ablage.dart';
import 'befehlstabelle.dart';
import 'bild.dart';
import 'projekt.dart';
import 'varianten.dart';

const _terz = <num>[20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000];
const _treiberfelder = ['inch', 'impedance_ohm', 'fs_hz', 'qts', 'vas_l', 'bl_tm', 'sd_cm2', 'xmax_mm', 'xmax_comparison_mm', 'aes_w', 'cutout_mm', 'depth_mm'];

/// Was den Pegel begrenzt, in der Reihenfolge von [grenzen].
const _grenzwoerter = ['excursion', 'heat', 'amplifier'];

String get _art => meldung(art);

dynamic _r(dynamic x, [int n = 3]) => switch (x) {
      double() => rund(x, n),
      Map() => <String, dynamic>{for (final e in x.entries) e.key as String: _r(e.value, n)},
      Iterable() => [for (final e in x) _r(e, n)],
      _ => x,
    };

List<double> _achse(num von, num bis, int punkte) {
  if (!(1 <= von && von < bis && bis <= 20000)) throw Fehler(meldung('Frequenzbereich: 1 <= from < to <= 20000 Hz'));
  if (punkte < 10 || punkte > 5000) throw Fehler(meldung('points muss zwischen 10 und 5000 liegen'));
  return w.logRaster(von.toDouble(), bis.toDouble(), punkte);
}

(double, double) _band(List? b) {
  if (b == null) return standardBezug;
  if (b.length != 2 || !(0 < b[0] && b[0] < b[1])) throw Fehler(meldung('reference_band braucht zwei Frequenzen, z. B. 60 und 150'));
  return ((b[0] as num).toDouble(), (b[1] as num).toDouble());
}

Map<String, List<double>> _spalten(Kurven k) => {
      'f': k.f, 'spl': k.spl, 'spl_max': k.splMax, 'z': k.z, 'z_phase': k.zPhase, 'excursion': k.hub, 'v': k.v, 'u_max': k.uMax, 'phase': k.phase, 'group_delay': k.gd, //
    };

/// In der Projektdatei einer Box behalten Spalten und Grenzen ihre alten Namen, andere Programme lesen sie dort.
String _csv(Kurven k, {bool projekt = false}) {
  final s = StringBuffer(projekt
      ? 'Frequenz_Hz,Pegel_dB_1m,Maximalpegel_dB_1m,Impedanz_Ohm,Impedanzphase_Grad,Hub_mm_Spitze,Luftgeschwindigkeit_m_s_bei_Umax,Umax_V,Phase_Grad,Gruppenlaufzeit_ms,Grenze\n'
      : 'frequency_hz,spl_db_1m,max_spl_db_1m,impedance_ohm,impedance_phase_deg,excursion_mm_peak,air_velocity_m_s_at_umax,umax_v,phase_deg,group_delay_ms,limited_by\n');
  final g = projekt ? grenzen : _grenzwoerter;
  final sp = _spalten(k).values.toList();
  for (var i = 0; i < k.f.length; i++) {
    s
      ..write(g6(k.f[i], 5))
      ..writeAll([for (final x in sp.skip(1)) ',${x[i].toStringAsFixed(4)}'])
      ..write(',${g[k.grenze[i]]}\n');
  }
  return '$s';
}

List<Json> _tabelle(Json d, List? bei, num von, num bis) {
  if (bei != null) for (final x in bei) if (!(x > 0 && x <= 100000)) throw Fehler(meldung('at: Frequenzen zwischen 0 und 100000 Hz angeben'));
  final f = [for (final x in bei == null || bei.isEmpty ? _terz.where((t) => von <= t && t <= bis) : bei) (x as num).toDouble()]..sort();
  final k = w.kurven(d, f);
  return [
    for (var i = 0; i < f.length; i++)
      {'f_hz': rund(f[i], 2), 'spl_db': rund(k.spl[i], 2), 'max_spl_db': rund(k.splMax[i], 2), 'impedance_ohm': rund(k.z[i], 2), 'excursion_mm': rund(k.hub[i], 2), 'limited_by': _grenzwoerter[k.grenze[i]], 'umax_v': rund(k.uMax[i], 2)},
  ];
}

typedef Regel = ({String feld, bool Function(num) passt});

/// Regel wie "f3_hz<45".
Regel _regel(String text, List<String> felder) {
  final t = RegExp(r'^\s*([\w.]+)\s*(<=|>=|<|>|==)\s*(.+?)\s*$').firstMatch(text);
  if (t == null || !felder.contains(t[1])) throw Fehler(meldung('Regel "{0}" nicht verstanden. Beispiel: "{1}<50". Felder: {2}', [text, felder.first, felder.join(', ')]));
  final z = double.tryParse(t[3]!) ?? (throw Fehler(meldung('Regel "{0}": hinter dem Vergleich muss eine Zahl stehen', [text])));
  return (feld: t[1]!, passt: switch (t[2]) { '<' => (x) => x < z, '<=' => (x) => x <= z, '>' => (x) => x > z, '>=' => (x) => x >= z, _ => (x) => x == z });
}

/// use der Angaben: hifi, pa, car oder instruments gilt statt der Bereichsschalter, all uebergeht die ganze Auswahl.
({List<Datenblatt> an, int aus}) _sucheTreiber(Map a, {String? text, String? blatt = 'Konus', bool rechenbar = true, required List<Regel> regeln}) {
  if (a['favorites'] == true && a['kind'] == null) blatt = null;
  final b = bereichswoerter[a['use']], favoriten = a['favorites'] == true ? ladeFavoriten() : null;
  if (favoriten != null && favoriten.liste.isEmpty) throw Fehler(meldung('Es gibt noch keine Favoriten. Der Stern auf der Treiberseite der App oder favorite_drivers mit add legt sie an.'));
  final quelle = favoriten == null ? treiberdb : Treiberdb.aus([...favoriten.eigene, for (final t in treiberdb.alle) if (favoriten.hat(t.schluessel)) t]);
  final l = quelle.suche(text: text, zoll: a['inch'], hersteller: a['manufacturer'], blatt: blatt, bereich: b, rechenbar: rechenbar, regeln: [for (final r in regeln) _alsFilter(r)]);
  // Favoriten sind ausdruecklich gewaehlt und gelten wie genannte Treiber auch abgeschaltet
  if (a['use'] == 'all' || favoriten != null) return (an: l, aus: 0);
  final w = ladeTreiberauswahl(), x = b == null ? w : Treiberauswahl(herstellerAus: w.herstellerAus, einzeln: w.einzeln), an = [for (final t in l) if (t.inSuche(x)) t];
  return (an: an, aus: l.length - an.length);
}

/// Treiber nach Name, auch ein eigener aus der Favoritenliste.
Datenblatt _finde(String text) {
  var eigene = const <Datenblatt>[];
  try {
    eigene = ladeFavoriten().eigene;
  } on Fehler catch (_) {
    // Die Datenbank bleibt auch mit kaputter Favoritenliste benutzbar
  }
  return (eigene.isEmpty ? treiberdb : Treiberdb.aus([...eigene, ...treiberdb.alle])).finde(text);
}

Json _favoriten(Map a) {
  String? datei;
  var w = ladeFavoriten();
  if (a['add'] != null || a['remove'] != null) {
    (neu: w, :datei) = aendereFavoriten((f) {
      for (final String x in a['remove'] ?? const []) {
        final da = Treiberdb.aus([...f.eigene, for (final t in treiberdb.alle) if (f.hat(t.schluessel)) t]);
        f = f.ohne(f.hat(x) ? x : da.finde(x).schluessel);
      }
      for (final String x in a['add'] ?? const []) {
        final t = _finde(x);
        if (!f.hat(t.schluessel)) f = f.mit(t.schluessel, w.liste[t.schluessel]);
      }
      return f;
    });
  }
  final da = {for (final t in [...w.eigene, ...treiberdb.alle]) if (w.hat(t.schluessel)) t.schluessel: t}, weg = [for (final k in w.liste.keys) if (!da.containsKey(k)) k];
  return {
    'count': w.liste.length, 'favorites': [for (final k in w.liste.keys) if (da[k] case final t?) _kurz(t)], if (weg.isNotEmpty) 'not_in_database': weg, //
    if (w.liste.isEmpty) 'note': meldung('Es gibt noch keine Favoriten. Der Stern auf der Treiberseite der App oder favorite_drivers mit add legt sie an.'),
    'file': ?datei,
  };
}

String _abgeschaltet(int n) => meldung('{0} passende Treiber sind abgeschaltet (driver_selection). Mit use "all" kommen sie dazu.', [n]);

Json _treiberauswahl(Map a) {
  final db = treiberdb;
  // Zuruecksetzen geht auch, wenn die Datei kaputt ist
  var w = a['reset'] == true ? const Treiberauswahl() : ladeTreiberauswahl();
  if (a['use'] case final String b) w = w.nurBereich(bereichswoerter[b]);
  for (final (l, an) in [(a['off'], false), (a['on'], true)]) {
    for (final String x in l ?? const []) {
      final wort = x.trim().toLowerCase(), b = bereichswoerter[wort] ?? bereichsnamen.where((b) => b.toLowerCase() == wort).firstOrNull;
      if (b != null) {
        w = w.mitBereich(b, an);
      } else if (db.hersteller(x) case final h?) {
        w = w.mitHersteller(h, an);
      } else {
        final t = db.finde(x);
        w = w.mitTreiber(t.id, t.hersteller, t.bereiche, an);
      }
    }
  }
  final aendern = a['reset'] == true || const ['use', 'off', 'on'].any((k) => a[k] != null), alle = [for (final t in db.alle) if (t.rechenbar) t], an = [for (final t in alle) if (t.inSuche(w)) t];
  return {
    for (final b in bereichswoerter.entries) b.key: w.bereicheAus.contains(b.value) ? 'off' : 'on', //
    'manufacturers_off': [...w.herstellerAus]..sort(),
    'drivers_on': [for (final e in w.einzeln.entries) if (e.value) e.key]..sort(), 'drivers_off': [for (final e in w.einzeln.entries) if (!e.value) e.key]..sort(),
    'in_search': an.length, for (final b in bereichswoerter.entries) 'in_search_${b.key}': an.where((t) => t.bereiche.contains(b.value)).length, 'complete': alle.length,
    if (an.isEmpty) 'note': meldung('Alle Treiber sind abgeschaltet, die Suche findet nichts.'),
    if (aendern) 'file': speichereTreiberauswahl(w),
  };
}

const _einbauwoerter = {
  'korb_mm': 'frame_mm', 'breite_mm': 'width_mm', 'hoehe_mm': 'height_mm', 'lochkreis_mm': 'bolt_circle_mm', 'lochbild_mm': 'hole_pattern_mm', 'loecher': 'holes', //
  'lochgroesse_mm': 'hole_mm', 'langloch_mm': 'slot_mm', 'senkung_mm': 'countersink_mm', 'schrauben': 'screws', 'ausschnitt_mm': 'cutout_mm', 'ausschnitt_hinten_mm': 'cutout_rear_mm',
  'korb_hinten_mm': 'basket_mm', 'einbautiefe_mm': 'mounting_depth_mm', 'tiefe_mm': 'overall_depth_mm', 'flansch_mm': 'flange_mm', 'magnet_mm': 'magnet_mm', 'magnethoehe_mm': 'magnet_height_mm',
  'eigenvolumen_l': 'displacement_l', 'gewicht_kg': 'weight_kg', 'herkunft': 'dimensions_from', 'quelle': 'source',
};

/// Kurzfassung eines Treibers mit den Woertern der Befehle.
Json _kurz(Datenblatt t) => t.kurz()
  ..['kind'] = artwoerter.entries.where((e) => e.value == t.blatt).firstOrNull?.key ?? t.blatt
  ..['use'] = [for (final e in bereichswoerter.entries) if (t.bereiche.contains(e.value)) e.key]
  ..addAll({if (t.eigen) 'own': true});

Json _feld(Feld s) => {'name': meldung(s.name), 'unit': s.einheit, 'min': s.min, 'max': s.max, 'default': s.standard};
Json _felder(String vor, Map<String, Feld> f) => {for (final e in f.entries) '$vor.${e.key}': _feld(e.value)};

Json _typen(String? typ) {
  return {
    'types': {
      for (final MapEntry(key: k, value: t) in typen.entries)
        if (typ == null || typ == k)
          k: {
            'name': meldung(t.name), 'fields': _felder(k, t.felder), //
            if (typZusatz[k] case final z?) 'extras': _felder(k, z),
            if (t.segs case final s?)
              'segments': {
                '$k.segs': meldung('Liste aus {s: Endfläche cm², l: Länge cm, form: con, exp, hyp, par, tra (Traktrix) oder os (OS-Waveguide), von: Anfangsfläche cm² nach einem Flächensprung, fr: Dämmstoff Pa s/m² (0 = leer), fa: gefüllter Anteil in % (negativ = vom Ende her)}'),
                'default': standardSegs(s), if (t.segs2 != null) '$k.segs2': meldung('zweites Horn, gleicher Aufbau, beginnt bei a5'),
              },
            if (virtuell.keys.any((x) => x.startsWith('$k.'))) 'shortcuts': {for (final e in virtuell.entries) if (e.key.startsWith('$k.')) e.key: meldung(e.value)},
          },
    },
    if (typ != null) ...{
      'driver_fields': _felder('drv', {...drvFelder, ...drvZusatz}), 'environment': _felder('env', {...envFelder, ...envZusatz}), //
      'filter': {'kinds': {for (final e in filterArten.entries) e.key: meldung('{0}, Ordnung {1}', [meldung(e.value.$1), e.value.$2.join(', ')])}, 'example': {'env.filter': neuerFilter()}},
      'crossover': {'env.passiv': meldung('Liste von Teilen zwischen Endstufe und Treiber, Aufbau siehe design_format'), 'fields': {for (final e in weichenFelder.entries) e.key: _feld(e.value)}},
    },
  };
}

Json _kopf(Json d) => {'name': d['name'], 'type': d['type'], 'driver': d['drv']['label'], 'method': _art, 'xmax': _xmaxwort(d['drv'])};

/// Woher Xmax kommt: catalog, comparison oder custom.
String _xmaxwort(Map drv) => xmaxwoerter.entries.where((e) => e.value == drv['xmax_art']).firstOrNull?.key ?? 'custom';

Json _rechnen(Map a) {
  final d = ladeEntwurf(a['design']), bz = _band(a['reference_band']), von = a['from'] as num, bis = a['to'] as num, n = a['points'] as int;
  final k = w.kurven(d, _achse(von, bis, n)), z = kennzahlen(d, k, bz);
  final r = <String, dynamic>{
    ..._kopf(d), 'metrics': _r(z.toJson()), 'notes': hinweise(d, k, z), 'voltage_v': d['env']['u'], 'reference_band_hz': [bz.$1, bz.$2], 'table': _tabelle(d, a['at'], von, bis), //
    if (a['curves']) 'curves': {..._r(_spalten(k), 4) as Json, 'limited_by': [for (final g in k.grenze) _grenzwoerter[g]]},
  };
  if (a['save']) {
    final o = r['folder'] = laufOrdner(d['name'], 'simulate', [vertrag, kern, d, von.toDouble(), bis.toDouble(), n, bz.$1, bz.$2]);
    schreibe(pfad(o, 'curves.csv'), _csv(k));
    schreibe(pfad(o, 'run.json'), js({'contract': vertrag, 'engine': kern, 'time': jetzt(), 'design': d, 'range': [von, bis, n], for (final x in ['method', 'metrics', 'notes', 'reference_band_hz']) x: r[x]}));
  }
  if (a['image']) r['image'] = schreibe(pfad(r['folder'] ?? bilderOrdner, '${dateiname(d['name'])}.png'), zeichne([(d['name'], k)]));
  return r;
}

Json _vergleichen(Map a) {
  final namen = a['designs'] as List, bz = _band(a['reference_band']);
  if (namen.length < 2 || namen.length > 6) throw Fehler(meldung('Zum Vergleichen 2 bis 6 Entwürfe angeben'));
  final f = _achse(a['from'], a['to'], a['points']), ds = [for (final x in namen) ladeEntwurf(x)], ks = [for (final d in ds) w.kurven(d, f)];
  final zeilen = [
    for (final (i, d) in ds.indexed)
      () {
        final z = kennzahlen(d, ks[i], bz);
        return {..._kopf(d), 'metrics': _r(z.toJson()), 'notes': hinweise(d, ks[i], z), 'table': _tabelle(d, a['at'], a['from'], a['to'])};
      }(),
  ];
  return {
    'comparison': zeilen, 'reference_band_hz': [bz.$1, bz.$2], 'method': _art, //
    if ({for (final z in zeilen) z['xmax']}.length > 1) 'note': meldung('Xmax stammt aus verschiedenen Definitionen, Maximalpegel nur bedingt vergleichbar.'),
    if (a['image'])
      'image': schreibe(pfad(bilderOrdner, 'compare_${fingerabdruck(utf8.encode(jsonEncode([ds, f.first, f.last, f.length])), 8)}.png'),
          zeichne([for (final (i, d) in ds.indexed) (d['name'] as String, ks[i])])),
  };
}

List _stufen(String k, Object? x) {
  bool zahl(Object? v) => v is num && v.isFinite;
  if (x is Map) {
    if (x.length != 3 || !const ['from', 'to', 'step'].every((s) => zahl(x[s])) || x['step'] <= 0 || x['to'] < x['from']) {
      throw Fehler(meldung('{0}: erwartet {"from":…, "to":…, "step":…} mit step > 0', [k]));
    }
    final von = x['from'] as num, st = x['step'] as num, n = (x['to'] - von) / st;
    if (n > maxVarianten) throw Fehler(meldung('{0}: zu viele Stufen', [k]));
    return [for (var i = 0; i <= (n + 1e-9).floor(); i++) von is int && st is int ? von + i * st : double.parse((von + i * st).toStringAsFixed(9))];
  }
  final l = x is List ? x : [x];
  if (l.isEmpty) throw Fehler(meldung('{0}: keine Werte', [k]));
  if (!l.every((v) => zahl(v) || v is String)) throw Fehler(meldung('{0}: nur Zahlen oder Texte möglich', [k]));
  return l;
}

String _zelle(Object? x) => switch (x) { null => '', String() when x.contains(RegExp('[",\n\r]')) => '"${x.replaceAll('"', '""')}"', _ => '$x' };

Future<Json> _varianten(Map a) async {
  final uhr = Stopwatch()..start(), basis = ladeEntwurf(a['design']), bz = _band(a['reference_band']), von = a['from'] as num, bis = a['to'] as num, n = a['points'] as int, f = _achse(von, bis, n);
  final sortieren = a['sort'] as String, ab = sortieren.startsWith('-'), felder = kzFelder.sublist(0, kzRegeln), sf = felder.indexOf(sortieren.replaceFirst(RegExp('^-+'), '')), K = kzFelder.length;
  if (sf < 0) throw Fehler(meldung('sort: möglich sind {0}, mit "-" davor absteigend', [felder.join(', ')]));
  final regeln = [for (final r in a['rules'] ?? const []) _regel(r, felder)], rn = [for (final r in regeln) kzFelder.indexOf(r.feld)];
  var achsen = {for (final e in ((a['grid'] ?? const {}) as Map).entries) e.key as String: _stufen(e.key, e.value)};
  final stufen = achsen, zufall = (a['random'] ?? 0) as int, saat = a['seed'] as int;

  // Treiber: Namen, Filter oder der des Entwurfs
  final ts = [for (final x in a['drivers'] ?? const []) _finde(x)], tr = [for (final r in a['driver_rules'] ?? const []) _regel(r, _treiberfelder)];
  var aus = 0;
  if (a['inch'] != null || (a['manufacturer'] ?? '') != '' || tr.isNotEmpty || a['favorites'] == true || a['use'] != null && ts.isEmpty) {
    final da = {for (final t in ts) t.id};
    final x = _sucheTreiber(a, regeln: tr);
    aus = x.aus;
    ts.addAll(x.an.where((t) => !da.contains(t.id)));
    if (ts.isEmpty) throw Fehler('${meldung('Kein rechenbarer Treiber passt auf den Filter.')}${aus > 0 ? ' ${_abgeschaltet(aus)}' : ''}');
  }
  if (ts.isEmpty && achsen.isEmpty) throw Fehler(meldung('Nichts zu variieren: grid oder Treiber angeben'));
  final xmax = (a['xmax'] ?? (ts.length > 1 ? 'comparison' : 'catalog')) as String;
  final drvs = [for (final t in ts) <String, dynamic>{...t.drv(xmaxwoerter[xmax]!), 'n': basis['drv']['n'], 'wiring': basis['drv']['wiring']}, if (ts.isEmpty) basis['drv'] as Json];
  if (zufall > 0) {
    if (achsen.isEmpty || zufall < 2) throw Fehler(meldung('random braucht ein grid und mindestens 2 Varianten'));
    if (achsen.values.any((l) => l.any((x) => x is! num))) throw Fehler(meldung('random geht nur mit Zahlen im grid'));
  }
  final zahl = achsen.values.fold<double>(drvs.length * (zufall > 0 ? zufall : 1).toDouble(), (x, l) => zufall > 0 ? x : x * l.length);
  if (zahl > maxVarianten) throw Fehler(meldung('{0} Varianten sind zu viele auf einmal (höchstens {1}). Gröber rastern oder Treiber vorfiltern.', [zahl.toStringAsFixed(0), maxVarianten]));
  if (zufall > 0) achsen = zufallsplan(achsen, zufall, saat);

  final A = Auftrag(basis, drvs, achsen, zufall, f, bz), E = await rechneVarianten(A), kz = E.kz, passt = Uint8List(A.anzahl), ok = <int>[];
  for (var i = 0; i < A.anzahl; i++) {
    if (E.gebaut[i] == 0 || kz[i * K + sf].isNaN) continue;
    var gut = true;
    for (var r = 0; r < rn.length && gut; r++) {
      final x = kz[i * K + rn[r]];
      gut = !x.isNaN && regeln[r].passt(x);
    }
    if (gut) {
      passt[i] = 1;
      ok.add(i);
    }
  }
  ok.sort((x, y) {
    final c = kz[x * K + sf].compareTo(kz[y * K + sf]);
    return c == 0 ? x - y : (ab ? -c : c);
  });
  final beste = ok.take(a['limit'] as int).toList(), hin = {for (final i in beste) ...((A.treiberVon(i)['quelle']?['hinweise'] ?? const []) as List).cast<String>()}.toList()..sort();
  double? k(int i, int j) => kz[i * K + j].isNaN ? null : kz[i * K + j];
  final r = <String, dynamic>{
    'calculated': A.anzahl - E.nichtBaubar, 'not_buildable': E.nichtBaubar, 'matching': ok.length, if (aus > 0) 'drivers_turned_off': aus, 'sorted_by': sortieren, //
    'xmax': ts.isEmpty ? _xmaxwort(basis['drv']) : xmax, 'reference_band_hz': [bz.$1, bz.$2], 'method': _art,
    'best': [
      for (final (p, i) in beste.indexed)
        {'rank': p + 1, 'driver': A.treiberVon(i)['label'], ...A.werte(i), 'metrics': {for (final (j, x) in kzFelder.indexed) x: k(i, j)}},
    ],
    'not_buildable_example': ?E.grund, if (hin.isNotEmpty) 'notes': hin,
    if (ok.isNotEmpty) 'best_design': A.bau(ok.first)..['name'] = kuerze(meldung('{0} beste Variante', [basis['name']]), 80),
  };
  if (a['save']) {
    final o = laufOrdner(basis['name'], 'variants',
        [vertrag, kern, basis, stufen, [for (final d in drvs) d['label']], xmax, von.toDouble(), bis.toDouble(), n, bz.$1, bz.$2, a['rules'], sortieren, zufall, saat, a['limit']]);
    final s = StringBuffer('${['driver', ...achsen.keys, ...felder, 'matches'].map(_zelle).join(',')}\n');
    for (var i = 0; i < A.anzahl; i++) {
      if (E.gebaut[i] == 0) continue;
      s.write(_zelle(A.treiberVon(i)['label']));
      for (final x in A.werte(i).values) s.write(',${_zelle(x)}');
      for (var j = 0; j < kzRegeln; j++) s.write(kz[i * K + j].isNaN ? ',' : ',${kz[i * K + j]}');
      s.write(',${passt[i]}\n');
    }
    schreibe(pfad(o, 'variants.csv'), '$s');
    schreibe(pfad(o, 'run.json'), js({
      'contract': vertrag, 'engine': kern, 'time': jetzt(), 'base': basis, 'grid': stufen, 'random': zufall, 'seed': zufall > 0 ? saat : null, //
      'drivers': [for (final d in drvs) d['label']], 'rules': a['rules'], 'result': r,
    }));
    r['folder'] = o;
  }
  r['duration_s'] = rund(uhr.elapsedMicroseconds / 1e6, 2);
  return r;
}

const _zielwoerter = {'low': Suchziel.tief, 'loud': Suchziel.laut, 'smooth': Suchziel.glatt, 'small': Suchziel.klein, 'balanced': Suchziel.ausgewogen};
String _zielwort(Suchziel z) => _zielwoerter.entries.firstWhere((e) => e.value == z).key;
const _musswoerter = {Muss.volumen: 'volume_max', Muss.pegel: 'spl_min', Muss.von: 'from', Muss.welligkeit: 'ripple_max', Muss.luft: 'air_max', Muss.impedanz: 'z_min'};

Pflichtenheft _heft(Map a, double? volumen) {
  for (final k in const ['volume_max', 'ripple_max', 'air_max', 'z_min', 'spl_min']) if (a[k] != null && !(a[k] >= 0)) throw Fehler(meldung('{0} darf nicht negativ sein', [k]));
  double? w(String k) => a[k] == null || a[k] == 0 ? null : (a[k] as num).toDouble();
  return Pflichtenheft(von: w('from') ?? 0, bis: w('to') ?? 0, volumen: volumen, pegel: w('spl_min'), welligkeit: w('ripple_max'), luft: w('air_max'), impedanz: w('z_min'))..pruefe();
}

Json _leistung(Leistung l) => {
      'max_spl_db': rund(l.pegel), 'max_spl_at_hz': rund(l.pegelF), 'limited_by': _grenzwoerter[l.bremse], 'plays_from_hz': rund(l.von), 'ripple_db': rund(l.welligkeit), //
      'air_ms': rund(l.luft), 'z_min_ohm': rund(l.impedanz), 'air_volume_l': rund(l.volumen),
    };
Json _masse(Json d, Pflichtenheft g) => {for (final s in suchmasse(d, g, bau: true)) s.id: rund(s.wert(d), 3), if (portEckig(d[d['type']])) '${d['type']}.pb': d[d['type']]['pb'], if (d[d['type']]['np'] != null) '${d['type']}.np': d[d['type']]['np']};
Json _vorgaben(Pflichtenheft g) => {'to': g.bis, for (final e in _musswoerter.entries) e.value: g[e.key]};
Future<List<Fund?>> _suche(List<Suchauftrag> l) => Isolate.run(() => rechneAuftraege(l));
final _kerne = m.min(Platform.numberOfProcessors, 16);

Future<Json> _optimieren(Map a) async {
  final uhr = Stopwatch()..start(), d = ladeEntwurf(a['design']);
  final g = _heft(a, a['volume_max'] == null ? luftvolumen(d) : a['volume_max'] == 0 ? null : (a['volume_max'] as num).toDouble());
  final e = (await optimiere(d, g, rechne: _suche, kerne: _kerne, saat: a['seed']))!;
  Json fertig(Json x, String zusatz) => pruefe({...d, 'name': kuerze('${d['name']} $zusatz', 80), x['type'] as String: x[x['type']]});
  final erster = e.vorschlaege.isEmpty ? null : (fertig(e.vorschlaege.first.entwurf, _zielwort(e.vorschlaege.first.arten.first))..['name'] = a['name'] ?? '${d['name']} optimized');
  return {
    'type': d['type'], 'driver': d['drv']['label'], 'requirements_met': e.vorschlaege.isNotEmpty, 'requirements': _vorgaben(g), 'method': _art, //
    'proposals': [for (final v in e.vorschlaege) {'best_at': [for (final z in v.arten) _zielwort(z)], 'metrics': _leistung(v.leistung), 'dimensions': _masse(v.entwurf, g), 'design': fertig(v.entwurf, _zielwort(v.arten.first))}],
    if (e.hebel.isNotEmpty) 'levers': [for (final h in e.hebel) {_musswoerter[h.muss]!: h.wert, 'gain_db': rund(h.gewinn, 1)}],
    if (e.vorschlaege.isEmpty) ...{
      'note': e.auswege.isEmpty ? meldung('Das geht mit diesem Treiber und dieser Bauform nicht, auch nicht mit einer gelockerten Vorgabe.') : meldung('Alle Vorgaben zusammen gehen nicht. Jeder Weg unter ways_out nennt die Vorgaben, die dafür gelockert werden müssen.'),
      'ways_out': [for (final w in e.auswege) {'change': {for (final (x, v) in w.lockern) _musswoerter[x]!: v}, 'metrics': _leistung(w.leistung), 'dimensions': _masse(w.entwurf, g), 'design': fertig(w.entwurf, 'relaxed')}],
      if (e.naechster case final n?) 'closest': {'metrics': _leistung(n.leistung), 'missed': [for (final x in n.leistung.verfehlt(g)) _musswoerter[x]], 'dimensions': _masse(n.entwurf, g)},
    },
    'best_design': ?erster, if (a['name'] != null && erster != null) 'file': speichereEntwurf(erster, a['overwrite']), 'duration_s': rund(uhr.elapsedMicroseconds / 1e6, 2),
  };
}

Future<Json> _treiberFinden(Map a) async {
  final uhr = Stopwatch()..start();
  if (a['type'] == null && a['design'] == null) throw Fehler(meldung('find_drivers: type oder design angeben'));
  final fest = a['keep_dimensions'] as bool;
  if (fest && a['design'] == null) throw Fehler(meldung('keep_dimensions braucht ein design, dessen Masse bleiben'));
  // Bei einer fertigen Box gilt nur, was ausdruecklich gefordert ist: Luft und Welligkeit lassen sich dort nicht mehr wegbauen
  final g = _heft({...a, if (!fest) for (final (k, v) in const [('ripple_max', 6), ('air_max', 17), ('z_min', vierOhm)]) if (a[k] == null) k: v}, a['volume_max'] == null || a['volume_max'] == 0 ? null : (a['volume_max'] as num).toDouble());
  if (a['amplifier_w'] != null && !(a['amplifier_w'] > 0)) throw Fehler(meldung('{0} muss groesser als 0 sein', ['amplifier_w']));
  final tr = [for (final r in a['driver_rules'] ?? const []) _regel(r, _treiberfelder)];
  var ts = [for (final x in a['drivers'] ?? const []) _finde(x)], aus = 0;
  if (ts.isEmpty) {
    (an: ts, :aus) = _sucheTreiber(a, regeln: tr);
    if (ts.isEmpty) throw Fehler('${meldung('Kein rechenbarer Treiber passt auf den Filter.')}${aus > 0 ? ' ${_abgeschaltet(aus)}' : ''}');
  } else if (a['inch'] != null || (a['manufacturer'] ?? '') != '' || a['use'] != null || a['favorites'] == true || tr.isNotEmpty) {
    throw Fehler(meldung('find_drivers: entweder drivers nennen oder mit inch, manufacturer, use, favorites und driver_rules filtern'));
  }
  final xmax = ts.length > 1 ? 'comparison' : 'catalog', drvs = [for (final t in ts) t.drv(xmaxwoerter[xmax]!)];
  final vorlage = a['design'] == null ? null : ladeEntwurf(a['design']), typ = (a['type'] ?? vorlage!['type']) as String;
  if (fest && typ != vorlage!['type']) throw Fehler(meldung('Mit keep_dimensions muss type zum Entwurf passen'));
  // Andere Bauform als im Entwurf: Standardmasse, aber seine Umgebung und Treiberzahl
  final d = vorlage != null && vorlage['type'] == typ
      ? kopie(vorlage) as Json
      : neu('${vorlage?['name'] ?? 'find_drivers'}', typ, {...drvs.first, 'n': vorlage?['drv']['n'] ?? 1, 'wiring': vorlage?['drv']['wiring'] ?? 'parallel'}, vorlage?['env']);
  if (a['drivers_per_box'] != null) d['drv']['n'] = a['drivers_per_box'];
  if (a['wiring'] != null) d['drv']['wiring'] = a['wiring'] == 'series' ? 'seriell' : 'parallel';
  final l = (await sucheTreiber(suchbasis(d), drvs, _zielwoerter[a['goal']]!, g, rechne: _suche, kerne: _kerne, anzahl: a['limit'], fest: fest, endstufe: (a['amplifier_w'] as num?)?.toDouble()))!;
  if (l.isEmpty) throw Fehler(meldung('Mit diesen Angaben ließ sich kein Treiber rechnen'));
  final treffer = [for (final t in l) if (t.fund.verstoss == 0) t], beste = treffer.isEmpty ? l : treffer, b0 = beste.first;
  final erster = pruefe({...b0.fund.entwurf, 'drv': {...drvs[b0.treiber], 'n': d['drv']['n'], 'wiring': d['drv']['wiring']}, 'name': a['name'] ?? kuerze('${drvs[b0.treiber]['label']} $typ', 80)});
  final hin = {for (final t in beste) ...(drvs[t.treiber]['quelle']['hinweise'] as List).cast<String>()}.toList()..sort();
  return {
    'drivers_calculated': ts.length, if (aus > 0) 'drivers_turned_off': aus, 'type': typ, 'goal': a['goal'], 'dimensions_kept': fest, 'amplifier_w_per_driver': a['amplifier_w'], 'requirements_met': treffer.isNotEmpty, 'requirements': _vorgaben(g), //
    if (treffer.isEmpty) 'note': meldung('Kein Treiber schafft alle Vorgaben. Gezeigt werden die, die am nächsten dran sind.'),
    'xmax': xmax, 'method': _art,
    'best': [
      for (final (i, t) in beste.indexed)
        {
          'rank': i + 1, 'driver': drvs[t.treiber]['label'], ..._masse(t.fund.entwurf, g), 'metrics': _leistung(t.fund.leistung), //
          if (t.fund.verstoss > 0) 'missed': [for (final x in t.fund.leistung.verfehlt(g)) _musswoerter[x]],
        },
    ],
    if (hin.isNotEmpty) 'notes': hin,
    'best_design': erster, if (a['name'] != null) 'file': speichereEntwurf(erster, a['overwrite']), 'duration_s': rund(uhr.elapsedMicroseconds / 1e6, 2),
  };
}

bool Function(Map) _alsFilter(Regel r) => (t) => t[r.feld] is num && r.passt(t[r.feld]);

String _lies(String p) {
  try {
    final f = File(p);
    if (f.lengthSync() > 200000) throw Fehler(meldung('Datei ist zu groß für eine Hornresp-Exportdatei'));
    return latin1.decode(f.readAsBytesSync());
  } on FileSystemException catch (e) {
    throw Fehler(meldung('Datei nicht lesbar: {0}', [e.osError?.message ?? e.message]));
  } on ArgumentError {
    throw Fehler(meldung('Datei nicht lesbar: {0}', [meldung('ungültiger Pfad')]));
  }
}

Json _gespeichert(Json d, Map a, [Json mehr = const {}]) => {'design': d, ...mehr, if (a['save'] ?? true) 'file': speichereEntwurf(d, a['overwrite'])};

String _kurventext(Json d, Kurven k, String format, {bool projekt = false}) {
  if (format == 'csv') return _csv(k, projekt: projekt);
  final (a, b) = format == 'frd' ? (k.spl, k.phase) : (k.z, k.zPhase);
  return '* ${d['name']}, ${projekt ? art : _art}\n${[for (var i = 0; i < k.f.length; i++) '${k.f[i].toStringAsFixed(4)} ${a[i].toStringAsFixed(4)} ${b[i].toStringAsFixed(4)}'].join('\n')}\n';
}

Json _exportieren(Map a) {
  final d = ladeEntwurf(a['design']), format = a['format'] as String, p = pfad(datenOrdner, 'export', dateiname(d['name']));
  final datei = format == 'app'
      ? schreibe('$p.app.json', js({'app': 'horn-app-prototyp', 'v': 1, 'design': d}))
      : schreibe('$p.$format', _kurventext(d, w.kurven(d, _achse(a['from'], a['to'], a['points'])), format));
  return {'file': datei, 'method': _art};
}

Json _projektEintragen(Map a) {
  final p = Projekt.oeffne(a['project']), d = ladeEntwurf(a['design']), k0 = w.kurven(d, _achse(15, 400, 170)), z = kennzahlen(d, k0, _band(a['reference_band']));
  final k = w.kurven(d, _achse(10, 2000, 400)), kz = _r(z.toJson()) as Json;
  final r = projektEintragen(p, d, dateiname(a['result'] ?? d['name']), {'json': '${js(d)}\n', for (final x in ['csv', 'frd', 'zma']) x: _kurventext(d, k, x, projekt: true)}, kz, kern,
      masse: a['apply_dimensions'], schreiben: a['write'], ueberschreiben: a['overwrite']);
  return {
    ...r, 'metrics': kz, 'method': _art, //
    'notes': hinweise(d, k0, z),
  };
}

Json _auswerten(Map a) {
  final d = ladeEntwurf(a['design']), was = a['what'] as String, von = a['from'] as num, bis = a['to'] as num, f0 = _achse(von, bis, a['points']), typ = d['type'];
  final r = <String, dynamic>{..._kopf(d), 'what': was, 'voltage_v': d['env']['u']};
  Kurven k() => a['fine'] ? w.feineKurven(d, f0, alles: true) : w.kurven(d, f0, alles: true);
  switch (was) {
    case 'openings':
      final x = k(), M = x.mehr!;
      r['f'] = _r(x.f);
      r['openings'] = [
        for (final (i, n) in M.namen.indexed) {'name': meldung(n), 'spl_db': _r(M.pegel[i]), 'phase_deg': _r(M.phasen[i], 2), 'air_velocity_m_s_at_umax': _r(M.geschwindigkeit[i])},
      ];
    case 'heat':
      r
        ..['f'] = _r(f0)
        ..['compression_db'] = _r(w.kompression(d, f0))
        ..['note'] = meldung('Geschätzt: Re steigt mit der Temperatur der Spule, bei Belastbarkeit um {0} K.', [d['drv']['dt'] ?? 200]);
    case 'radiation':
      final x = k(), o = w.oeffnungswinkel(d, x.f), klirr = w.klirrLuft(d, x);
      r
        ..['f'] = _r(x.f)
        ..['directivity_index_db'] = _r(w.buendelung(d, x.f))
        ..['coverage_angle_deg'] = _r(o, 1)
        ..addAll({if (klirr != null) 'air_distortion_h2_percent': _r(klirr)})
        ..['note'] = meldung('Richtwerte für einen runden Kolben in einer Wand. Das echte Abstrahlverhalten braucht 3D.');
    case 'impulse':
      final x = w.impulsantwort(d);
      r.addAll({for (final (n, l) in [('t_ms', x.t), ('impulse_percent', x.impuls), ('step_percent', x.sprung)]) n: [for (var i = 0; i < l.length; i += 2) rund(l[i])]});
    case 'decay':
      final x = w.nachschwingen(d, von.toDouble(), bis.toDouble(), nf: m.min(200, a['points'] as int));
      r.addAll({'f': _r(x.f), 't_ms': _r(x.t, 2), 'valid_until_ms': rund(x.bisMs, 1), 'spl_db': _r(x.db, 1)});
    case 'profile':
      if (d[typ]['segs'] == null) throw Fehler(meldung('Der Typ {0} hat keine Hornabschnitte', [typ]));
      for (final l in ['segs', 'segs2']) {
        if (d[typ][l] == null) continue;
        final v = w.verlauf(d, liste: l);
        r[l] = {'position_cm': _r([for (final x in v) x.$1]), 'area_cm2': _r([for (final x in v) x.$2]), 'segment': [for (final x in v) x.$3 + 1]};
      }
    default:
      final x = k(), M = x.mehr!;
      r.addAll({
        'f': _r(x.f), 'spl_db': _r(x.spl), 'spl_on_axis_db': _r(M.achse), 'efficiency_percent': _r(M.wirkungsgrad, 4), 'power_w': _r(M.leistung, 4), 'current_a': _r(M.strom, 4), //
        'box_voltage_v': _r(M.spannung, 4), 'cone_velocity_m_s': _r(M.schnelle, 5), 'pressure_front_pa': _r(M.druckVorn, 2), 'pressure_rear_pa': _r(M.druckHinten, 2), 'throat_r': _r(M.halsR, 5), 'throat_x': _r(M.halsX, 5),
      });
  }
  return r;
}

Json _pruefen() {
  final g = referenzOrdner, bes = jsonDecode(File(pfad(g, 'besonderes.json')).readAsStringSync()) as Map, faelle = <Json>[], ohne = <Json>[];
  final namen = [for (final x in Directory(g).listSync()) if (x.path.endsWith('_record.txt')) x.path.split(RegExp(r'[/\\]')).last.replaceFirst('_record.txt', '')]..sort();
  for (final n in namen) {
    final b = (bes[n] ?? const {}) as Map;
    if (b['ausgelassen'] == true) {
      ohne.add({'case': n, 'reason': b['warum']});
      continue;
    }
    final d = hr.leseHornresp(_lies(pfad(g, '${n}_record.txt')), name: n, rohr: n == 'caseU').entwurf;
    final z = [for (final x in _lies(pfad(g, '${n}_out.txt')).replaceAll('\r', '').split('\n')) if (x.trim().isNotEmpty) x.split('\t')], kopf = [for (final x in z.first) x.trim()];
    List<double> sp(String s) => [for (final x in z.skip(1)) double.parse(x[kopf.indexOf(s)])];
    final f = sp('Freq (hertz)'), s = sp('SPL (dB)'), ze = sp('Ze (ohms)'), k = w.kurven(d, f), bis = (b['bis_hz'] ?? 20001) as num, ab = s.reduce(m.max) - ((b['ab_max_db'] ?? 1e9) as num);
    double? ds;
    var dz = 0.0;
    for (var i = 0; i < f.length; i++) {
      if (f[i] > bis) continue;
      if (b['nur_impedanz'] != true && s[i] >= ab) ds = m.max(ds ?? 0, (k.spl[i] - s[i]).abs());
      dz = m.max(dz, (20 * m.log(k.z[i] / ze[i]) / m.ln10).abs());
    }
    final gr = (b['grenze_db'] ?? .05) as num;
    faelle.add({'case': n, 'type': d['type'], 'spl_db': rund(ds, 4), 'impedance_db': rund(dz, 4), 'limit_db': gr, 'passed': (ds ?? 0) <= gr && dz <= gr, 'reason': ?b['warum']});
  }
  return {
    'passed': faelle.isNotEmpty && faelle.every((x) => x['passed']), 'limit_db': .05, 'cases': faelle, 'skipped': ohne, //
    'meaning': meldung('simuliert gegen simuliert (Hornresp 60.90), keine Messung'),
  };
}

/// Schema mit uebersetzten Beschreibungen.
Object? _uebersetzt(Object? x) => switch (x) {
      Map() => <String, dynamic>{for (final e in x.entries) e.key as String: e.key == 'description' ? meldung(e.value as String) : _uebersetzt(e.value)},
      List() => [for (final v in x) _uebersetzt(v)],
      _ => x,
    };

Json eingabeSchema(String name) {
  final p = befehlstabelle[name]!.$2;
  return {
    'type': 'object', 'additionalProperties': false, 'required': [for (final e in p.entries) if (e.value.pflicht) e.key], //
    'properties': {for (final e in p.entries) e.key: {..._uebersetzt(e.value.schema) as Json, 'description': meldung(e.value.text), 'default': ?e.value.standard}},
  };
}

Json befehlsvertrag() => {
      'contract': vertrag, 'engine': kern, 'design_format': format, //
      'commands': {for (final e in befehlstabelle.entries) e.key: {'description': meldung(e.value.$1), 'writes_files': e.value.$3, 'input': eingabeSchema(e.key)}},
    };

bool _typOk(Object? v, Map s) {
  if (s['anyOf'] case final List l) return l.any((x) => _typOk(v, x));
  final ok = switch (s['type']) {
    'array' => v is List && v.every((x) => _typOk(x, s['items'])),
    'string' => v is String,
    'number' => v is num && v.isFinite,
    'integer' => v is num && v.isFinite && v == v.truncate(),
    'boolean' => v is bool,
    _ => v is Map,
  };
  return ok && (s['enum'] == null || (s['enum'] as List).contains(v));
}

/// Einziger Eingang: prueft die Angaben und ruft den Befehl. Wirft [Fehler] mit einer Meldung fuer Menschen.
Future<Json> ausfuehren(String name, Map? angaben) async {
  final (_, ps, _) = befehlstabelle[name] ?? (throw Fehler(meldung('Befehl "{0}" gibt es nicht. Möglich: {1}', [name, befehlstabelle.keys.join(', ')])));
  final a = {for (final e in (angaben ?? const {}).entries) if (e.value != null) e.key as String: e.value}, fremd = [for (final k in a.keys) if (!ps.containsKey(k)) k]..sort();
  if (fremd.isNotEmpty) throw Fehler(meldung('{0}: unbekannte Angaben {1}. Möglich: {2}', [name, fremd.join(', '), ps.isEmpty ? '-' : ps.keys.join(', ')]));
  for (final MapEntry(key: k, value: p) in ps.entries) {
    if (a[k] case final v?) {
      if (!_typOk(v, p.schema)) throw Fehler('${meldung('{0}: {1} passt nicht ({2}).', [name, k, meldung(p.text)])}${p.schema['enum'] is List ? ' ${meldung('Möglich: {0}.', [(p.schema['enum'] as List).join(', ')])}' : ''}');
      if (p.schema['type'] == 'integer') {
        a[k] = (v as num).toInt();
        if (a[k] < 1) throw Fehler(meldung('{0}: {1} muss mindestens 1 sein', [name, k]));
      }
    } else if (p.pflicht) {
      throw Fehler(meldung('{0}: {1} fehlt ({2})', [name, k, meldung(p.text)]));
    } else {
      a[k] = p.standard;
    }
  }
  Json entwurf() => ladeEntwurf(a['design']);
  Json umbenannt(Json d) => a['name'] == null ? d : pruefe({...d, 'name': a['name']});
  switch (name) {
    case 'types':
      return _typen(a['type']);
    case 'search_drivers':
      final (:an, :aus) = _sucheTreiber(a, text: a['text'], blatt: artwoerter[a['kind'] ?? 'cone'], rechenbar: a['only_complete'], regeln: [for (final r in a['rules'] ?? const []) _regel(r, _treiberfelder)]);
      return {'found': an.length, 'drivers': [for (final t in an.take(a['limit'])) _kurz(t)], 'source': meldung('Datenblatt'), if (aus > 0) 'note': _abgeschaltet(aus)};
    case 'driver_selection':
      return _treiberauswahl(a);
    case 'favorite_drivers':
      return _favoriten(a);
    case 'show_driver':
      final t = _finde(a['name']), r = <String, dynamic>{..._kurz(t), if (!t.eigen) 'in_search': t.inSuche(ladeTreiberauswahl()), 'favorite': ladeFavoriten().hat(t.schluessel), 'mounting': {for (final e in t.einbau().entries) if (e.value != null) _einbauwoerter[e.key]!: e.value}, 'source': t.eigen ? meldung('eigene Angaben') : meldung('Datenblatt')};
      try {
        r['drv'] = t.drv();
      } on Fehler catch (e) {
        r['not_calculable'] = e.text;
      }
      return r;
    case 'new_design':
      return _gespeichert(pruefe(setze(neu(a['name'], a['type'], _finde(a['driver']).drv()), (a['set'] as Map?)?.cast())), a);
    case 'edit_design':
      final d = entwurf(), alt = d['drv'];
      if (a['driver'] != null) d['drv'] = <String, dynamic>{..._finde(a['driver']).drv(), 'n': alt['n'], 'wiring': alt['wiring']};
      if (a['name'] != null) d['name'] = a['name'];
      return _gespeichert(pruefe(setze(d, (a['set'] as Map?)?.cast())), a);
    case 'list_designs':
      final x = entwurfsliste();
      return {'designs': x.entwuerfe, 'folder': x.ordner};
    case 'simulate':
      return _rechnen(a);
    case 'compare':
      return _vergleichen(a);
    case 'optimize':
      return _optimieren(a);
    case 'find_drivers':
      return _treiberFinden(a);
    case 'variants':
      return _varianten(a);
    case 'import_hornresp':
      final p = a['file'] as String, x = hr.leseHornresp(_lies(p), name: a['name'], dateiname: p.split(RegExp(r'[/\\]')).last.replaceFirst(RegExp(r'\.[^.]*$'), ''), rohr: a['rear_chamber'] == 'pipe', endstufe: a['amplifier']);
      return _gespeichert(x.entwurf, a, {'notes': x.hinweise});
    case 'export_hornresp':
      final d = entwurf(), x = hr.schreibeHornresp(d);
      return {'file': schreibe(pfad(datenOrdner, 'export', '${dateiname(d['name'])}.hornresp.txt'), [for (final c in x.text.runes) c < 256 ? c : 63]), 'notes': x.hinweise, 'method': _art};
    case 'export_akabak':
      final d = entwurf(), x = schreibeAkabak(d);
      return {'file': schreibe(pfad(datenOrdner, 'export', '${dateiname(d['name'])}.akabak.txt'), x.text.codeUnits), 'notes': x.hinweise, 'method': _art};
    case 'export':
      return _exportieren(a);
    case 'load_project':
      final r = projektLaden(Projekt.oeffne(a['project']), name: a['name'], ausMassen: a['from_dimensions']);
      return {...r, if (a['save']) 'file': speichereEntwurf(r['design'], a['overwrite'])};
    case 'save_to_project':
      return _projektEintragen(a);
    case 'analyze':
      return _auswerten(a);
    case 'suggest_dimensions':
      return _gespeichert(umbenannt(aus.auslegen(entwurf(), (a['target'] as num).toDouble())), a);
    case 'scale_design':
      return _gespeichert(umbenannt(aus.skaliere(entwurf(), (a['factor'] as num).toDouble())), a);
    case 'verify':
      return _pruefen();
    case 'design_format':
      return jsonSchema();
    case 'commands':
      return befehlsvertrag();
  }
  throw StateError('Befehl $name steht in der Tabelle, ist aber nicht gebaut');
}
