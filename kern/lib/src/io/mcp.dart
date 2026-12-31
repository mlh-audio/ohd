/// MCP-Server ueber Standardeingabe und -ausgabe (JSON-RPC, eine Nachricht je Zeile). Laeuft nur lokal, oeffnet keinen Netzwerkanschluss.
library;

import 'dart:convert';
import 'dart:io';

import '../entwurf.dart';
import 'befehle.dart';
import 'befehlstabelle.dart';

const _versionen = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];

Json _werkzeug(String k) {
  final (text, p, schreibt) = befehlstabelle[k]!;
  return {
    'name': k, 'description': text, 'inputSchema': eingabeSchema(k), //
    'annotations': {'readOnlyHint': !schreibt, 'destructiveHint': p.containsKey('ueberschreiben'), 'openWorldHint': false},
  };
}

Json _text(String t) => {'type': 'text', 'text': t};

Future<Json> _aufruf(Object? p) async {
  if (p is! Map || p['name'] is! String || p['arguments'] is! Map?) throw const FormatException();
  try {
    final r = await ausfuehren(p['name'], p['arguments']);
    return {
      'content': [_text(jsonEncode(r)), if (r['bild'] case final String b) {'type': 'image', 'data': base64.encode(File(b).readAsBytesSync()), 'mimeType': 'image/png'}],
    };
  } on Fehler catch (e) {
    return {'content': [_text(e.text)], 'isError': true};
  } catch (e, s) {
    // Programmfehler: melden statt die Verbindung abreissen
    stderr.writeln('${p['name']}: $e\n$s');
    return {'content': [_text('Programmfehler in ${p['name']}: $e')], 'isError': true};
  }
}

Future<void> mcpServer(Stream<List<int>> ein, IOSink aus) async {
  void sende(Object x) => aus.writeln(jsonEncode(x));
  Json fehler(Object? id, int code, String text) => {'jsonrpc': '2.0', 'id': id, 'error': {'code': code, 'message': text}};

  Future<Json?> antwort(Object? x) async {
    if (x is! Map || x['method'] is! String) return x is Map && (x.containsKey('result') || x.containsKey('error')) ? null : fehler(null, -32600, 'Keine gueltige Anfrage');
    if (!x.containsKey('id')) return null; // Mitteilung
    final p = x['params'];
    try {
      final r = switch (x['method']) {
        'initialize' => {
            'protocolVersion': p is Map && _versionen.contains(p['protocolVersion']) ? p['protocolVersion'] : _versionen.first, //
            'capabilities': {'tools': <String, dynamic>{}}, 'serverInfo': {'name': 'open-horn-designer', 'version': '0.1.0'}, 'instructions': anleitung,
          },
        'ping' => <String, dynamic>{},
        'tools/list' => {'tools': [for (final k in befehlstabelle.keys) _werkzeug(k)]},
        'tools/call' => await _aufruf(p),
        _ => null,
      };
      return r == null ? fehler(x['id'], -32601, 'Methode ${x['method']} gibt es nicht') : {'jsonrpc': '2.0', 'id': x['id'], 'result': r};
    } on FormatException {
      return fehler(x['id'], -32602, 'Ungueltige Angaben');
    }
  }

  final offen = <Future<void>>{};
  await for (final z in ein.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter())) {
    if (z.trim().isEmpty) continue;
    final Object? x;
    try {
      x = jsonDecode(z);
    } on FormatException {
      sende(fehler(null, -32700, 'Kein gueltiges JSON'));
      continue;
    }
    late final Future<void> f;
    f = () async {
      final a = x is List ? [for (final y in x) ?await antwort(y)] : await antwort(x);
      if (a != null && !(a is List && a.isEmpty)) sende(a);
    }();
    offen.add(f);
    f.whenComplete(() => offen.remove(f)).ignore();
  }
  await Future.wait(offen.toList());
  await aus.flush();
}
