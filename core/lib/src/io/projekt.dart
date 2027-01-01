/// Anschluss an die gemeinsame Projektdatei einer Box (*.projekt.json der Werkzeugkette).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import '../entwurf.dart';
import '../netzbau.dart';
import '../tabellen.dart';
import '../text.dart';
import '../treiber.dart';
import 'ablage.dart';

/// Liegt neben der Projektdatei.
const _ordner = 'gehaeuse_1d';

/// Die Projektdatei lesen auch andere Programme, dort behalten die Kennzahlen ihre Namen.
const _projektnamen = {
  'reference_level_db': 'bezugspegel_db', 'ripple_db': 'welligkeit_db', 'max_spl_at_hz': 'max_spl_bei_hz', 'z_min_at_hz': 'z_min_bei_hz', 'air_volume_l': 'luftvolumen_l', 'v_max_at_hz': 'v_max_bei_hz', //
};

/// Wert mit oder ohne Herkunft ({"wert", "art", "quelle"}).
dynamic wertVon(dynamic v) => v is Map && v.containsKey('wert') ? v['wert'] : v;
bool _an(dynamic x) => !(x == null || x == false || x == 0 || x == '' || x is Map && x.isEmpty || x is List && x.isEmpty);
bool _anders(num a, num b) => (a - b).abs() > 1e-3 * m.max(a.abs(), b.abs());
double _portS(Map b) => zahl(b, 'np') * m.pi * zahl(b, 'd') * zahl(b, 'd') / 4;

final class Projekt {
  final String datei;
  final Json d;
  Projekt._(this.datei, this.d);

  factory Projekt.oeffne(String p) {
    final Object? x;
    try {
      x = jsonDecode(File(p).readAsStringSync());
    } on FileSystemException catch (e) {
      throw Fehler(meldung('{0} nicht lesbar: {1}', [p, e.osError?.message ?? e.message]));
    } on FormatException {
      throw Fehler(meldung('{0} nicht lesbar: {1}', [p, meldung('kein gültiges JSON')]));
    } on ArgumentError {
      throw Fehler(meldung('{0} nicht lesbar: {1}', [p, meldung('ungültiger Pfad')]));
    }
    if (x is! Map || !x.containsKey('projekt')) throw Fehler(meldung('{0} ist keine Projektdatei (das Feld projekt fehlt)', [p]));
    if (x['format'] != 1) throw Fehler(meldung('{0}: Projektdatei im Format {1} kann dieses Programm nicht lesen, erwartet 1', [p, pyStr(x['format'])]));
    final r = Projekt._(File(p).absolute.uri.normalizePath().toFilePath(), x as Json);
    if (!r.hat('tt')) throw Fehler(meldung('{0}: treiber.tt fehlt, ohne Tieftöner gibt es nichts zu rechnen', [p]));
    return r;
  }

  bool hat(String teil) => _an((teil == 'tt' || teil == 'hf' ? d['treiber'] ?? const {} : d)[teil]);
  dynamic get(String punktpfad) {
    dynamic x = d;
    for (final k in punktpfad.split('.')) {
      if (x is! Map || !x.containsKey(k)) return null;
      x = x[k];
    }
    return x;
  }

  num? w(String p) => wertVon(get(p)) as num?;
  File neben(String rel) => File(File(datei).parent.uri.resolveUri(Uri.file(rel)).toFilePath());

