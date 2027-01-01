/// Entwurf (JSON): anlegen, aendern, pruefen. Format hornlab-entwurf/1, Einheiten L, cm, cm², mm, g, mH, mm/N, W, V.
library;

import 'dart:math' as m;

import 'filter.dart';
import 'kanal.dart' show traktrixMin;
import 'netzbau.dart';
import 'tabellen.dart';
import 'text.dart';

const format = 'hornlab-entwurf/1';
const formen = ['con', 'exp', 'hyp', 'par', 'tra', 'os'];

/// Felder, die ganze Zahlen sind.
const ganz = {'np', 'fill', 'tap', 'tap1', 'tap2', 'art', 'f6', 'f7', 'n', 'iso', 'boxen', ..._nurAnAus};
const _nurAnAus = {'wirk', 'vl', 'zu'};

typedef Json = Map<String, dynamic>;

/// Verstaendliche Meldung fuer Menschen, kein Programmfehler.
class Fehler implements Exception {
  final String text;

  /// Das Feld gibt es gar nicht: gilt fuer alle Varianten, nicht nur fuer einen Wert.
  final bool feldFehlt;
  const Fehler(this.text, {this.feldFehlt = false});
  @override
  String toString() => text;
}

dynamic kopie(dynamic x) => switch (x) {
      Map() => <String, dynamic>{for (final e in x.entries) e.key as String: kopie(e.value)},
      List() => <dynamic>[for (final e in x) kopie(e)],
      _ => x,
    };

bool gleich(dynamic a, dynamic b) {
  if (a is Map && b is Map) return a.length == b.length && a.entries.every((e) => b.containsKey(e.key) && gleich(e.value, b[e.key]));
  if (a is List && b is List) return a.length == b.length && [for (var i = 0; i < a.length; i++) i].every((i) => gleich(a[i], b[i]));
  return a == b;
}

Never _typFehlt(Object? typ) => throw Fehler(meldung('Typ "{0}" gibt es nicht. Moeglich: {1}', [pyStr(typ), typen.keys.join(', ')]));

List<dynamic> standardSegs(List<(num, num, String)> l) => [for (final (s, w, f) in l) <String, dynamic>{'s': s, 'l': w, 'form': f}];

Json neu(String name, String typ, Map drv, [Map? env]) {
  final t = typen[typ] ?? _typFehlt(typ);
  return {
    'format': format,
    'name': name,
    'type': typ,
    'drv': <String, dynamic>{...drv, if (!drv.containsKey('n')) 'n': 1, if (!drv.containsKey('wiring')) 'wiring': 'parallel'},
    'env': <String, dynamic>{for (final e in envFelder.entries) e.key: e.value.standard, ...?env},
    typ: <String, dynamic>{
      for (final e in t.felder.entries) e.key: e.value.standard,
      if (t.segs != null) 'segs': standardSegs(t.segs!),
      if (t.segs2 != null) 'segs2': standardSegs(t.segs2!),
    },
  };
}

Json neuerFilter() => {
      'an': 1,
      'hp': <String, dynamic>{'f': 0, 'art': 'bu', 'n': 4, 'q': .71},
      'lp': <String, dynamic>{'f': 0, 'art': 'lr', 'n': 4, 'q': .71},
      'eq': <dynamic>[],
      'lt': <String, dynamic>{for (final e in ltFelder.entries) e.key: e.value.standard},
      'gain': 0,
    };

/// Freiwillige Zusaetze mit ihren Standardwerten einsetzen, damit man sie per Pfad setzen kann. pruefe() laesst Wirkungsloses wieder weg.
void _mitZusatz(Json d) {
  void dazu(dynamic o, Map<String, Feld>? z) {
    if (o is Map && z != null) for (final e in z.entries) o.putIfAbsent(e.key, () => e.value.standard);
  }

  final typ = d['type'];
  dazu(d['drv'], drvZusatz);
  dazu(d['env'], envZusatz);
  dazu(d[typ], typZusatz[typ]);
  final e = d['env'];
  if (e is Map) {
    final f = neuerFilter(), alt = e['filter'];
    if (alt is Map) {
      for (final k in alt.keys) f[k as String] = f[k] is Map && alt[k] is Map ? <String, dynamic>{...f[k] as Map, ...alt[k] as Map} : alt[k];
    }
    e['filter'] = f;
    e.putIfAbsent('passiv', () => <dynamic>[]);
  }
}

