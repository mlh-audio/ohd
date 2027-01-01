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
import '../regler.dart';
import '../tabellen.dart';
import '../text.dart';
import '../treiber.dart';
import '../treiberauswahl.dart';
import '../treibersuche.dart';
import 'ablage.dart';
import 'befehlstabelle.dart';
import 'bild.dart';
import 'projekt.dart';
import 'varianten.dart';

const _terz = <num>[20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000];
const _treiberfelder = ['zoll', 'impedanz_ohm', 'fs_hz', 'qts', 'vas_l', 'bl_tm', 'sd_cm2', 'xmax_mm', 'xmax_vergleich_mm', 'aes_w'];

dynamic _r(dynamic x, [int n = 3]) => switch (x) {
      double() => rund(x, n),
      Map() => <String, dynamic>{for (final e in x.entries) e.key as String: _r(e.value, n)},
      Iterable() => [for (final e in x) _r(e, n)],
      _ => x,
    };

List<double> _achse(num von, num bis, int punkte) {
  if (!(1 <= von && von < bis && bis <= 20000)) throw const Fehler('Frequenzbereich: 1 <= von < bis <= 20000 Hz');
  if (punkte < 10 || punkte > 5000) throw const Fehler('punkte muss zwischen 10 und 5000 liegen');
  return w.logRaster(von.toDouble(), bis.toDouble(), punkte);
}

(double, double) _band(List? b) {
  if (b == null) return standardBezug;
  if (b.length != 2 || !(0 < b[0] && b[0] < b[1])) throw const Fehler('bezug braucht zwei Frequenzen, z. B. 60 und 150');
  return ((b[0] as num).toDouble(), (b[1] as num).toDouble());
}

Map<String, List<double>> _spalten(Kurven k) => {
      'f': k.f, 'spl': k.spl, 'spl_max': k.splMax, 'z': k.z, 'z_phase': k.zPhase, 'hub': k.hub, 'v': k.v, 'u_max': k.uMax, 'phase': k.phase, 'gruppenlaufzeit': k.gd, //
    };

String _csv(Kurven k) {
  final s = StringBuffer('Frequenz_Hz,Pegel_dB_1m,Maximalpegel_dB_1m,Impedanz_Ohm,Impedanzphase_Grad,Hub_mm_Spitze,Luftgeschwindigkeit_m_s_bei_Umax,Umax_V,Phase_Grad,Gruppenlaufzeit_ms,Grenze\n');
  final sp = _spalten(k).values.toList();
  for (var i = 0; i < k.f.length; i++) {
    s
      ..write(g6(k.f[i], 5))
      ..writeAll([for (final x in sp.skip(1)) ',${x[i].toStringAsFixed(4)}'])
      ..write(',${grenzen[k.grenze[i]]}\n');
  }
  return '$s';
}

List<Json> _tabelle(Json d, List? bei, num von, num bis) {
  if (bei != null) for (final x in bei) if (!(x > 0 && x <= 100000)) throw const Fehler('bei: Frequenzen zwischen 0 und 100000 Hz angeben');
  final f = [for (final x in bei == null || bei.isEmpty ? _terz.where((t) => von <= t && t <= bis) : bei) (x as num).toDouble()]..sort();
  final k = w.kurven(d, f);
  return [
    for (var i = 0; i < f.length; i++)
      {'f_hz': rund(f[i], 2), 'pegel_db': rund(k.spl[i], 2), 'max_db': rund(k.splMax[i], 2), 'impedanz_ohm': rund(k.z[i], 2), 'hub_mm': rund(k.hub[i], 2), 'grenze': grenzen[k.grenze[i]], 'umax_v': rund(k.uMax[i], 2)},
  ];
}

typedef Regel = ({String feld, bool Function(num) passt});

/// Regel wie "f3_hz<45".
Regel _regel(String text, List<String> felder) {
  final t = RegExp(r'^\s*([\w.]+)\s*(<=|>=|<|>|==)\s*(.+?)\s*$').firstMatch(text);
  if (t == null || !felder.contains(t[1])) throw Fehler('Regel "$text" nicht verstanden. Beispiel: "${felder.first}<50". Felder: ${felder.join(', ')}');
  final z = double.tryParse(t[3]!) ?? (throw Fehler('Regel "$text": hinter dem Vergleich muss eine Zahl stehen'));
  return (feld: t[1]!, passt: switch (t[2]) { '<' => (x) => x < z, '<=' => (x) => x <= z, '>' => (x) => x > z, '>=' => (x) => x >= z, _ => (x) => x == z });
}