  /// Treiber aus der Datenbank, Werte der Projektdatei gehen vor.
  ({Datenblatt? blatt, Json einbau, Lem lem, Json eintrag}) treiber(String rolle) {
    final t = d['treiber'][rolle] as Json;
    Datenblatt? b;
    try {
      b = treiberdb.finde(t['db'] as String);
    } on Fehler catch (_) {}
    final einbau = b?.einbau() ?? <String, dynamic>{}, l = b?.lem((t['mmd_luftlast_seiten'] ?? 1) as num) ?? (werte: <String, double?>{}, abgeleitet: <String, dynamic>{});
    for (final e in ((t['werte'] ?? const {}) as Map).entries) {
      if (const ['korb_mm', 'lochkreis_mm', 'ausschnitt_mm', 'tiefe_mm', 'flansch_mm', 'eigenvolumen_l'].contains(e.key)) {
        einbau[e.key as String] = wertVon(e.value);
      } else if (wertVon(e.value) case final num? x) {
        l.werte[e.key as String] = x?.toDouble();
      }
    }
    return (blatt: b, einbau: einbau, lem: l, eintrag: t);
  }

  /// Ein Waveguide zieht Luft vom Kasten ab. Dieses Volumen rechnet bisher nur die Werkzeugkette.
  bool get mitWaveguide => hat('horn');

  /// Nettovolumen (L) und Abstimmung (Hz), so gerechnet wie in der Werkzeugkette. null = nicht bekannt.
  ({double? netto, double? fb}) get abgeleitet {
    final k = d['kasten'] as Map?;
    if (k == null || !_an(k['aussen_mm']) || k['wand_mm'] == null || mitWaveguide) return (netto: null, fb: null);
    double z(dynamic x) => (wertVon(x) as num? ?? 0).toDouble();
    final t = z(k['wand_mm']), a = [for (final x in wertVon(k['aussen_mm']) as List) (x as num).toDouble()];
    var v = (a[0] - 2 * t) * (a[1] - 2 * t) * (a[2] - 2 * t) / 1e6;
    final po = k['port'] as Map?, b = po == null ? 0.0 : z(po['breite_mm']), h = po == null ? 0.0 : z(po['hoehe_mm']), l = po == null ? 0.0 : z(po['laenge_mm']);
    if (_an(po)) v -= b * h * (l - z(po!['luft_abzug_mm'])) / 1e6 + z(po['wand_l']);
    v -= z(treiber('tt').einbau['eigenvolumen_l']) * z(get('treiber.tt.anzahl') ?? 1) + z(k['streben_l']);
    if (hat('hf')) v -= z(treiber('hf').einbau['eigenvolumen_l']);
    if (!_an(po) || v <= 0) return (netto: v, fb: null);
    final s = b * h * 1e-6;
    return (netto: v, fb: 343 / (2 * m.pi) * m.sqrt(s / (v * 1e-3 * (l * 1e-3 + 1.7 * m.sqrt(s / m.pi)))));
  }

  /// Port des Projekts: Flaeche cm², Laenge cm.
  ({double s, double l})? get port {
    final po = get('kasten.port');
    if (!_an(po)) return null;
    double z(String k) => (wertVon(po[k]) as num).toDouble();
    return (s: z('breite_mm') * z('hoehe_mm') / 100, l: z('laenge_mm') / 10);
  }

  double? get ql => w('pegel.ql')?.toDouble();
  double? get umax => rund(w('pegel.verstaerker_spitze_v') == null ? null : w('pegel.verstaerker_spitze_v')! / m.sqrt2, 4);

  Json drv() {
    final t = treiber('tt'), e = t.eintrag;
    if (t.blatt case final b? when b.blatt != 'Konus' && b.blatt != 'Koax') throw Fehler(meldung('{0} ist kein Konustreiber ({1}) und laesst sich hier nicht rechnen', [b.id, b.blatt]));
    final D = drvAus(t.blatt?.id ?? e['db'] as String, t.lem, t.blatt == null ? meldung('Projektdatei') : '${t.blatt!.d['Quelle'] ?? ''}'), n = e['anzahl'] ?? 1;
    D
      ..['n'] = n
      ..['wiring'] = e['schaltung'] ?? 'parallel';
    final hin = D['quelle']['hinweise'] as List;
    if (n > 1 && !e.containsKey('schaltung')) hin.add(meldung('{0} Tieftöner: parallel angenommen. Sonst treiber.tt.schaltung auf seriell setzen.', [n]));
    for (final MapEntry(key: k, value: v) in ((e['werte'] ?? const {}) as Map).entries) {
      if (pflichtwerte.contains(k) || const ['Le', 'Xmax', 'AES'].contains(k)) {
        D['quelle']['abgeleitet'][k] = '${meldung('Projektdatei')}, ${v is Map && _an(v['art']) ? v['art'] : meldung('ohne Herkunft')}: ${v is Map ? v['quelle'] ?? '' : ''}';
      } else if (const ['Mms', 'fs', 'Qts'].contains(k)) {
        hin.add(meldung('treiber.tt.werte.{0} wird hier nicht benutzt, gerechnet wird mit Mmd, Cms und Rms.', [k]));
      }
    }
    return D;
  }