/// Felder, die in einem Abschnitt fehlen duerfen und trotzdem gesetzt werden koennen.
const _segFrei = {'t', 'fr', 'fa', 'von'};

bool _istZusatz(String pfad) {
  final t = pfad.split('.');
  if (t.length < 2) return false;
  if (t[0] == 'env') return envZusatz.containsKey(t[1]) || t[1] == 'filter' || t[1] == 'passiv';
  return t[0] == 'drv' ? drvZusatz.containsKey(t[1]) : typZusatz[t[0]]?.containsKey(t[1]) ?? false;
}

void _setzeVirtuell(Json d, String pfad, double wert) {
  final [typ, k] = pfad.split('.');
  final b = d[typ] as Map;
  if (k == 'fb') {
    if (wert <= 0) throw Fehler(meldung('Abstimmung muss groesser als 0 Hz sein'));
    final v = portKammer(d), lp = portlaenge(d, wert);
    if (lp < .5) {
      throw Fehler(meldung('{0} Hz geht mit {1} x {2} cm Port in {3} L nicht: der Port waere kuerzer als 0,5 cm. Groesserer Port oder kleinere Abstimmung.', [g6(wert), b['np'], portmass(b), g6(v)]));
    }
    b['lp'] = lp;
  } else if (wert <= 0) {
    throw Fehler(meldung('{0} muss groesser als 0 sein', [pfad]));
  } else if (k == 'length') {
    final segs = b['segs'] as List, q = wert / segs.fold<num>(0, (a, s) => a + (s['l'] as num));
    for (final s in segs) s['l'] = s['l'] * q;
  } else {
    final segs = b['segs'] as List, a0 = b['a0'] as num, e = segs.last['s'] as num;
    if ((e / a0 - 1).abs() < 1e-9) throw Fehler(meldung('Mundflaeche skalieren geht nur, wenn Anfang und Ende verschieden sind. Setze die Abschnitte einzeln.'));
    final q = m.log(wert / a0) / m.log(e / a0);
    for (final s in segs) {
      s['s'] = a0 * m.pow(s['s'] / a0, q);
      if (s['von'] is num && s['von'] > 0) s['von'] = a0 * m.pow(s['von'] / a0, q);
    }
  }
}

/// Werte per Pfad setzen ("br.vb": 80, "horn.segs.1.l": 90, "br.fb": 45). Gibt eine Kopie zurueck.
Json setze(Json d0, Map<String, dynamic>? werte) {
  final d = kopie(d0) as Json;
  if (werte == null) return d;
  if (werte.keys.any(_istZusatz)) _mitZusatz(d);
  // Wer nur den Durchmesser setzt, will einen runden Port
  for (final t in const ['br', 'bp']) {
    if (d['type'] == t && werte.containsKey('$t.d') && !werte.containsKey('$t.pb') && !werte.containsKey('$t.ph')) (d[t] as Map)..remove('pb')..remove('ph');
  }
  final spaeter = <(String, double)>[];
  for (final MapEntry(key: pfad, value: w) in werte.entries) {
    final teile = pfad.split('.');
    if (typen.containsKey(teile[0]) && teile[0] != d['type']) throw Fehler(meldung('"{0}" passt nicht: der Entwurf ist vom Typ {1}', [pfad, d['type']]), feldFehlt: true);
    if (virtuell.containsKey(pfad)) {
      if (w is! num || !w.isFinite) throw Fehler(meldung('{0} ist keine Zahl: {1}', [pfad, pyRepr(w)]));
      spaeter.add((pfad, w.toDouble()));
      continue;
    }
    Never gibtsNicht() => throw Fehler(meldung('Feld "{0}" gibt es in diesem Entwurf nicht. Felder zeigt der Befehl "types".', [pfad]), feldFehlt: true);
    int stelle(List l, String k) {
      var i = int.tryParse(k) ?? gibtsNicht();
      if (i < 0) i += l.length;
      return i < 0 || i >= l.length ? gibtsNicht() : i;
    }

    dynamic o = d;
    for (final t in teile.take(teile.length - 1)) {
      if (o is List) {
        o = o[stelle(o, t)];
      } else if (o is Map && o.containsKey(t)) {
        o = o[t];
      } else {
        gibtsNicht();
      }
    }
    final k = teile.last;
    if (o is List) {
      o[stelle(o, k)] = kopie(w);
    } else if (o is Map && (o.containsKey(k) || _segFrei.contains(k) && teile.length == 4 && teile[1].startsWith('segs'))) {
      o[k] = kopie(w);
    } else {
      gibtsNicht();
    }
  }
  // Laenge und Mund vor der Abstimmung, die braucht das endgueltige Volumen
  for (final (p, w) in spaeter) if (!p.endsWith('.fb')) _setzeVirtuell(d, p, w);
  for (final (p, w) in spaeter) if (p.endsWith('.fb')) _setzeVirtuell(d, p, w);
  return d;
}

