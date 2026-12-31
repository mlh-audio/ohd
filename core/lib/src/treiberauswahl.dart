/// Welche Treiber die automatische Suche nimmt. App, Kommandozeile und MCP-Server benutzen dieselbe Datei.
library;

import 'entwurf.dart';
import 'text.dart';

/// Werte der Spalte "Bereich" in der Treiberdatenbank.
const bereichHifi = 'HiFi', bereichPa = 'PA', bereichsnamen = [bereichHifi, bereichPa];

/// Ohne Eintrag ist alles an. Ein einzeln geschalteter Treiber geht vor Hersteller und Bereich.
final class Treiberauswahl {
  final Set<String> bereicheAus, herstellerAus;
  final Map<String, bool> einzeln;
  const Treiberauswahl({this.bereicheAus = const {}, this.herstellerAus = const {}, this.einzeln = const {}});

  factory Treiberauswahl.ausJson(Object? j) {
    if (j is! Map || j['format'] != format) throw Fehler(meldung('Die Treiberauswahl ist nicht lesbar'));
    Set<String> namen(Object? l) => {if (l is List) for (final x in l) if (x is String) x};
    return Treiberauswahl(bereicheAus: namen(j['bereiche_aus']).intersection({...bereichsnamen}), herstellerAus: namen(j['hersteller_aus']), einzeln: {
      if (j['treiber'] case final Map t) for (final e in t.entries) if (e.key is String && e.value is bool) e.key as String: e.value as bool,
    });
  }
  static const format = 'ohd-treiberauswahl/1';
  Json toJson() => {
        'format': format, 'bereiche_aus': [...bereicheAus]..sort(), 'hersteller_aus': [...herstellerAus]..sort(), //
        'treiber': {for (final k in [...einzeln.keys]..sort()) k: einzeln[k]},
      };

  bool get allesAn => bereicheAus.isEmpty && herstellerAus.isEmpty && !einzeln.containsValue(false);

  /// Ein Treiber ohne Bereich (eigene Datenbank) haengt nur an Hersteller und Einzelschalter.
  bool nimmt(String id, String hersteller, String? bereich) => einzeln[id] ?? _regel(hersteller, bereich);
  bool _regel(String hersteller, String? bereich) => !bereicheAus.contains(bereich) && !herstellerAus.contains(hersteller);

  Treiberauswahl mitBereich(String b, bool an) => Treiberauswahl(bereicheAus: an ? ({...bereicheAus}..remove(b)) : {...bereicheAus, b}, herstellerAus: herstellerAus, einzeln: einzeln);

  /// Gilt fuer alle Treiber des Herstellers, seine Einzelschalter fallen weg.
  Treiberauswahl mitHersteller(String h, bool an) => Treiberauswahl(
      bereicheAus: bereicheAus, herstellerAus: an ? ({...herstellerAus}..remove(h)) : {...herstellerAus, h}, einzeln: {for (final e in einzeln.entries) if (!e.key.startsWith('$h ')) e.key: e.value});

  Treiberauswahl mitTreiber(String id, String hersteller, String? bereich, bool an) =>
      Treiberauswahl(bereicheAus: bereicheAus, herstellerAus: herstellerAus, einzeln: _regel(hersteller, bereich) == an ? ({...einzeln}..remove(id)) : {...einzeln, id: an});
}