  void speichern() => schreibe(datei, const JsonEncoder.withIndent('  ').convert(d));
}

/// Geschlossen oder Bassreflex aus Nettovolumen und Port, mit Herkunft jedes Werts.
(Json, List<Json>) _ausMassen(Projekt p, String name) {
  if (p.mitWaveguide) {
    throw Fehler(meldung('In dieser Projektdatei steht ein Waveguide (horn). Sein Luftvolumen rechnet dieses Programm noch nicht, das Nettovolumen ist deshalb unbekannt. Lege den Entwurf mit new_design an und trage ihn mit save_to_project ein.'));
  }
  final vb = p.abgeleitet.netto;
  if (vb == null) {
    throw Fehler(meldung('In der Projektdatei stehen weder ein 1D-Entwurf (gehaeuse_1d) noch Kastenmaße (kasten.aussen_mm, wand_mm). Lege den Entwurf mit new_design an und trage ihn mit save_to_project ein.'));
  }
  if (vb <= 0) throw Fehler(meldung('Das Nettovolumen aus der Projektdatei ist {0} L. Kastenmaße und Abzüge prüfen.', [vb.toStringAsFixed(1)]));
  final drv = p.drv(), port = p.port, typ = port == null ? 'closed' : 'br', ql = p.ql, umax = p.umax;
  Json q(String pf) {
    final v = p.get(pf), mit = v is Map && v.containsKey('wert');
    return {'kind': mit ? v['art'] : null, 'source': mit ? v['quelle'] : null};
  }

  final werte = <String, dynamic>{'$typ.vb': vb};
  final her = <Json>[
    {'field': 'drv', 'value': drv['label'], 'kind': drv['quelle']['art'], 'source': drv['quelle']['text']},
    {'field': '$typ.vb', 'value': rund(vb), 'kind': 'geschaetzt', 'source': meldung('Innenmaß minus Port, Treiber und Streben')},
  ];
  if (port != null) {
    final dm = m.sqrt(4 * port.s / m.pi);
    werte.addAll({'br.np': 1, 'br.d': dm, 'br.lp': port.l});
    her.addAll([
      {'field': 'br.d', 'value': rund(dm), 'kind': null, 'source': meldung('kasten.port: {0} cm² als flächengleiches Rohr', [g6(port.s)])},
      {'field': 'br.lp', 'value': port.l, ...q('kasten.port.laenge_mm')},
    ]);
    if (ql != null) {
      werte['br.ql'] = ql;
      her.add({'field': 'br.ql', 'value': ql, ...q('pegel.ql')});
    }
  }
  if (umax != null) {
    werte['env.umax'] = umax;
    her.add({'field': 'env.umax', 'value': umax, ...q('pegel.verstaerker_spitze_v')});
  }
  return (pruefe(setze(neu(name, typ, drv), werte)), her);
}

/// Felder, in denen der Treiber des Entwurfs vom Projekt abweicht.
List<String> _treiberAnders(Json d, Projekt p) {
  final soll = pruefe(neu('x', 'closed', p.drv()))['drv'] as Json, ist = d['drv'] as Json;
  return [
    for (final k in drvFelder.keys) if (_anders(ist[k], soll[k])) k,
    for (final k in drvZusatz.keys) if (k != 'dt' && ist.containsKey(k)) k,
    if (ist['wiring'] != soll['wiring'] && soll['n'] > 1) 'wiring',
  ];
}