num _feld(Map o, String k, Feld s, String wo) {
  final v = o.containsKey(k) ? o[k] : s.standard;
  if (v == null) throw Fehler(meldung('{0}.{1} ({2}) fehlt', [wo, k, meldung(s.name)]));
  if (v is! num || !v.isFinite) throw Fehler(meldung('{0}.{1} ist keine Zahl: {2}', [wo, k, pyRepr(v)]));
  if (!(s.min <= v && v <= s.max)) throw Fehler(meldung('{0}.{1} = {2} {3} liegt ausserhalb von {4} bis {5}', [wo, k, g6(v), s.einheit, g6(s.min), g6(s.max)]));
  if (ganz.contains(k)) {
    if (v != v.truncateToDouble()) throw Fehler(meldung('{0}.{1} muss ganzzahlig sein', [wo, k]));
    return v.toInt();
  }
  return v;
}

void _fremd(Map o, Set<String> erlaubt, String wo) {
  final f = [for (final k in o.keys) if (!erlaubt.contains(k)) '$k']..sort();
  if (f.isNotEmpty) throw Fehler(meldung('Unbekannte Felder in {0}: {1}', [wo, f.join(', ')]));
}

int _schalter(Object? v, String wo) => switch (v) {
      true => 1,
      false => 0,
      num() when v == 0 || v == 1 => v.toInt(),
      _ => throw Fehler(meldung('{0} muss 0 oder 1 sein', [wo])),
    };

Json _pruefeFilter(Object? x) {
  const wo = 'env.filter';
  if (x is! Map) throw Fehler(meldung('{0} muss ein JSON-Objekt sein', [wo]));
  _fremd(x, {'an', 'hp', 'lp', 'eq', 'lt', 'gain'}, wo);
  final std = neuerFilter();
  Json pass(String k) {
    final p = x[k] ?? std[k];
    if (p is! Map) throw Fehler(meldung('{0}.{1} muss ein JSON-Objekt sein', [wo, k]));
    _fremd(p, {...passFelder.keys, 'art'}, '$wo.$k');
    final art = p['art'] ?? std[k]['art'];
    if (!filterArten.containsKey(art)) throw Fehler(meldung('{0}.{1}.art: moeglich sind {2}', [wo, k, filterArten.keys.join(', ')]));
    final f = _feld(p, 'f', passFelder['f']!, '$wo.$k'), n = _feld(p, 'n', passFelder['n']!, '$wo.$k'), ordnungen = filterArten[art]!.$2;
    if (f > 0 && !ordnungen.contains(n)) throw Fehler(meldung('{0}.{1}.n: bei {2} moeglich sind {3}', [wo, k, filterArten[art]!.$1, ordnungen.join(', ')]));
    return {'f': f, 'art': art, 'n': n, 'q': _feld(p, 'q', passFelder['q']!, '$wo.$k')};
  }

  final eq = x['eq'] ?? const [], lt = x['lt'] ?? const {};
  if (eq is! List || eq.length > 10) throw Fehler(meldung('{0}.eq: Liste mit hoechstens 10 Baendern erwartet', [wo]));
  if (lt is! Map) throw Fehler(meldung('{0}.lt muss ein JSON-Objekt sein', [wo]));
  _fremd(lt, ltFelder.keys.toSet(), '$wo.lt');
  return {
    'an': _schalter(x['an'] ?? 1, '$wo.an'),
    'hp': pass('hp'),
    'lp': pass('lp'),
    'eq': [
      for (final (i, b) in eq.indexed)
        () {
          final w = '$wo.eq.$i';
          if (b is! Map) throw Fehler(meldung('{0} muss ein JSON-Objekt sein', [w]));
          _fremd(b, {...eqFelder.keys, 'art'}, w);
          final art = b['art'] ?? 'glocke';
          if (!const ['glocke', 'tief', 'hoch'].contains(art)) throw Fehler(meldung('{0}.art: moeglich sind glocke, tief, hoch', [w]));
          return <String, dynamic>{'art': art, for (final e in eqFelder.entries) e.key: _feld(b, e.key, e.value, w)};
        }(),
    ],
    'lt': <String, dynamic>{for (final e in ltFelder.entries) e.key: e.key == 'an' ? _schalter(lt['an'] ?? 0, '$wo.lt.an') : _feld(lt, e.key, e.value, '$wo.lt')},
    'gain': _feld(x, 'gain', const Feld('Verstaerkung', 'dB', -40, 40, 0), wo),
  };
}

