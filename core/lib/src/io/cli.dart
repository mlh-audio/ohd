/// Kommandozeile: ohd COMMAND [options] [--json] [--lang de]. Entsteht aus der Befehlstabelle.
///
/// Rueckgabe: 0 in Ordnung, 1 verify nicht bestanden, 2 Eingabefehler (Meldung auf stderr, mit --json als JSON).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as m;

import '../entwurf.dart';
import '../text.dart';
import 'ausgabesprache.dart';
import 'befehle.dart';
import 'befehlstabelle.dart';
import 'mcp.dart';

dynamic _wert(String s) {
  try {
    return jsonDecode(s);
  } on FormatException {
    return s;
  }
}

Json _paare(List<String> l, bool raster) {
  final out = <String, dynamic>{};
  for (final x in l) {
    final i = x.indexOf('=');
    if (i < 0) throw Fehler(meldung('"{0}": erwartet PATH=VALUE', [x]));
    final k = x.substring(0, i), w = x.substring(i + 1), roh = raster && !w.startsWith(RegExp(r'[{\[]'));
    if (roh && ':'.allMatches(w).length == 2) {
      final t = [for (final y in w.split(':')) num.tryParse(y.trim())];
      if (t.contains(null)) throw Fehler(meldung('"{0}": erwartet PATH=from:to:step', [x]));
      out[k] = {'from': t[0], 'to': t[1], 'step': t[2]};
    } else {
      out[k] = roh && w.contains(',') ? [for (final y in w.split(',')) _wert(y)] : _wert(w);
    }
  }
  return out;
}

/// Name, JSON-Text oder Pfad zu einer .json-Datei (nur hier in der Kommandozeile).
Object _entwurf(String s) {
  if (s.trimLeft().startsWith('{')) {
    final o = _wert(s);
    return o is Map ? o : throw Fehler(meldung('Der Entwurf ist kein gültiges JSON'));
  }
  if (!s.endsWith('.json') && !s.contains(Platform.pathSeparator)) return s;
  try {
    return jsonDecode(File(s).readAsStringSync()) as Object;
  } on FileSystemException catch (e) {
    throw Fehler(meldung('{0} nicht lesbar: {1}', [s, e.osError?.message ?? e.message]));
  } on FormatException {
    throw Fehler(meldung('{0} nicht lesbar: {1}', [s, meldung('kein gültiges JSON')]));
  }
}

String _strich(String k) => k.replaceAll('_', '-');