List<Json> _abweichungen(Projekt p, Json d) {
  final out = <Json>[], typ = d['type'] as String, b = d[typ] as Map;
  void dazu(String was, Object? e, Object? pr) => out.add({'what': was, 'design': e, 'project': pr});
  final k = _treiberAnders(d, p);
  if (k.isNotEmpty) dazu(meldung('Treiber'), meldung('{0} (anders: {1})', [d['drv']['label'] ?? meldung('eigener Treiber'), k.join(', ')]), p.get('treiber.tt.db'));
  if (typ == 'br' || typ == 'closed') {
    final netto = p.abgeleitet.netto, port = p.port;
    if (netto != null && _anders(b['vb'], netto)) dazu(meldung('Nettovolumen (L)'), rund(zahl(b, 'vb'), 2), rund(netto, 2));
    if (typ == 'br' && port != null) {
      if (_anders(_portS(b), port.s)) dazu(meldung('Portfläche (cm²)'), rund(_portS(b), 1), rund(port.s, 1));
      if (_anders(b['lp'], port.l)) dazu(meldung('Portlänge (mm)'), rund(zahl(b, 'lp') * 10, 1), rund(port.l * 10, 1));
    } else if (p.hat('kasten') && (typ == 'br') != (port != null)) {
      dazu('Port', typ == 'br', port != null);
    }
  }
  if (typ == 'br' && p.ql != null && _anders(b['ql'], p.ql!)) dazu(meldung('Undichtigkeit QL'), b['ql'], p.ql);
  if (p.umax != null && _anders(d['env']['umax'], p.umax!)) dazu(meldung('Endstufe (V effektiv)'), rund(zahl(d['env'], 'umax'), 2), rund(p.umax, 2));
  return out;
}

Json projektLaden(Projekt p, {String? name, bool ausMassen = false}) {
  final eins = p.d['gehaeuse_1d'], hin = <dynamic>[];
  final Json d;
  var her = <Json>[];
  if (_an(eins) && !ausMassen) {
    try {
      d = pruefe(jsonDecode(p.neben(eins['datei'] as String).readAsStringSync()));
    } catch (e) {
      final warum = switch (e) { FileSystemException() => e.osError?.message ?? e.message, Fehler() => e.text, _ => meldung('kein gültiges JSON') };
      throw Fehler(meldung('Der 1D-Entwurf {0} aus der Projektdatei ist nicht lesbar: {1}', [eins is Map ? eins['datei'] : eins, warum]));
    }
    if (name != null) d['name'] = name;
  } else {
    (d, her) = _ausMassen(p, name ?? '${p.d['projekt']}');
  }
  if (p.mitWaveguide) hin.add(meldung('Der Waveguide der Projektdatei ist hier nicht eingerechnet, Nettovolumen und Abstimmung des Projekts bleiben offen.'));
  hin.addAll((d['drv']['quelle']?['hinweise'] ?? const []) as List);
  return {
    'project': p.datei, 'design': d, 'source': her.isEmpty ? 'gehaeuse_1d' : 'kasten', 'provenance': her, 'differences': _abweichungen(p, d), //
    'targets': {for (final e in ((p.d['lastenheft'] ?? const {}) as Map).entries) if (e.value != null) e.key as String: wertVon(e.value)},
    'tuning_hz': {'project': rund(p.abgeleitet.fb, 2), 'design': const ['br', 'bp'].contains(d['type']) ? rund(abstimmung(d), 2) : null}, 'notes': hin,
  };
}

