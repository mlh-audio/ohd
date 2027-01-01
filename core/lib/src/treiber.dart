/// Treiberdatenbank: Datenblattwerte suchen und in den Treiberteil eines Entwurfs umrechnen. Fehlende Werte werden nicht geraten.
library;

import 'dart:math' as m;

import 'entwurf.dart';
import 'kennzahlen.dart';
import 'text.dart';
import 'treiberauswahl.dart';

/// Luftdichte, mit der aus Mms die Masse ohne Luftlast wird.
const _rho = 1.205;

String _nurZeichen(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
double? _zahl(Object? x) => x is num ? x.toDouble() : null;

/// Werte in SI-Einheiten, 0 oder fehlend = null. [abgeleitet]: was nicht direkt im Datenblatt steht.
typedef Lem = ({Map<String, double?> werte, Json abgeleitet});

final class Datenblatt {
  final String blatt;
  final Json d;

  /// Vom Benutzer in der App angelegt, nicht aus der Datenbank.
  final bool eigen;
  late final id = eigen ? '${d['Modell']}' : '${pyStr(d['Hersteller'])} ${pyStr(d['Modell'])}', _suche = _nurZeichen(id);
  Datenblatt(this.blatt, this.d) : eigen = false;

  Datenblatt._eigen(this.d) : blatt = 'Konus', eigen = true;

  /// Eigener Treiber der App mit den Werten, wie sie im Entwurf stehen.
  factory Datenblatt.eigen(Json e) {
    final t = thieleSmall({...e, 'n': 1, 'wiring': 'parallel'});
    double r(double x) => double.parse(x.toStringAsPrecision(4));
    return Datenblatt._eigen({
      'Modell': e['name'], 'Größe (Zoll)': e['zoll'], 'Re (Ohm)': e['re'], 'Le (mH)': e['le'], 'Bl (Tm)': e['bl'], 'Mmd (g)': e['mmd'], 'Cms (mm/N)': e['cms'], 'Rms (kg/s)': e['rms'], //
      'Sd (cm²)': e['sd'], 'Xmax (mm)': e['xmax'], 'AES-Leistung (W)': e['pe'], 'fs (Hz)': r(t.fs), 'Qts': r(t.qts), 'Vas (Liter)': r(t.vas), 'Quelle': meldung('eigene Angaben'),
    });
  }

  String get hersteller => eigen ? '' : pyStr(d['Hersteller']);

  /// Schluessel in der Favoritenliste.
  String get schluessel => eigen ? 'eigen:$id' : id;

  /// Wofuer der Hersteller den Treiber anbietet, leer ohne Angabe.
  late final List<String> bereiche = [if (d['Bereich'] case final String b) for (final x in b.split(',')) if (bereichsnamen.contains(x.trim())) x.trim()];
  bool inSuche(Treiberauswahl a) => a.nimmt(id, hersteller, bereiche);

  Json einbau() => {
        for (final e in const {
          'korb_mm': 'Außenmaß (mm)', 'breite_mm': 'Breite (mm)', 'hoehe_mm': 'Höhe (mm)', 'lochkreis_mm': 'Lochkreis (mm)', 'lochbild_mm': 'Lochbild (mm)', 'loecher': 'Löcher', //
          'lochgroesse_mm': 'Lochgröße (mm)', 'langloch_mm': 'Langloch (mm)', 'senkung_mm': 'Senkung (mm)', 'schrauben': 'Schrauben', 'ausschnitt_mm': 'Ausschnitt (mm)',
          'ausschnitt_hinten_mm': 'Ausschnitt hinten (mm)', 'korb_hinten_mm': 'Korbdurchmesser (mm)', 'einbautiefe_mm': 'Einbautiefe (mm)', 'tiefe_mm': 'Gesamttiefe (mm)',
          'flansch_mm': 'Flanschdicke (mm)', 'magnet_mm': 'Magnetdurchmesser (mm)', 'magnethoehe_mm': 'Magnethöhe (mm)', 'eigenvolumen_l': 'Eigenvolumen (Liter)', 'gewicht_kg': 'Gewicht (kg)', 'herkunft': 'Herkunft der Maße', 'quelle': 'Quelle',
        }.entries)
          e.key: d[e.value],
      };

  /// Loch im Brett in mm. Ohne Empfehlung des Herstellers der Korb hinter dem Flansch.
  /// Kleiner als der Korb darf es nicht sein, bei manchen Herstellern ist die Empfehlung das aber.
  num? get oeffnung {
    final loch = d['Ausschnitt (mm)'] as num?, korb = d['Korbdurchmesser (mm)'] as num?;
    return loch == null || (korb != null && korb > loch) ? korb : loch;
  }

  /// Platz hinter dem Flansch in mm. Nennt das Datenblatt nur die Gesamttiefe, dann diese.
  num? get einbautiefe => (d['Einbautiefe (mm)'] ?? d['Gesamttiefe (mm)']) as num?;

  /// [luftlast]: Seiten der Membran, deren mitschwingende Luft in Mms steckt.
  Lem lem([num luftlast = 1]) {
    double? w(String k, [double q = 1]) => switch (_zahl(d[k])) { null || 0 => null, final x => x * q };
    final q = <String, dynamic>{}, sd = w('Sd (cm²)', 1e-4), mms = w('Mms (g)', 1e-3);
    var mmd = w('Mmd (g)', 1e-3);
    if (mmd != null) {
      q['Mmd'] = meldung('Datenblatt');
    } else if (mms != null && sd != null) {
      mmd = mms - luftlast * 8 / 3 * _rho * m.pow(m.sqrt(sd / m.pi), 3);
      q['Mmd'] = meldung('abgeleitet: Mms - {0} x 8/3 rho a^3', [luftlast]);
    }
    double? oder(String k, String einheit, double f) {
      final a = w('$k ($einheit)', f), b = w('$k gerechnet ($einheit)', f);
      if (a == null && b != null) q[k] = meldung('abgeleitet (Datenbank-Spalte "gerechnet")');
      return a ?? b;
    }

    return (
      werte: {
        'Re': w('Re (Ohm)'), 'Le': w('Le (mH)', 1e-3), 'Bl': w('Bl (Tm)'), 'Sd': sd, 'Mms': mms, 'Mmd': mmd, 'Cms': oder('Cms', 'mm/N', 1e-3), 'Rms': oder('Rms', 'kg/s', 1), //
        'fs': w('fs (Hz)'), 'Qts': w('Qts'), 'Xmax': w('Xmax (mm)', 1e-3), 'Xmax_vergleich': w('Xmax zum Vergleichen (mm)'), 'AES': w('AES-Leistung (W)'),
      },
      abgeleitet: q,
    );
  }

  late final _lem = lem();
  bool get rechenbar => (blatt == 'Konus' || blatt == 'Koax') && luecken(_lem.werte).isEmpty;

  /// Feldnamen wie in den Regeln der Befehle.
  Json kurz() => {
        'driver': id, 'kind': blatt, 'use': bereiche, 'inch': d['Größe (Zoll)'], 'impedance_ohm': d['Nennimpedanz (Ohm)'], 'fs_hz': d['fs (Hz)'], 'qts': d['Qts'], 'vas_l': d['Vas (Liter)'], //
        'bl_tm': d['Bl (Tm)'], 'sd_cm2': d['Sd (cm²)'], 'xmax_mm': d['Xmax (mm)'], 'xmax_comparison_mm': d['Xmax zum Vergleichen (mm)'], 'aes_w': d['AES-Leistung (W)'],
        'cutout_mm': oeffnung, 'depth_mm': einbautiefe,
        'complete': rechenbar,
      };

  Json drv([String xmax = 'katalog']) {
    if (blatt != 'Konus' && blatt != 'Koax') throw Fehler(meldung('{0} ist kein Konustreiber ({1}) und laesst sich hier nicht rechnen', [id, blatt]));
    final r = drvAus(id, _lem, d['Quelle'] == null || d['Quelle'] == 0 ? '' : pyStr(d['Quelle']), xmax);
    if (eigen) r['quelle'] = {...r['quelle'] as Json, 'art': 'eigen', 'abgeleitet': <String, dynamic>{}};
    return r;
  }
}

const pflichtwerte = ['Re', 'Bl', 'Sd', 'Mmd', 'Cms', 'Rms'];
bool _da(double? x) => x != null && x != 0;

List<String> luecken(Map<String, double?> l) =>
    [for (final k in pflichtwerte) if (!_da(l[k])) k, if (!_da(l['Xmax']) && !_da(l['Xmax_vergleich'])) 'Xmax', if (!_da(l['AES'])) 'AES'];

/// Datenblattwerte zum Treiberteil eines Entwurfs. [xmax]: katalog (Herstellerangabe) oder vergleich (fuer Vergleiche zwischen Herstellern).
Json drvAus(String id, Lem lem, String quelle, [String xmax = 'katalog']) {
  final l = lem.werte, fehlt = luecken(l), hin = <dynamic>[];
  if (fehlt.isNotEmpty) throw Fehler(meldung('{0}: im Datenblatt fehlen {1}. Es wird nichts geraten.', [id, fehlt.join(', ')]));
  final art = _da(l[xmax == 'vergleich' ? 'Xmax_vergleich' : 'Xmax']) ? xmax : (_da(l['Xmax']) ? 'katalog' : 'vergleich');
  if (art != xmax) hin.add(meldung('{0}: Xmax nur als {1}-Wert vorhanden.', [id, art == 'katalog' ? meldung('katalog') : meldung('vergleich')]));
  if (_da(l['fs']) && _da(l['Mms'])) {
    final fs = 1 / (2 * m.pi * m.sqrt(l['Mms']! * l['Cms']!));
    if ((fs / l['fs']! - 1).abs() > .05) hin.add(meldung('{0}: Datenblatt passt nicht zusammen, aus Mms und Cms folgt fs {1} Hz statt {2} Hz.', [id, fs.toStringAsFixed(1), g6(l['fs']!)]));
  }
  if (!_da(l['Le'])) hin.add(meldung('{0}: Le fehlt im Datenblatt, mit 0 gerechnet.', [id]));
  double r(double v) => double.parse(v.toStringAsPrecision(6));
  return {
    'label': id, 're': r(l['Re']!), 'le': r((l['Le'] ?? 0) * 1e3), 'bl': r(l['Bl']!), 'mmd': r(l['Mmd']! * 1e3), 'cms': r(l['Cms']! * 1e3), 'rms': r(l['Rms']!), //
    'sd': r(l['Sd']! * 1e4), 'xmax': r(art == 'katalog' ? l['Xmax']! * 1e3 : l['Xmax_vergleich']!), 'xmax_art': art, 'pe': r(l['AES']!), 'n': 1, 'wiring': 'parallel',
    'quelle': <String, dynamic>{'art': 'datenblatt', 'text': quelle, 'abgeleitet': lem.abgeleitet, 'hinweise': hin},
  };
}

/// Datei: {"daten": {Blatt: [{Spalte: Wert}]}}. Weitere Blaetter und Eintraege kommen einfach dazu.
final class Treiberdb {
  final List<Datenblatt> alle;
  const Treiberdb.aus(this.alle);
  Treiberdb(Map datei)
      : alle = [
          for (final e in (datei['daten'] as Map).entries)
            for (final d in e.value as List) Datenblatt(e.key as String, d as Json),
        ];

  List<Datenblatt> enthaelt(String text) {
    final n = _nurZeichen(text);
    return [for (final t in alle) if (t._suche.contains(n)) t];
  }

  /// Hersteller mit genau diesem Namen, sonst der einzige, der so anfaengt.
  String? hersteller(String text) {
    final n = _nurZeichen(text), da = {for (final t in alle) t.hersteller}, l = [for (final h in da) if (_nurZeichen(h).startsWith(n)) h];
    return n.isEmpty ? null : l.where((h) => _nurZeichen(h) == n).firstOrNull ?? (l.length == 1 ? l.first : null);
  }

  /// Genau ein Treiber. Exakter Name gewinnt, sonst reicht ein eindeutiger Teil.
  Datenblatt finde(String text) {
    final t = enthaelt(text), n = _nurZeichen(text), exakt = [for (final x in t) if (x._suche == n) x];
    if (exakt.length == 1) return exakt.first;
    if (t.length == 1) return t.first;
    if (t.isEmpty) throw Fehler(meldung('"{0}" steht nicht in der Treiberdatenbank', [text]));
    throw Fehler(meldung('"{0}" ist nicht eindeutig: {1}', [text, t.take(8).map((x) => x.id).join(', ')]));
  }

  List<Datenblatt> suche({String? text, num? zoll, String? hersteller, String? blatt = 'Konus', String? bereich, bool rechenbar = true, List<bool Function(Map)> regeln = const []}) => [
        for (final t in text == null || text.isEmpty ? alle : enthaelt(text))
          if ((blatt == null || t.blatt == blatt) &&
              (zoll == null || t.d['Größe (Zoll)'] == zoll) &&
              (bereich == null || t.bereiche.contains(bereich)) &&
              (!rechenbar || t.rechenbar) &&
              (hersteller == null || hersteller.isEmpty || t.hersteller.toLowerCase().contains(hersteller.toLowerCase())) &&
              regeln.every((r) => r(t.kurz())))
            t,
      ];
}
