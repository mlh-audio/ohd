/// Lieblingstreiber. App, Kommandozeile und MCP-Server benutzen dieselbe Datei.
library;

import 'entwurf.dart';
import 'text.dart';
import 'treiber.dart';

const eigenwerte = ['zoll', 're', 'le', 'bl', 'mmd', 'cms', 'rms', 'sd', 'xmax', 'pe'];

/// In der Reihenfolge, in der sie dazukamen. Schluessel ist Hersteller und Modell, bei eigenen Treibern "eigen:Name".
/// Eigene Treiber kennt sonst nur die App, darum stehen ihre Werte dabei.
final class Favoriten {
  final Map<String, Json?> liste;
  const Favoriten([this.liste = const {}]);
  static const format = 'ohd-favoriten/1';

  /// Datei: {"treiber": ["Hersteller Modell", {"name": ..., "re": ...}]}
  factory Favoriten.ausJson(Object? j) {
    Never kaputt() => throw Fehler(meldung('Die Favoritenliste ist nicht lesbar'));
    if (j is! Map || j['format'] != format || j['treiber'] is! List) kaputt();
    final l = <String, Json?>{};
    for (final x in j['treiber'] as List) {
      if (x is String) {
        l[x] = null;
      } else if (x is Map && x['name'] is String && eigenwerte.every((k) => x[k] is num)) {
        l['eigen:${x['name']}'] = x.cast<String, dynamic>();
      } else {
        kaputt();
      }
    }
    return Favoriten(l);
  }
  Json toJson() => {'format': format, 'treiber': [for (final e in liste.entries) e.value ?? e.key]};

  bool hat(String id) => liste.containsKey(id);
  Favoriten mit(String id, [Json? eigen]) => Favoriten({...liste, id: eigen});
  Favoriten ohne(String id) => Favoriten({...liste}..remove(id));

  /// Eigener Treiber umbenannt oder geaendert: bleibt an seinem Platz. Ist er kein Favorit, aendert sich nichts.
  Favoriten ersetzt(String alt, String neu, Json eigen) => !hat(alt) ? this : Favoriten({for (final e in liste.entries) if (e.key == alt) neu: eigen else if (e.key != neu) e.key: e.value});

  List<Datenblatt> get eigene => [for (final x in liste.values) if (x != null) Datenblatt.eigen(x)];
}