/// Womit gerechnet wurde, in den Pfaden der Projektdatei, aber mit den Werten des Entwurfs. Passt er nicht zur Box, meldet die Werkzeugkette
/// das Ergebnis damit von selbst als veraltet.
Json _eingaben(Projekt p, Json d) {
  final tt = kopie(p.d['treiber']['tt']) as Json, typ = d['type'] as String, b = d[typ] as Map, anders = _treiberAnders(d, p);
  if (anders.isNotEmpty) {
    final l = d['drv']['label'] ?? 'eigener Treiber';
    tt['db'] = l != tt['db'] ? l : '$l mit eigenen Werten (${anders.join(', ')})';
  }
  final out = <String, dynamic>{'treiber.tt': tt};
  if ((typ == 'br' || typ == 'closed') && p.abgeleitet.netto != null) {
    out['abgeleitet.netto_l'] = b['vb'];
    final p0 = p.port;
    Json? po = typ == 'br' && p0 != null ? kopie(p.d['kasten']['port']) as Json : null;
    if (po != null) {
      if (_anders(b['lp'], p0!.l)) po['laenge_mm'] = rund(zahl(b, 'lp') * 10, 2);
      if (_anders(_portS(b), p0.s)) po['hoehe_mm'] = rund(_portS(b) * 100 / (wertVon(po['breite_mm']) as num), 2);
    } else if (typ == 'br') {
      po = {'flaeche_cm2': rund(_portS(b), 2), 'laenge_mm': rund(zahl(b, 'lp') * 10, 2)};
    }
    out['kasten.port'] = po;
  }
  if (p.ql != null && typ == 'br') out['pegel.ql'] = b['ql'];
  if (p.umax != null) out['pegel.verstaerker_spitze_v'] = rund(zahl(d['env'], 'umax') * m.sqrt2, 2);
  return out;
}

/// Portlaenge des Entwurfs in die Kastenmasse schreiben, die Portplatte zieht mit.
void _portlaenge(Projekt p, Json d) {
  final port = p.port;
  if (d['type'] != 'br' || port == null) {
    throw Fehler(meldung('apply_dimensions überträgt nur die Portlänge: Entwurf und Projektdatei müssen beide einen Reflexport haben'));
  }
  final b = d['br'] as Map;
  if (_anders(_portS(b), port.s)) {
    throw Fehler(meldung('Die Portfläche des Entwurfs passt nicht zum Projekt. Breite und Höhe lassen sich daraus nicht ableiten: erst kasten.port in der Projektdatei ändern.'));
  }
  if (!_anders(b['lp'], port.l)) return;
  final po = p.d['kasten']['port'] as Json, l = rund(zahl(b, 'lp') * 10, 1)!, q = 'hornlab-Entwurf ${d['name']} (${DateTime.now().toIso8601String().substring(0, 10)})';
  po['laenge_mm'] = <String, dynamic>{'wert': l, 'art': 'simuliert', 'quelle': q};
  if (_an(wertVon(po['wand_l']))) {
    final t = wertVon(p.d['kasten']['wand_mm']) as num, br = wertVon(po['breite_mm']) as num;
    po['wand_l'] = <String, dynamic>{'wert': rund(br * t * (l - t) / 1e6, 4), 'art': 'geschaetzt', 'quelle': 'Portplatte ${g6(br)} x ${g6(t)} x ${g6(l - t)} ($q)'};
  }
}

String _kurz(dynamic x) {
  if (x == null) return meldung('nichts');
  if (x is Map && x.containsKey('wert')) return '${_kurz(x['wert'])} (${_an(x['art']) ? x['art'] : meldung('ohne Herkunft')})';
  if (x is Map && x.containsKey('kennzahlen')) return meldung('{0}, {1}, {2} Eingaben, Kennzahlen', [x['art'], x['datei'], (x['eingaben'] as Map).length]);
  final s = x is String ? x : x is num ? g6(x, 12) : jsonEncode(x);
  return s.length <= 120 ? s : '${s.substring(0, 117)}...';
}