List<Json> _pruefeWeiche(Object? x) {
  const wo = 'env.passiv';
  if (x is! List || x.length > 8) throw Fehler(meldung('{0}: Liste mit hoechstens 8 Bauteilen erwartet, von der Endstufe zur Box', [wo]));
  return [
    for (final (i, e) in x.indexed)
      () {
        final w = '$wo.$i';
        if (e is! Map) throw Fehler(meldung('{0} muss ein JSON-Objekt sein', [w]));
        _fremd(e, {...weichenFelder.keys, 'wo', 'innen'}, w);
        final lage = e['wo'] ?? 's', innen = e['innen'] ?? 'r';
        if (lage != 's' && lage != 'p') throw Fehler(meldung('{0}.wo: s = in Reihe zur Box, p = parallel zur Box', [w]));
        if (innen != 'r' && innen != 'p') throw Fehler(meldung('{0}.innen: r = untereinander in Reihe, p = parallel', [w]));
        return <String, dynamic>{'wo': lage, 'innen': innen, for (final k in weichenFelder.entries) k.key: _feld(e, k.key, k.value, w)};
      }(),
  ];
}

/// Vollstaendig und plausibel? Gibt eine bereinigte Kopie zurueck. Unbekannte Felder in drv, env und im Typblock sind ein Fehler.
Json pruefe(Object? ein) {
  if (ein is! Map) throw Fehler(meldung('Der Entwurf muss ein JSON-Objekt sein'));
  Map d = ein;
  if (d.containsKey('design') && d.containsKey('app')) {
    final x = d['design'];
    if (x is! Map) throw Fehler(meldung('Der Entwurf muss ein JSON-Objekt sein'));
    d = x;
  }
  if (d.containsKey('format') && d['format'] != format) throw Fehler(meldung('Unbekanntes Format {0}, erwartet {1}', [pyRepr(d['format']), format]));
  final typ = d['type'], T = typen[typ] ?? _typFehlt(typ);
  typ as String;
  for (final teil in ['drv', typ]) if (d[teil] is! Map) throw Fehler(meldung('Der Teil "{0}" fehlt im Entwurf', [teil]));
  final envEin = d['env'] ?? const {}, drvEin = d['drv'] as Map, bEin = d[typ] as Map;
  if (envEin is! Map) throw Fehler(meldung('Der Teil "env" muss ein JSON-Objekt sein'));
  final tz = typZusatz[typ] ?? const <String, Feld>{};
  _fremd(bEin, {...T.felder.keys, ...tz.keys, if (T.segs != null) 'segs', if (T.segs2 != null) 'segs2'}, typ);
  _fremd(envEin, {...envFelder.keys, ...envZusatz.keys, 'filter', 'passiv'}, 'env');
  _fremd(drvEin, {...drvFelder.keys, ...drvZusatz.keys, 'wiring', 'label', 'quelle', 'xmax_art'}, 'drv');

  Json block(Map o, Map<String, Feld> felder, String wo) => {for (final e in felder.entries) e.key: _feld(o, e.key, e.value, wo)};
  void zusatz(Json ziel, Map o, Map<String, Feld> felder, String wo) {
    for (final e in felder.entries) {
      if (!o.containsKey(e.key) || o[e.key] == null) continue;
      final v = _nurAnAus.contains(e.key) ? _schalter(o[e.key], '$wo.${e.key}') : _feld(o, e.key, e.value, wo);
      if (v != e.value.standard) ziel[e.key] = v;
    }
  }

  final nm = d['name'], drv = block(drvEin, drvFelder, 'drv'), wiring = drvEin.containsKey('wiring') ? drvEin['wiring'] : 'parallel';
  if (wiring != 'parallel' && wiring != 'seriell') throw Fehler(meldung('drv.wiring muss parallel oder seriell sein'));
  drv['wiring'] = wiring;
  final q = drvEin['quelle'];
  if (q != null && (q is! Map || q['hinweise'] != null && (q['hinweise'] is! List || (q['hinweise'] as List).any((x) => x is! String))) ||
      ['label', 'xmax_art'].any((k) => drvEin[k] != null && drvEin[k] is! String)) {
    throw Fehler(meldung('drv.label und drv.xmax_art muessen Text sein, drv.quelle ein JSON-Objekt'));
  }
  for (final k in ['label', 'quelle', 'xmax_art']) if (drvEin.containsKey(k)) drv[k] = kopie(drvEin[k]);
  zusatz(drv, drvEin, drvZusatz, 'drv');
  final env = block(envEin, envFelder, 'env');
  zusatz(env, envEin, envZusatz, 'env');
  if (!env.containsKey('raumf')) env.remove('raumd');
  if (envEin['filter'] != null) {
    final f = _pruefeFilter(envEin['filter']);
    if (filterWirkt(f)) env['filter'] = f;
  }
  if (envEin['passiv'] != null) {
    final p = _pruefeWeiche(envEin['passiv']);
    if (p.any((e) => e['r'] > 0 || e['l'] > 0 || e['c'] > 0)) env['passiv'] = p;
  }

  final b = block(bEin, T.felder, typ);
  zusatz(b, bEin, tz, typ);
  if (b.containsKey('pb') != b.containsKey('ph') && tz.containsKey('pb')) throw Fehler(meldung('Ein eckiger Port braucht Breite und Hoehe: {0}.pb und {0}.ph beide setzen', [typ]));
  if (!b.containsKey('pa')) b.removeWhere((k, _) => k == 'pl' || k == 'pq');
  for (final liste in [if (T.segs != null) 'segs', if (T.segs2 != null) 'segs2']) {
    final ss = bEin[liste];
    if (ss is! List || ss.isEmpty || ss.length > 12) throw Fehler(meldung('{0}.{1} braucht 1 bis 12 Abschnitte', [typ, liste]));
    b[liste] = [
      for (final (i, s) in ss.indexed)
        () {
          final wo = '$typ.$liste.$i';
          if (s is! Map || s.keys.any((k) => k != 'form' && !segFelder.containsKey(k) && !segZusatz.containsKey(k))) {
            throw Fehler(meldung('{0}: erlaubt sind s (Endflaeche cm²), l (Laenge cm), form, t (nur hyp), fr und fa (Daemmstoff), von (Anfangsflaeche nach einem Sprung)', [wo]));
          }
          final form = s.containsKey('form') ? s['form'] : 'con';
          if (!formen.contains(form)) throw Fehler(meldung('{0}.form: moeglich sind {1}', [wo, formen.join(', ')]));
          final fr = s['fr'], mitFr = fr != null && fr != 0 && fr != false && fr != '';
          final von = s['von'] == null ? 0 : _feld(s, 'von', segZusatz['von']!, wo);
          return <String, dynamic>{
            if (form == 'hyp') 't': _feld(s, 't', segFelder['t']!, wo),
            if (mitFr) 'fr': _feld(s, 'fr', segFelder['fr']!, wo),
            if (mitFr) 'fa': _feld(s, 'fa', segFelder['fa']!, wo),
            's': _feld(s, 's', segFelder['s']!, wo),
            'l': _feld(s, 'l', segFelder['l']!, wo),
            'form': form,
            if (von > 0) 'von': von,
          };
        }(),
    ];
  }
  if ((b['fr'] ?? 0) != 0 && (b['fill'] ?? 0) != 0) throw Fehler(meldung('{0}: entweder fr (Stoffwert) oder fill (Schaetzung) angeben, nicht beides', [typ]));
  if (T.segs != null) {
    final n = (b['segs'] as List).length;
    if (typ == 'od' && b['tap'] >= n) throw Fehler(meldung('od.tap muss vor dem letzten Abschnitt liegen'));
    if (typ == 'th' && !(b['tap1'] < b['tap2'] && b['tap2'] <= n)) throw Fehler(meldung('th: tap1 < tap2 <= Anzahl der Abschnitte'));
    if (typ == 'ch' && b['tap'] >= n) throw Fehler(meldung('ch.tap muss vor dem letzten Abschnitt liegen'));
    if (typ == 'ch' && b['ap'] > 0 && !(b['vtc'] > 0)) throw Fehler(meldung('ch.ap braucht eine Vorkammer ch.vtc'));
    if (typ == 'ph' && n != 4) throw Fehler(meldung('ph braucht genau 4 Abschnitte (S1 bis S5)'));
  }
  final name = nm == null || nm == '' || nm == 0 || nm == false ? 'ohne Namen' : pyStr(nm);
  return {'format': format, 'name': kuerze(name, 80), 'type': typ, 'drv': drv, 'env': env, typ: b};
}