/// Liest die Angaben eines Befehls. Pflichtangaben stehen der Reihe nach, alles andere mit --name.
({Json angaben, bool json}) _lies(String befehl, List<String> a) {
  final ps = befehlstabelle[befehl]!.$2, pflicht = [for (final e in ps.entries) if (e.value.pflicht) e.key], out = <String, dynamic>{}, frei = <String>[], paare = <String, List<String>>{};
  var json = false;
  num zahl(String k, String s, bool ganz) => (ganz ? int.tryParse(s) : num.tryParse(s)) ?? (throw Fehler(ganz ? meldung('--{0}: "{1}" ist keine ganze Zahl', [_strich(k), s]) : meldung('--{0}: "{1}" ist keine Zahl', [_strich(k), s])));
  for (var i = 0; i < a.length; i++) {
    if (!a[i].startsWith('--')) {
      frei.add(a[i]);
      continue;
    }
    final g = a[i].indexOf('='), name = a[i].substring(2, g < 0 ? null : g), angehaengt = g < 0 ? null : a[i].substring(g + 1);
    if (name == 'json') {
      json = true;
      continue;
    }
    var k = name.replaceAll('-', '_');
    final nein = !ps.containsKey(k) && k.startsWith('no_') && ps[k.substring(3)]?.schema['type'] == 'boolean';
    if (nein) k = k.substring(3);
    final p = ps[k];
    if (p == null || p.pflicht) throw Fehler(meldung('{0}: --{1} gibt es nicht. Möglich: {2}', [_strich(befehl), name, [for (final e in ps.entries) if (!e.value.pflicht) '--${_strich(e.key)}', '--json', '--lang'].join(' ')]));
    final typ = p.schema['type'];
    if (typ == 'boolean') {
      out[k] = !nein;
      continue;
    }
    String einer() => angehaengt ?? (i + 1 < a.length ? a[++i] : throw Fehler(meldung('--{0}: hier fehlt der Wert', [name])));
    if (typ == 'array') {
      final l = [?angehaengt];
      while (angehaengt == null && i + 1 < a.length && !a[i + 1].startsWith('--')) l.add(a[++i]);
      if (l.isEmpty) throw Fehler(meldung('--{0}: hier fehlt der Wert', [name]));
      out[k] = (p.schema['items'] as Map)['type'] == 'number' ? [for (final x in l) zahl(k, x, false)] : l;
    } else if (typ == 'object') {
      (paare[k] ??= []).add(einer());
    } else {
      out[k] = switch (typ) { 'number' => zahl(k, einer(), false), 'integer' => zahl(k, einer(), true), _ => einer() };
    }
  }
  for (final e in paare.entries) out[e.key] = _paare(e.value, e.key == 'grid');
  if (pflicht.length == 1 && ps[pflicht.first]!.schema['type'] == 'array') {
    if (frei.isNotEmpty) out[pflicht.first] = [for (final x in frei) _entwurf(x)];
  } else {
    if (frei.length > pflicht.length) throw Fehler(meldung('{0}: "{1}" ist zu viel. Erwartet: {2}', [_strich(befehl), frei[pflicht.length], pflicht.isEmpty ? meldung('nichts') : pflicht.map((x) => x.toUpperCase()).join(' ')]));
    for (final (i, x) in frei.indexed) {
      final typ = ps[pflicht[i]]!.schema['type'];
      out[pflicht[i]] = pflicht[i] == 'design' ? _entwurf(x) : typ == 'number' || typ == 'integer' ? zahl(pflicht[i], x, typ == 'integer') : x;
    }
  }
  return (angaben: out, json: json);
}

String _hilfe([String? befehl]) {
  final s = StringBuffer();
  if (befehl == null) {
    s.writeln('${meldung('Open Horn Designer: 1D-Simulation für Lautsprecher und Hörner')}\n\n${meldung('Aufruf')}: ohd COMMAND [OPTIONS] [--json] [--lang ${ausgabesprachen.join('|')}]\n');
    for (final e in befehlstabelle.entries) s.writeln('  ${_strich(e.key).padRight(20)}${meldung(e.value.$1)}');
    s.writeln('  ${'mcp'.padRight(20)}${meldung('MCP-Server über Standardeingabe und -ausgabe starten, für KI-Programme.')}\n\n'
        '${meldung('Mehr zu einem Befehl')}: ohd COMMAND --help\n${meldung('Sprache von Hilfe und Meldungen')}: --lang ${ausgabesprachen.join('|')}, OHD_LANG');
    return '$s';
  }
  final (text, ps, _) = befehlstabelle[befehl]!;
  final pflicht = [for (final e in ps.entries) if (e.value.pflicht) e];
  s.writeln('${meldung('Aufruf')}: ohd ${_strich(befehl)}${[for (final e in pflicht) ' ${e.key.toUpperCase()}'].join()} [--json]${ps.length > pflicht.length ? ' [OPTIONS]' : ''}\n\n${meldung(text)}\n');
  for (final MapEntry(key: k, value: p) in ps.entries) {
    final typ = p.schema['type'], wie = p.pflicht ? k.toUpperCase() : '--${_strich(k)}${switch (typ) { 'boolean' => ' | --no-${_strich(k)}', 'object' => k == 'grid' ? ' PATH=a,b,c|from:to:step' : ' PATH=VALUE', 'array' => ' VALUE ...', _ => ' VALUE' }}';
    s.writeln('  $wie\n      ${meldung(p.text)}${p.schema['enum'] is List ? ' [${(p.schema['enum'] as List).join(', ')}]' : ''}${p.standard == null ? '' : ' (${meldung('Standard')}: ${p.standard is bool ? _zeile(p.standard) : p.standard})'}');
  }
  return '$s';
}