/// Jede geaenderte Stelle als kurzer Text. Ein Wert mit Herkunft gilt als eine Stelle.
List<Json> _unterschiede(dynamic alt, dynamic neu, [String wo = '']) {
  bool blatt(dynamic x) => x is! Map || x.containsKey('wert');
  if (!blatt(alt) && !blatt(neu)) {
    return [for (final k in {...(alt as Map).keys, ...(neu as Map).keys}) ..._unterschiede(alt[k], neu[k], wo.isEmpty ? '$k' : '$wo.$k')];
  }
  return gleich(alt, neu) ? [] : [{'where': wo, 'old': _kurz(alt), 'new': _kurz(neu)}];
}

/// [dateien]: {json|csv|frd|zma: Text}. Ohne [schreiben] nur Vorschau. Erst die Dateien, die Projektdatei zuletzt.
Json projektEintragen(Projekt p, Json d, String ergebnis, Map<String, String> dateien, Json kennzahlen, String werkzeug,
    {bool masse = false, bool schreiben = false, bool ueberschreiben = false}) {
  final vorher = kopie(p.d), erg = (p.d['ergebnisse'] ??= <String, dynamic>{}) as Json, von = '${(erg[ergebnis] as Map?)?['werkzeug'] ?? ''}';
  if (erg.containsKey(ergebnis) && !von.startsWith('hornlab') && !von.startsWith('open-horn-designer')) {
    throw Fehler(meldung('Das Ergebnis "{0}" in der Projektdatei ist nicht von diesem Programm und bleibt stehen. Mit result einen anderen Namen angeben.', [ergebnis]));
  }
  if (masse) _portlaenge(p, d);
  final rel = {for (final k in dateien.keys) k: '$_ordner/$ergebnis.$k'};
  final stand = [
    for (final e in rel.entries)
      <String, dynamic>{'file': e.value, 'status': !p.neben(e.value).existsSync() ? 'new' : gleich(p.neben(e.value).readAsBytesSync(), utf8.encode(dateien[e.key]!)) ? 'same' : 'replaced'},
  ];
  final aktiv = p.d['gehaeuse_1d']?['ergebnis'];
  erg[ergebnis] = <String, dynamic>{
    'art': 'simuliert', 'datei': rel['csv'], 'eingaben': {..._eingaben(p, d), 'gehaeuse_1d.datei#': fingerabdruck(utf8.encode(dateien['json']!), 12)}, //
    'dateien': {for (final k in ['json', 'frd', 'zma']) k: rel[k]}, 'kennzahlen': {for (final e in kennzahlen.entries) _projektnamen[e.key] ?? e.key: e.value}, 'werkzeug': werkzeug,
  };
  if (aktiv != null && aktiv != ergebnis && erg.containsKey(aktiv)) erg[aktiv]['ersetzt_durch'] = ergebnis;
  p.d['gehaeuse_1d'] = <String, dynamic>{'datei': rel['json'], 'ergebnis': ergebnis};
  final ersetzt = stand.any((x) => x['status'] == 'replaced'), aend = _unterschiede(vorher, p.d);
  if (schreiben) {
    if (ersetzt && !ueberschreiben) throw Fehler(meldung('"{0}" steht schon mit anderem Inhalt im Projekt. Anderen Namen nehmen oder overwrite setzen.', [ergebnis]));
    for (final (i, k) in rel.keys.indexed) if (stand[i]['status'] != 'same') schreibe(p.neben(rel[k]!).path, dateien[k]!);
    if (aend.isNotEmpty) p.speichern();
  }
  return {
    'project': p.datei, 'result': ergebnis, 'written': schreiben, 'changes': aend, 'files': stand, 'differences': _abweichungen(p, d), //
    if (!schreiben)
      'next_step': ersetzt ? meldung('Nur Vorschau, nichts geschrieben. Zum Eintragen write setzen und overwrite, weil Dateien ersetzt werden.') : meldung('Nur Vorschau, nichts geschrieben. Zum Eintragen write setzen.'),
  };
}
