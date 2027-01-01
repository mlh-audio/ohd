/// Neue Versionen: liest, was GitHub ueber das neueste Release sagt. Der Abruf selbst steht in update_netz.dart.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show TargetPlatform;

/// Muss zu `version` in pubspec.yaml passen, ein Test vergleicht beides.
const version = '0.1.0';

/// Konto und Name auf GitHub, die einzige Stelle dafuer in der App. Update-Abfrage und Feedback haengen daran.
const projektort = 'mlh-audio/open-horn-designer';

/// Antwortet mit 404, solange nichts veroeffentlicht ist. Entwuerfe und Pre-releases kommen hier nicht vor.
final neuestesRelease = Uri.parse('https://api.github.com/repos/$projektort/releases/latest');

/// So heissen die Pakete in .github/workflows/bauen.yml.
const paketnamen = {TargetPlatform.windows: 'open-horn-designer-setup.exe', TargetPlatform.macOS: 'open-horn-designer.dmg', TargetPlatform.linux: 'open-horn-designer-x86_64.AppImage'};

enum Zeilenart { titel, punkt, text }

final class Release {
  final String version;
  final Uri seite;
  final List<(Zeilenart, String)> neuerungen;
  final Map<String, Uri> _pakete;
  const Release._(this.version, this.seite, this.neuerungen, this._pakete);

  /// Das Paket fuer dieses System, sonst die Seite der Version.
  Uri download(TargetPlatform system) => _pakete[paketnamen[system]] ?? seite;
}

List<int>? _nummern(String s) => RegExp(r'^v?\d+(\.\d+)*$').hasMatch(s) ? [for (final t in s.replaceFirst('v', '').split('.')) int.parse(t)] : null;

bool _neuer(List<int> a, List<int> b) {
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Nur Seiten dieses Projekts auf GitHub, damit die App nie etwas anderes im Browser oeffnet.
/// Das Konto darf ein anderes sein: Nach einem Umzug leitet GitHub die Abfrage weiter und nennt die neuen Adressen.
Uri? _adresse(Object? x) {
  final u = x is String ? Uri.tryParse(x) : null;
  return u != null && u.isScheme('https') && u.host == 'github.com' && u.userInfo.isEmpty && u.pathSegments.length > 2 && u.pathSegments[1] == projektort.split('/').last ? u : null;
}

/// Das Release aus der Antwort von GitHub, wenn es neuer ist als [hier]. Alles Unlesbare zaehlt als "nichts Neues".
Release? neueresRelease(String? antwort, String hier) {
  try {
    final o = jsonDecode(antwort!) as Map, marke = o['tag_name'] as String, neu = _nummern(marke), seite = _adresse(o['html_url']);
    if (neu == null || seite == null || !_neuer(neu, _nummern(hier)!)) return null;
    return Release._(marke.replaceFirst('v', ''), seite, _zeilen('${o['body'] ?? ''}'), {
      for (final p in (o['assets'] ?? const []) as List)
        p['name'] as String: ?_adresse(p['browser_download_url']),
    });
  } catch (_) {
    return null;
  }
}

/// Der Text des Releases ohne Markdown. Unter der Trennlinie steht nur noch, wie man installiert.
List<(Zeilenart, String)> _zeilen(String text) => [
      for (final roh in text.replaceAll('\r', '').split(RegExp(r'^---+\s*$', multiLine: true)).first.split('\n'))
        if (roh.trim() case final z when z.isNotEmpty)
          if (RegExp(r'^#+\s+(.+)$').firstMatch(z) ?? RegExp(r'^\*\*([^*]+)\*\*$').firstMatch(z) case final t?)
            (Zeilenart.titel, _schlicht(t[1]!))
          else if (RegExp(r'^[-*]\s+(.+)$').firstMatch(z) case final p?)
            (Zeilenart.punkt, _schlicht(p[1]!))
          else
            (Zeilenart.text, _schlicht(z)),
    ];

String _schlicht(String s) => s.replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!).replaceAll('**', '').replaceAll('`', '');
