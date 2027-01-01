import 'dart:convert';
import 'dart:io';

/// Text unter [u]. null ohne Internet, nach Ablauf der [frist] oder wenn der Server etwas anderes als 200 meldet.
/// Ausser der Anfrage selbst geht nichts hinaus, auch nicht Version oder System.
Future<String?> holeText(Uri u, {Duration frist = const Duration(seconds: 10)}) async {
  HttpClient? c;
  try {
    final h = c = HttpClient()..userAgent = 'open-horn-designer';
    Future<String?> hole() async {
      final r = await (await h.getUrl(u)).close();
      return r.statusCode == HttpStatus.ok ? utf8.decodeStream(r) : null;
    }

    return await hole().timeout(frist);
  } catch (_) {
    return null;
  } finally {
    c?.close(force: true);
  }
}