/// Nutzt der Entwurf etwas, das das Python-hornlab nicht kennt?
List<String> zusaetze(Json d) {
  final typ = d['type'] as String, b = d[typ] as Map, e = d['env'] as Map, D = d['drv'] as Map;
  return [
    for (final k in drvZusatz.keys) if (D.containsKey(k)) 'drv.$k',
    for (final k in [...envZusatz.keys, 'filter', 'passiv']) if (e.containsKey(k)) 'env.$k',
    for (final k in (typZusatz[typ] ?? const {}).keys) if (b.containsKey(k)) '$typ.$k',
    for (final l in ['segs', 'segs2'])
      for (final (i, s) in ((b[l] ?? const []) as List).indexed) ...[if (s['von'] != null) '$typ.$l.$i.von', if (s['form'] == 'tra' || s['form'] == 'os') '$typ.$l.$i.form ${s['form']}'],
  ];
}

/// Traktrix-Abschnitte, die kuerzer sind als die Form es zulaesst: (Liste, Nummer ab 1, Mindestlaenge cm).
List<(String, int, double)> zuKurzeTraktrix(Json d) {
  final b = d[d['type']] as Map, out = <(String, int, double)>[];
  for (final (li, anf) in [('segs', 'a0'), ('segs2', 'a5')]) {
    var a = (b[anf] as num? ?? 0).toDouble();
    for (final (i, s) in ((b[li] ?? const []) as List).indexed) {
      final A = (s['von'] as num? ?? a).toDouble(), e = (s['s'] as num).toDouble();
      if (s['form'] == 'tra') {
        final k = traktrixMin(A / 1e4, e / 1e4) * 100;
        if (s['l'] < k * .999) out.add((li, i + 1, k));
      }
      a = e;
    }
  }
  return out;
}