/// [bereich] der Angaben: hifi, pa, car oder instrumente gilt statt der Bereichsschalter, alle uebergeht die ganze Auswahl.
({List<Datenblatt> an, int aus}) _sucheTreiber(Map a, {String? text, String? blatt = 'Konus', bool rechenbar = true, required List<Regel> regeln}) {
  final b = bereichswoerter[a['bereich']];
  final l = treiberdb.suche(text: text, zoll: a['zoll'], hersteller: a['hersteller'], blatt: blatt, bereich: b, rechenbar: rechenbar, regeln: [for (final r in regeln) _alsFilter(r)]);
  if (a['bereich'] == 'alle') return (an: l, aus: 0);
  final w = ladeTreiberauswahl(), x = b == null ? w : Treiberauswahl(herstellerAus: w.herstellerAus, einzeln: w.einzeln), an = [for (final t in l) if (t.inSuche(x)) t];
  return (an: an, aus: l.length - an.length);
}

String _abgeschaltet(int n) => '$n passende Treiber sind abgeschaltet (treiberauswahl). Mit bereich "alle" kommen sie dazu.';

Json _treiberauswahl(Map a) {
  final db = treiberdb;
  // Zuruecksetzen geht auch, wenn die Datei kaputt ist
  var w = a['zuruecksetzen'] == true ? const Treiberauswahl() : ladeTreiberauswahl();
  if (a['bereich'] case final String b) w = w.nurBereich(bereichswoerter[b]);
  for (final (l, an) in [(a['aus'], false), (a['an'], true)]) {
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
  final aendern = a['zuruecksetzen'] == true || const ['bereich', 'aus', 'an'].any((k) => a[k] != null), alle = [for (final t in db.alle) if (t.rechenbar) t], an = [for (final t in alle) if (t.inSuche(w)) t];
  return {
    for (final b in bereichswoerter.entries) b.key: w.bereicheAus.contains(b.value) ? 'aus' : 'an', //
    'hersteller_aus': [...w.herstellerAus]..sort(),
    'treiber_an': [for (final e in w.einzeln.entries) if (e.value) e.key]..sort(), 'treiber_aus': [for (final e in w.einzeln.entries) if (!e.value) e.key]..sort(),
    'in_der_suche': an.length, for (final b in bereichswoerter.entries) 'davon_${b.key}': an.where((t) => t.bereiche.contains(b.value)).length, 'rechenbar': alle.length,
    if (an.isEmpty) 'hinweis': 'Alle Treiber sind abgeschaltet, die Suche findet nichts.',
    if (aendern) 'datei': speichereTreiberauswahl(w),
  };
}

Json _feld(Feld s) => {'name': s.name, 'einheit': s.einheit, 'min': s.min, 'max': s.max, 'standard': s.standard};
Json _felder(String vor, Map<String, Feld> f) => {for (final e in f.entries) '$vor.${e.key}': _feld(e.value)};

Json _typen(String? typ) {
  return {
    'typen': {
      for (final MapEntry(key: k, value: t) in typen.entries)
        if (typ == null || typ == k)
          k: {
            'name': t.name, 'felder': _felder(k, t.felder), //
            if (typZusatz[k] case final z?) 'zusaetze': _felder(k, z),
            if (t.segs case final s?)
              'abschnitte': {
                '$k.segs': 'Liste aus {s: Endflaeche cm², l: Laenge cm, form: con|exp|hyp|par|tra (Traktrix)|os (OS-Waveguide), von: Anfangsflaeche cm² nach einem Flaechensprung, fr: Daemmstoff Pa s/m² (0 = leer), fa: gefuellter Anteil in % (negativ = vom Ende her)}',
                'standard': standardSegs(s), if (t.segs2 != null) '$k.segs2': 'zweites Horn, gleicher Aufbau, beginnt bei a5',
              },
            if (virtuell.keys.any((x) => x.startsWith('$k.'))) 'abkuerzungen': {for (final e in virtuell.entries) if (e.key.startsWith('$k.')) e.key: e.value},
          },
    },
    if (typ != null) ...{
      'treiberfelder': _felder('drv', {...drvFelder, ...drvZusatz}), 'umgebung': _felder('env', {...envFelder, ...envZusatz}), //
      'filter': {'arten': {for (final e in filterArten.entries) e.key: '${e.value.$1}, Ordnung ${e.value.$2.join(', ')}'}, 'beispiel': {'env.filter': neuerFilter()}},
      'weiche': {'env.passiv': 'Liste von Teilen zwischen Endstufe und Treiber, Aufbau siehe entwurfsformat', 'felder': {for (final e in weichenFelder.entries) e.key: _feld(e.value)}},
    },
  };
}

Json _kopf(Json d) => {'name': d['name'], 'typ': d['type'], 'treiber': d['drv']['label'], 'art': art, 'xmax': d['drv']['xmax_art'] ?? 'eigener Wert'};

Json _rechnen(Map a) {
  final d = ladeEntwurf(a['entwurf']), bz = _band(a['bezug']), von = a['von'] as num, bis = a['bis'] as num, n = a['punkte'] as int;
  final k = w.kurven(d, _achse(von, bis, n)), z = kennzahlen(d, k, bz);
  final r = <String, dynamic>{
    ..._kopf(d), 'kennzahlen': _r(z.toJson()), 'hinweise': hinweise(d, k, z), 'spannung_v': d['env']['u'], 'bezug_hz': [bz.$1, bz.$2], 'tabelle': _tabelle(d, a['bei'], von, bis), //
    if (a['kurven']) 'kurven': {..._r(_spalten(k), 4) as Json, 'grenze': [for (final g in k.grenze) grenzen[g]]},
  };
  if (a['speichern']) {
    final o = r['ordner'] = laufOrdner(d['name'], 'rechnen', [vertrag, kern, d, von.toDouble(), bis.toDouble(), n, bz.$1, bz.$2]);
    schreibe(pfad(o, 'kurven.csv'), _csv(k));
    schreibe(pfad(o, 'lauf.json'), js({'vertrag': vertrag, 'kern': kern, 'zeit': jetzt(), 'entwurf': d, 'bereich': [von, bis, n], for (final x in ['art', 'kennzahlen', 'hinweise', 'bezug_hz']) x: r[x]}));
  }
  if (a['bild']) r['bild'] = schreibe(pfad(r['ordner'] ?? pfad(datenOrdner, 'bilder'), '${dateiname(d['name'])}.png'), zeichne([(d['name'], k)]));
  return r;
}

Json _vergleichen(Map a) {
  final namen = a['entwuerfe'] as List, bz = _band(a['bezug']);
  if (namen.length < 2 || namen.length > 6) throw const Fehler('Zum Vergleichen 2 bis 6 Entwuerfe angeben');
  final f = _achse(a['von'], a['bis'], a['punkte']), ds = [for (final x in namen) ladeEntwurf(x)], ks = [for (final d in ds) w.kurven(d, f)];
  final zeilen = [
    for (final (i, d) in ds.indexed)
      () {
        final z = kennzahlen(d, ks[i], bz);
        return {..._kopf(d), 'kennzahlen': _r(z.toJson()), 'hinweise': hinweise(d, ks[i], z), 'tabelle': _tabelle(d, a['bei'], a['von'], a['bis'])};
      }(),
  ];
  return {
    'vergleich': zeilen, 'bezug_hz': [bz.$1, bz.$2], 'art': art, //
    if ({for (final z in zeilen) z['xmax']}.length > 1) 'hinweis': 'Xmax stammt aus verschiedenen Definitionen, Maximalpegel nur bedingt vergleichbar.',
    if (a['bild'])
      'bild': schreibe(pfad(datenOrdner, 'bilder', 'vergleich_${fingerabdruck(utf8.encode(jsonEncode([ds, f.first, f.last, f.length])), 8)}.png'),
          zeichne([for (final (i, d) in ds.indexed) (d['name'] as String, ks[i])])),
  };
}

List _stufen(String k, Object? x) {
  bool zahl(Object? v) => v is num && v.isFinite;
  if (x is Map) {
    if (x.length != 3 || !const ['von', 'bis', 'schritt'].every((s) => zahl(x[s])) || x['schritt'] <= 0 || x['bis'] < x['von']) {
      throw Fehler('$k: erwartet {"von":…, "bis":…, "schritt":…} mit schritt > 0');
    }
    final von = x['von'] as num, st = x['schritt'] as num, n = (x['bis'] - von) / st;
    if (n > maxVarianten) throw Fehler('$k: zu viele Stufen');
    return [for (var i = 0; i <= (n + 1e-9).floor(); i++) von is int && st is int ? von + i * st : double.parse((von + i * st).toStringAsFixed(9))];
  }
  final l = x is List ? x : [x];
  if (l.isEmpty) throw Fehler('$k: keine Werte');
  if (!l.every((v) => zahl(v) || v is String)) throw Fehler('$k: nur Zahlen oder Texte moeglich');
  return l;
}

String _zelle(Object? x) => switch (x) { null => '', String() when x.contains(RegExp('[",\n\r]')) => '"${x.replaceAll('"', '""')}"', _ => '$x' };

Future<Json> _varianten(Map a) async {
  final uhr = Stopwatch()..start(), basis = ladeEntwurf(a['entwurf']), bz = _band(a['bezug']), von = a['von'] as num, bis = a['bis'] as num, n = a['punkte'] as int, f = _achse(von, bis, n);
  final sortieren = a['sortieren'] as String, ab = sortieren.startsWith('-'), felder = kzFelder.sublist(0, kzRegeln), sf = felder.indexOf(sortieren.replaceFirst(RegExp('^-+'), '')), K = kzFelder.length;
  if (sf < 0) throw Fehler('sortieren: moeglich sind ${felder.join(', ')}, mit "-" davor absteigend');
  final regeln = [for (final r in a['regeln'] ?? const []) _regel(r, felder)], rn = [for (final r in regeln) kzFelder.indexOf(r.feld)];
  var achsen = {for (final e in ((a['raster'] ?? const {}) as Map).entries) e.key as String: _stufen(e.key, e.value)};
  final stufen = achsen, zufall = (a['zufall'] ?? 0) as int, saat = a['saat'] as int;

  // Treiber: Namen, Filter oder der des Entwurfs
  final ts = [for (final x in a['treiber'] ?? const []) treiberdb.finde(x)], tr = [for (final r in a['treiberregeln'] ?? const []) _regel(r, _treiberfelder)];
  var aus = 0;
  if (a['zoll'] != null || (a['hersteller'] ?? '') != '' || tr.isNotEmpty || a['bereich'] != null && ts.isEmpty) {
    final da = {for (final t in ts) t.id};
    final x = _sucheTreiber(a, regeln: tr);
    aus = x.aus;
    ts.addAll(x.an.where((t) => !da.contains(t.id)));
    if (ts.isEmpty) throw Fehler('Kein rechenbarer Treiber passt auf den Filter${aus > 0 ? '. ${_abgeschaltet(aus)}' : ''}');
  }
  if (ts.isEmpty && achsen.isEmpty) throw const Fehler('Nichts zu variieren: raster oder Treiber angeben');
  final xmax = (a['xmax'] ?? (ts.length > 1 ? 'vergleich' : 'katalog')) as String;
  final drvs = [for (final t in ts) <String, dynamic>{...t.drv(xmax), 'n': basis['drv']['n'], 'wiring': basis['drv']['wiring']}, if (ts.isEmpty) basis['drv'] as Json];
  if (zufall > 0) {
    if (achsen.isEmpty || zufall < 2) throw const Fehler('zufall braucht ein raster und mindestens 2 Varianten');
    if (achsen.values.any((l) => l.any((x) => x is! num))) throw const Fehler('zufall geht nur mit Zahlen im raster');
  }
  final zahl = achsen.values.fold<double>(drvs.length * (zufall > 0 ? zufall : 1).toDouble(), (x, l) => zufall > 0 ? x : x * l.length);
  if (zahl > maxVarianten) throw Fehler('${zahl.toStringAsFixed(0)} Varianten sind zu viele auf einmal (hoechstens $maxVarianten). Grober rastern oder Treiber vorfiltern.');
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
  final beste = ok.take(a['anzahl'] as int).toList(), hin = {for (final i in beste) ...((A.treiberVon(i)['quelle']?['hinweise'] ?? const []) as List).cast<String>()}.toList()..sort();
  double? k(int i, int j) => kz[i * K + j].isNaN ? null : kz[i * K + j];
  final r = <String, dynamic>{
    'gerechnet': A.anzahl - E.nichtBaubar, 'nicht_baubar': E.nichtBaubar, 'passen': ok.length, if (aus > 0) 'treiber_abgeschaltet': aus, 'sortiert_nach': sortieren, //
    'xmax': ts.isEmpty ? basis['drv']['xmax_art'] ?? 'eigener Wert' : xmax, 'bezug_hz': [bz.$1, bz.$2], 'art': art,
    'beste': [
      for (final (p, i) in beste.indexed)
        {'platz': p + 1, 'treiber': A.treiberVon(i)['label'], ...A.werte(i), 'kennzahlen': {for (final (j, x) in kzFelder.indexed) x: k(i, j)}},
    ],
    'beispiel_nicht_baubar': ?E.grund, if (hin.isNotEmpty) 'hinweise': hin,
    if (ok.isNotEmpty) 'bester_entwurf': A.bau(ok.first)..['name'] = kuerze('${basis['name']} beste Variante', 80),
  };
  if (a['speichern']) {
    final o = laufOrdner(basis['name'], 'varianten',
        [vertrag, kern, basis, stufen, [for (final d in drvs) d['label']], xmax, von.toDouble(), bis.toDouble(), n, bz.$1, bz.$2, a['regeln'], sortieren, zufall, saat, a['anzahl']]);
    final s = StringBuffer('${['treiber', ...achsen.keys, ...felder, 'passt'].map(_zelle).join(',')}\n');
    for (var i = 0; i < A.anzahl; i++) {
      if (E.gebaut[i] == 0) continue;
      s.write(_zelle(A.treiberVon(i)['label']));
      for (final x in A.werte(i).values) s.write(',${_zelle(x)}');
      for (var j = 0; j < kzRegeln; j++) s.write(kz[i * K + j].isNaN ? ',' : ',${kz[i * K + j]}');
      s.write(',${passt[i]}\n');
    }
    schreibe(pfad(o, 'varianten.csv'), '$s');
    schreibe(pfad(o, 'lauf.json'), js({
      'vertrag': vertrag, 'kern': kern, 'zeit': jetzt(), 'basis': basis, 'raster': stufen, 'zufall': zufall, 'saat': zufall > 0 ? saat : null, //
      'treiber': [for (final d in drvs) d['label']], 'regeln': a['regeln'], 'ergebnis': r,
    }));
    r['ordner'] = o;
  }
  r['dauer_s'] = rund(uhr.elapsedMicroseconds / 1e6, 2);
  return r;
}

Future<Json> _treiberFinden(Map a) async {
  final uhr = Stopwatch()..start();
  if (a['typ'] == null && a['entwurf'] == null) throw const Fehler('treiber_finden: typ oder entwurf angeben');
  for (final k in const ['volumen_max', 'f3_max', 'umax']) if (a[k] != null && !(a[k] > 0)) throw Fehler('treiber_finden: $k muss groesser als 0 sein');
  final tr = [for (final r in a['treiberregeln'] ?? const []) _regel(r, _treiberfelder)];
  var ts = [for (final x in a['treiber'] ?? const []) treiberdb.finde(x)], aus = 0;
  if (ts.isEmpty) {
    (an: ts, :aus) = _sucheTreiber(a, regeln: tr);
    if (ts.isEmpty) throw Fehler('Kein rechenbarer Treiber passt auf den Filter${aus > 0 ? '. ${_abgeschaltet(aus)}' : ''}');
  } else if (a['zoll'] != null || (a['hersteller'] ?? '') != '' || a['bereich'] != null || tr.isNotEmpty) {
    throw const Fehler('treiber_finden: entweder treiber nennen oder mit zoll, hersteller, bereich und treiberregeln filtern');
  }
  final xmax = ts.length > 1 ? 'vergleich' : 'katalog', drvs = [for (final t in ts) t.drv(xmax)];
  final vorlage = a['entwurf'] == null ? null : ladeEntwurf(a['entwurf']), typ = (a['typ'] ?? vorlage!['type']) as String;
  // Andere Bauform als im Entwurf: Standardmasse, aber seine Umgebung und Treiberzahl
  final d = vorlage != null && vorlage['type'] == typ ? kopie(vorlage) as Json : neu('${vorlage?['name'] ?? 'Treibersuche'}', typ, {...drvs.first, 'n': vorlage?['drv']['n'] ?? 1, 'wiring': vorlage?['drv']['wiring'] ?? 'parallel'}, vorlage?['env']);
  if (a['umax'] != null) d['env']['umax'] = a['umax'];
  if (a['treiber_je_box'] != null) d['drv']['n'] = a['treiber_je_box'];
  if (a['schaltung'] != null) d['drv']['wiring'] = a['schaltung'];
  double? w(String k) => (a[k] as num?)?.toDouble();
  final basis = suchbasis(d), g = Vorgaben(volumen: w('volumen_max'), f3: w('f3_max'), pegel: w('spl_min'), impedanz: a['z_min'] > 0 ? w('z_min') : null);
  final l = (await sucheTreiber(basis, drvs, Suchziel.values.byName(a['ziel']), g, rechne: _suchteil, kerne: m.min(Platform.numberOfProcessors, 16), anzahl: a['anzahl']))!;
  if (l.isEmpty) throw const Fehler('Mit diesen Angaben liess sich kein Treiber rechnen');
  final treffer = [for (final t in l) if (t.passt) t], beste = treffer.isEmpty ? l : treffer, erster = trefferEntwurf(basis, drvs[beste.first.treiber], beste.first.block);
  erster['name'] = a['name'] ?? kuerze('${drvs[beste.first.treiber]['label']} $typ', 80);
  final hin = {for (final t in beste) ...(drvs[t.treiber]['quelle']['hinweise'] as List).cast<String>()}.toList()..sort();
  return {
    'treiber_gerechnet': ts.length, if (aus > 0) 'treiber_abgeschaltet': aus, 'typ': typ, 'ziel': a['ziel'], 'vorgaben_erfuellt': treffer.isNotEmpty, //
    if (treffer.isEmpty) 'hinweis': 'Kein Treiber schafft alle Vorgaben. Gezeigt werden die, die am naechsten dran sind.',
    'xmax': xmax, 'bezug_hz': [standardBezug.$1, standardBezug.$2], 'art': art,
    'beste': [
      for (final (i, t) in beste.indexed)
        {
          'platz': i + 1, 'treiber': drvs[t.treiber]['label'], //
          for (final s in regler[typ]!) s.id: rund(s.wert({'type': typ, typ: t.block})), if (t.block['np'] != null) '$typ.np': t.block['np'],
          'kennzahlen': {for (final k in const ['f3_hz', 'max_spl_db', 'welligkeit_db', 'luftvolumen_l', 'z_min_ohm', 'v_max_ms', 'bezugspegel_db']) k: rund(t.z.toJson()[k])},
        },
    ],
    if (hin.isNotEmpty) 'hinweise': hin,
    'bester_entwurf': erster, if (a['name'] != null) 'datei': speichereEntwurf(erster, a['ueberschreiben']), 'dauer_s': rund(uhr.elapsedMicroseconds / 1e6, 2),
  };
}

Future<List<Treffer>> _suchteil(Suchteil t) => Isolate.run(() => rechneSuchteil(t));

bool Function(Map) _alsFilter(Regel r) => (t) => t[r.feld] is num && r.passt(t[r.feld]);

String _lies(String p) {
  try {
    final f = File(p);
    if (f.lengthSync() > 200000) throw const Fehler('Datei ist zu gross fuer eine Hornresp-Exportdatei');
    return latin1.decode(f.readAsBytesSync());
  } on FileSystemException catch (e) {
    throw Fehler('Datei nicht lesbar: ${e.osError?.message ?? e.message}');
  } on ArgumentError {
    throw const Fehler('Datei nicht lesbar: ungueltiger Pfad');
  }
}

Json _gespeichert(Json d, Map a, [Json mehr = const {}]) => {'entwurf': d, ...mehr, if (a['speichern'] ?? true) 'datei': speichereEntwurf(d, a['ueberschreiben'])};

String _kurventext(Json d, Kurven k, String format) {
  if (format == 'csv') return _csv(k);
  final (a, b) = format == 'frd' ? (k.spl, k.phase) : (k.z, k.zPhase);
  return '* ${d['name']}, $art\n${[for (var i = 0; i < k.f.length; i++) '${k.f[i].toStringAsFixed(4)} ${a[i].toStringAsFixed(4)} ${b[i].toStringAsFixed(4)}'].join('\n')}\n';
}

Json _exportieren(Map a) {
  final d = ladeEntwurf(a['entwurf']), format = a['format'] as String, p = pfad(datenOrdner, 'export', dateiname(d['name']));
  final datei = format == 'app'
      ? schreibe('$p.app.json', js({'app': 'horn-app-prototyp', 'v': 1, 'design': d}))
      : schreibe('$p.$format', _kurventext(d, w.kurven(d, _achse(a['von'], a['bis'], a['punkte'])), format));
  return {'datei': datei, 'art': art};
}

Json _projektEintragen(Map a) {
  final p = Projekt.oeffne(a['projekt']), d = ladeEntwurf(a['entwurf']), k0 = w.kurven(d, _achse(15, 400, 170)), z = kennzahlen(d, k0, _band(a['bezug']));
  final k = w.kurven(d, _achse(10, 2000, 400)), kz = _r(z.toJson()) as Json;
  final r = projektEintragen(p, d, dateiname(a['ergebnis'] ?? d['name']), {'json': '${js(d)}\n', for (final x in ['csv', 'frd', 'zma']) x: _kurventext(d, k, x)}, kz, kern,
      masse: a['masse_uebernehmen'], schreiben: a['schreiben'], ueberschreiben: a['ueberschreiben']);
  return {
    ...r, 'kennzahlen': kz, 'art': art, //
    'hinweise': hinweise(d, k0, z),
  };
}

Json _auswerten(Map a) {
  final d = ladeEntwurf(a['entwurf']), was = a['was'] as String, von = a['von'] as num, bis = a['bis'] as num, f0 = _achse(von, bis, a['punkte']), typ = d['type'];
  final r = <String, dynamic>{..._kopf(d), 'was': was, 'spannung_v': d['env']['u']};
  Kurven k() => a['fein'] ? w.feineKurven(d, f0, alles: true) : w.kurven(d, f0, alles: true);
  switch (was) {
    case 'oeffnungen':
      final x = k(), M = x.mehr!;
      r['f'] = _r(x.f);
      r['oeffnungen'] = [
        for (final (i, n) in M.namen.indexed) {'name': n, 'pegel_db': _r(M.pegel[i]), 'phase_grad': _r(M.phasen[i], 2), 'luftgeschwindigkeit_ms_bei_umax': _r(M.geschwindigkeit[i])},
      ];
    case 'waerme':
      r
        ..['f'] = _r(f0)
        ..['kompression_db'] = _r(w.kompression(d, f0))
        ..['hinweis'] = 'Geschaetzt: Re steigt mit der Temperatur der Spule, bei Belastbarkeit um ${d['drv']['dt'] ?? 200} K.';
    case 'abstrahlung':
      final x = k(), o = w.oeffnungswinkel(d, x.f), klirr = w.klirrLuft(d, x);
      r
        ..['f'] = _r(x.f)
        ..['buendelungsmass_db'] = _r(w.buendelung(d, x.f))
        ..['oeffnungswinkel_grad'] = _r(o, 1)
        ..addAll({if (klirr != null) 'klirr_k2_luft_prozent': _r(klirr)})
        ..['hinweis'] = 'Richtwerte fuer einen runden Kolben in einer Wand. Das echte Abstrahlverhalten braucht 3D.';
    case 'impuls':
      final x = w.impulsantwort(d);
      r.addAll({for (final (n, l) in [('t_ms', x.t), ('impuls_prozent', x.impuls), ('sprung_prozent', x.sprung)]) n: [for (var i = 0; i < l.length; i += 2) rund(l[i])]});
    case 'nachschwingen':
      final x = w.nachschwingen(d, von.toDouble(), bis.toDouble(), nf: m.min(200, a['punkte'] as int));
      r.addAll({'f': _r(x.f), 't_ms': _r(x.t, 2), 'gilt_bis_ms': rund(x.bisMs, 1), 'pegel_db': _r(x.db, 1)});
    case 'verlauf':
      if (d[typ]['segs'] == null) throw Fehler('Der Typ $typ hat keine Hornabschnitte');
      for (final l in ['segs', 'segs2']) {
        if (d[typ][l] == null) continue;
        final v = w.verlauf(d, liste: l);
        r[l] = {'weg_cm': _r([for (final x in v) x.$1]), 'flaeche_cm2': _r([for (final x in v) x.$2]), 'abschnitt': [for (final x in v) x.$3 + 1]};
      }
    default:
      final x = k(), M = x.mehr!;
      r.addAll({
        'f': _r(x.f), 'pegel_db': _r(x.spl), 'pegel_achse_db': _r(M.achse), 'wirkungsgrad_prozent': _r(M.wirkungsgrad, 4), 'leistung_w': _r(M.leistung, 4), 'strom_a': _r(M.strom, 4), //
        'spannung_box_v': _r(M.spannung, 4), 'schnelle_ms': _r(M.schnelle, 5), 'druck_vorn_pa': _r(M.druckVorn, 2), 'druck_hinten_pa': _r(M.druckHinten, 2), 'hals_r': _r(M.halsR, 5), 'hals_x': _r(M.halsX, 5),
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
      ohne.add({'fall': n, 'warum': b['warum']});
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
    faelle.add({'fall': n, 'typ': d['type'], 'pegel_db': rund(ds, 4), 'impedanz_db': rund(dz, 4), 'grenze_db': gr, 'bestanden': (ds ?? 0) <= gr && dz <= gr, 'warum': ?b['warum']});
  }
  return {
    'bestanden': faelle.isNotEmpty && faelle.every((x) => x['bestanden']), 'grenze_db': .05, 'faelle': faelle, 'ausgelassen': ohne, //
    'bedeutung': 'simuliert gegen simuliert (Hornresp 60.90), keine Messung',
  };
}

Json eingabeSchema(String name) {
  final p = befehlstabelle[name]!.$2;
  return {
    'type': 'object', 'additionalProperties': false, 'required': [for (final e in p.entries) if (e.value.pflicht) e.key], //
    'properties': {for (final e in p.entries) e.key: {...e.value.schema, 'description': e.value.text, 'default': ?e.value.standard}},
  };
}

Json befehlsvertrag() => {
      'vertrag': vertrag, 'kern': kern, 'entwurfsformat': format, //
      'befehle': {for (final e in befehlstabelle.entries) e.key: {'beschreibung': e.value.$1, 'schreibt_dateien': e.value.$3, 'eingabe': eingabeSchema(e.key)}},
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
  final (_, ps, _) = befehlstabelle[name] ?? (throw Fehler('Befehl "$name" gibt es nicht. Moeglich: ${befehlstabelle.keys.join(', ')}'));
  final a = {for (final e in (angaben ?? const {}).entries) if (e.value != null) e.key as String: e.value}, fremd = [for (final k in a.keys) if (!ps.containsKey(k)) k]..sort();
  if (fremd.isNotEmpty) throw Fehler('$name: unbekannte Angaben ${fremd.join(', ')}. Moeglich: ${ps.isEmpty ? 'keine' : ps.keys.join(', ')}');
  for (final MapEntry(key: k, value: p) in ps.entries) {
    if (a[k] case final v?) {
      if (!_typOk(v, p.schema)) throw Fehler('$name: $k passt nicht (${p.text}).${p.schema['enum'] is List ? ' Moeglich: ${(p.schema['enum'] as List).join(', ')}.' : ''}');
      if (p.schema['type'] == 'integer') {
        a[k] = (v as num).toInt();
        if (a[k] < 1) throw Fehler('$name: $k muss mindestens 1 sein');
      }
    } else if (p.pflicht) {
      throw Fehler('$name: $k fehlt (${p.text})');
    } else {
      a[k] = p.standard;
    }
  }
  Json entwurf() => ladeEntwurf(a['entwurf']);
  Json umbenannt(Json d) => a['name'] == null ? d : pruefe({...d, 'name': a['name']});
  switch (name) {
    case 'typen':
      return _typen(a['typ']);
    case 'treiber_suchen':
      final (:an, :aus) = _sucheTreiber(a, text: a['text'], blatt: a['art'] == 'alle' ? null : a['art'], rechenbar: a['nur_rechenbare'], regeln: [for (final r in a['regeln'] ?? const []) _regel(r, _treiberfelder)]);
      return {'gefunden': an.length, 'treiber': [for (final t in an.take(a['anzahl'])) t.kurz()], 'herkunft': 'Datenblatt', if (aus > 0) 'hinweis': _abgeschaltet(aus)};
    case 'treiberauswahl':
      return _treiberauswahl(a);
    case 'treiber_zeigen':
      final t = treiberdb.finde(a['name']), r = <String, dynamic>{...t.kurz(), 'in_der_suche': t.inSuche(ladeTreiberauswahl()), 'einbau': t.einbau(), 'herkunft': 'Datenblatt'};
      try {
        r['drv'] = t.drv();
      } on Fehler catch (e) {
        r['nicht_rechenbar'] = e.text;
      }
      return r;
    case 'entwurf_neu':
      return _gespeichert(pruefe(setze(neu(a['name'], a['typ'], treiberdb.finde(a['treiber']).drv()), (a['setze'] as Map?)?.cast())), a);
    case 'entwurf_aendern':
      final d = entwurf(), alt = d['drv'];
      if (a['treiber'] != null) d['drv'] = <String, dynamic>{...treiberdb.finde(a['treiber']).drv(), 'n': alt['n'], 'wiring': alt['wiring']};
      if (a['name'] != null) d['name'] = a['name'];
      return _gespeichert(pruefe(setze(d, (a['setze'] as Map?)?.cast())), a);
    case 'entwuerfe':
      final x = entwurfsliste();
      return {'entwuerfe': x.entwuerfe, 'ordner': x.ordner};
    case 'rechnen':
      return _rechnen(a);
    case 'vergleichen':
      return _vergleichen(a);
    case 'varianten':
      return _varianten(a);
    case 'treiber_finden':
      return _treiberFinden(a);
    case 'hornresp_lesen':
      final p = a['datei'] as String, x = hr.leseHornresp(_lies(p), name: a['name'], dateiname: p.split(RegExp(r'[/\\]')).last.replaceFirst(RegExp(r'\.[^.]*$'), ''), rohr: a['rueckkammer'] == 'rohr', endstufe: a['endstufe']);
      return _gespeichert(x.entwurf, a, {'hinweise': x.hinweise});
    case 'hornresp_schreiben':
      final d = entwurf(), x = hr.schreibeHornresp(d);
      return {'datei': schreibe(pfad(datenOrdner, 'export', '${dateiname(d['name'])}.hornresp.txt'), [for (final c in x.text.runes) c < 256 ? c : 63]), 'hinweise': x.hinweise, 'art': art};
    case 'akabak_schreiben':
      final d = entwurf(), x = schreibeAkabak(d);
      return {'datei': schreibe(pfad(datenOrdner, 'export', '${dateiname(d['name'])}.akabak.txt'), x.text.codeUnits), 'hinweise': x.hinweise, 'art': art};
    case 'exportieren':
      return _exportieren(a);
    case 'projekt_laden':
      final r = projektLaden(Projekt.oeffne(a['projekt']), name: a['name'], ausMassen: a['aus_massen']);
      return {...r, if (a['speichern']) 'datei': speichereEntwurf(r['entwurf'], a['ueberschreiben'])};
    case 'projekt_eintragen':
      return _projektEintragen(a);
    case 'auswerten':
      return _auswerten(a);
    case 'auslegen':
      return _gespeichert(umbenannt(aus.auslegen(entwurf(), (a['ziel'] as num).toDouble())), a);
    case 'groesse_aendern':
      return _gespeichert(umbenannt(aus.skaliere(entwurf(), (a['faktor'] as num).toDouble())), a);
    case 'pruefen':
      return _pruefen();
    case 'entwurfsformat':
      return jsonSchema();
    case 'befehle':
      return befehlsvertrag();
  }
  throw StateError('Befehl $name steht in der Tabelle, ist aber nicht gebaut');
}