bool _leer(Object? v) => v == null || v is List && v.isEmpty || v is Map && v.isEmpty;
String _zeile(Object? v) => switch (v) { null => '-', true => meldung('ja'), false => meldung('nein'), double() => g6(v), _ => '$v' };

void _text(StringSink aus, Object? o, [String ein = '']) {
  if (o is Map) {
    for (final e in o.entries) {
      if (_leer(e.value)) continue;
      if (e.value is Map || e.value is List) {
        final v = e.value;
        if (v is List && v.every((x) => x is num)) {
          aus.writeln('$ein${e.key}: ${v.map(_zeile).join('  ')}');
          continue;
        }
        aus.writeln('$ein${e.key}:');
        _text(aus, v, '$ein  ');
      } else {
        aus.writeln('$ein${e.key}: ${_zeile(e.value)}');
      }
    }
  } else if (o is List && o.isNotEmpty && o.every((x) => x is Map)) {
    final z = [for (final x in o) {for (final e in (x as Map).entries) if (e.value is! Map && e.value is! List) e.key: e.value, if (x['change'] is Map) 'change': (x['change'] as Map).entries.map((e) => '${e.key}=${_zeile(e.value)}').join(' '), ...?(x['metrics'] as Map?)}];
    final sp = [for (final k in {for (final x in z) ...x.keys}) if (z.any((x) => x[k] != null)) '$k'];
    if (sp.length > 16 || o.any((x) => (x as Map).values.any((v) => v is List && v.isNotEmpty))) {
      for (final x in o) {
        _text(aus, x, ein);
        aus.writeln();
      }
      return;
    }
    final t = [sp, for (final x in z) [for (final k in sp) _zeile(x[k])]], b = [for (var i = 0; i < sp.length; i++) t.map((r) => r[i].length).reduce(m.max)];
    for (final r in t) aus.writeln(ein + [for (var i = 0; i < r.length; i++) r[i].padRight(b[i])].join('  ').trimRight());
  } else if (o is List) {
    for (final x in o) aus.writeln('$ein- ${x is List ? x.map(_zeile).join('  ') : _zeile(x)}');
  }
}

Future<int> kommandozeile(List<String> a, {StringSink? aus, StringSink? err}) async {
  final o = aus ?? stdout, e = err ?? stderr;
  void melde(Fehler f) => e.writeln(a.contains('--json') ? jsonEncode({'error': f.text}) : '${meldung('Fehler')}: ${f.text}');
  try {
    a = nimmSprache(a);
  } on Fehler catch (f) {
    melde(f);
    return 2;
  }
  if (a.isEmpty || a.first == '--help' || a.first == '-h') {
    o.write(_hilfe());
    return a.isEmpty ? 2 : 0;
  }
  if (a.first == 'mcp') {
    await mcpServer(stdin, stdout);
    return 0;
  }
  final name = a.first.replaceAll('-', '_'), rest = a.sublist(1);
  try {
    if (!befehlstabelle.containsKey(name)) throw Fehler(meldung('Befehl "{0}" gibt es nicht. Möglich: {1}', [a.first, [...befehlstabelle.keys.map(_strich), 'mcp'].join(', ')]));
    if (rest.contains('--help') || rest.contains('-h')) {
      o.write(_hilfe(name));
      return 0;
    }
    final x = _lies(name, rest), r = await ausfuehren(name, x.angaben);
    if (x.json || name == 'commands' || name == 'design_format') {
      o.writeln(const JsonEncoder.withIndent(' ').convert(r));
    } else {
      _text(o, r);
    }
    return name == 'verify' && r['passed'] != true ? 1 : 0;
  } on Fehler catch (f) {
    melde(f);
    return 2;
  }
}