/// Das Entwurfsformat als JSON-Schema, aus denselben Tabellen wie pruefe(). Beschreibt die geschriebene Datei.
/// Regeln zwischen Feldern (z. B. tap1 < tap2) prueft nur pruefe().
Json jsonSchema() {
  Json feld(String k, Feld s) => {
        'type': ganz.contains(k) ? 'integer' : 'number', 'minimum': s.min, 'maximum': s.max,
        'description': meldung(s.name) + (s.einheit.isEmpty ? '' : ' [${s.einheit}]'), if (s.standard != null) 'default': s.standard, //
      };
  Json block(Map<String, Feld> felder, {Map<String, dynamic> dazu = const {}, Set<String> frei = const {}, Map<String, Feld> zusatz = const {}, Map<String, dynamic> zusatz2 = const {}}) {
    final ps = <String, dynamic>{for (final e in felder.entries) e.key: feld(e.key, e.value), ...dazu};
    return {
      'type': 'object',
      'properties': {...ps, for (final e in zusatz.entries) e.key: feld(e.key, e.value), ...zusatz2},
      'required': [for (final k in ps.keys) if (!frei.contains(k)) k],
      'additionalProperties': false,
    };
  }

  const text = {'type': 'string'}, schalter = {'type': 'integer', 'enum': [0, 1]};
  Json art(Iterable<String> w, [String? b]) => {'enum': w.toList(), 'description': ?(b == null ? null : meldung(b))};
  Json liste(int n, int x) => {'type': 'array', 'items': {r'$ref': r'#/$defs/abschnitt'}, 'minItems': n, 'maxItems': x};
  final pass = block(passFelder, dazu: {'art': art(filterArten.keys, 'bu Butterworth, lr Linkwitz-Riley, be Bessel, q eigene Guete')});
  final filter = {
    'type': 'object', 'additionalProperties': false, 'required': ['an', 'hp', 'lp', 'eq', 'lt', 'gain'], 'description': meldung('Aktive Filter vor der Endstufe'), //
    'properties': {
      'an': schalter, 'hp': pass, 'lp': pass,
      'eq': {'type': 'array', 'maxItems': 10, 'items': block(eqFelder, dazu: {'art': art(['glocke', 'tief', 'hoch'])})},
      'lt': block({for (final e in ltFelder.entries) if (e.key != 'an') e.key: e.value}, dazu: {'an': schalter}),
      'gain': {'type': 'number', 'minimum': -40, 'maximum': 40, 'description': '${meldung('Verstaerkung')} [dB]'}, //
    },
  };
  final passiv = {
    'type': 'array', 'maxItems': 8, 'description': meldung('Passive Weiche, Bauteile von der Endstufe zur Box'),
    'items': block(weichenFelder, dazu: {'wo': art(['s', 'p'], 's = in Reihe zur Box, p = parallel'), 'innen': art(['r', 'p'], 'R, L, C untereinander in Reihe oder parallel')}), //
  };
  return {
    r'$schema': 'https://json-schema.org/draft/2020-12/schema',
    'title': meldung('Entwurf des Open Horn Designers'),
    r'$comment': format,
    'description': meldung('Ein 1D-Entwurf. Der Block mit dem Namen des Typs enthaelt das Gehaeuse. Andere Felder auf oberster Ebene sind erlaubt und werden uebergangen.'),
    'type': 'object',
    'required': ['format', 'name', 'type', 'drv', 'env'],
    'properties': {
      'format': {'const': format},
      'name': {...text, 'minLength': 1, 'maxLength': 80},
      'type': {'enum': typen.keys.toList()},
      'drv': block(drvFelder,
          dazu: {'wiring': art(['parallel', 'seriell']), 'label': text, 'xmax_art': text, 'quelle': {'type': 'object', 'properties': {'hinweise': {'type': 'array'}}}},
          frei: {'label', 'xmax_art', 'quelle'}, zusatz: drvZusatz),
      'env': block(envFelder, zusatz: envZusatz, zusatz2: {'filter': filter, 'passiv': passiv}),
    },
    'allOf': [
      for (final t in typen.keys)
        {'if': {'properties': {'type': {'const': t}}}, 'then': {'required': [t], 'properties': {t: {r'$ref': '#/\$defs/$t'}}}},
    ],
    r'$defs': {
      'abschnitt': block(segFelder, dazu: {'form': art(formen, 'Verlauf: konisch, exponentiell, hyperbolisch (mit t), parabolisch, Traktrix, OS-Waveguide')}, frei: {'t', 'fr', 'fa'}, zusatz: segZusatz),
      for (final e in typen.entries)
        e.key: {
          ...block(e.value.felder,
              dazu: {if (e.value.segs != null) 'segs': e.key == 'ph' ? liste(4, 4) : liste(1, 12), if (e.value.segs2 != null) 'segs2': liste(1, 12)}, zusatz: typZusatz[e.key] ?? const {}),
          'title': meldung(e.value.name),
        },
    },
  };
}
