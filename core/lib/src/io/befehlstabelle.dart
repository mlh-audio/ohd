/// Die festen Befehle. EINE Tabelle, daraus entstehen Kommandozeile und MCP-Server.
///
/// Name, Angaben und Ergebnisfelder sind englisch und ein fester Vertrag (Vertrag 2). Neues kommt nur dazu.
/// Beschreibungen sind deutsch und laufen ueber meldung(), uebersetzt wird in app/assets/sprachen.
library;

const vertrag = 2;
const kern = 'open-horn-designer 0.1 (Dart)';
const art = 'simuliert (1D, verlustfrei), nicht gemessen';
const maxVarianten = 1000000;

/// Produktart in Befehlen: Blatt der Treiberdatenbank.
const artwoerter = {'cone': 'Konus', 'coax': 'Koax', 'compression': 'Kompression', 'tweeter': 'Hochtöner', 'horn': 'Hörner'};

/// Xmax-Definition in Befehlen: Wert in der Entwurfsdatei.
const xmaxwoerter = {'catalog': 'katalog', 'comparison': 'vergleich'};

/// Eine Angabe: JSON-Schema, Beschreibung, Pflicht oder Standardwert.
final class P {
  final Map<String, Object?> schema;
  final String text;
  final bool pflicht;
  final Object? standard;
  const P(this.schema, this.text, {this.pflicht = false, this.standard});
}

const _text = {'type': 'string'}, _zahl = {'type': 'number'}, _ganz = {'type': 'integer'}, _ja = {'type': 'boolean'}, _texte = {'type': 'array', 'items': _text}, _zahlen = {'type': 'array', 'items': _zahl};
const _typ = {
  'type': 'string',
  'enum': ['closed', 'br', 'bp', 'tl', 'horn', 'od', 'th', 'pf', 'ph', 'pm', 'ch', 'bp6s', 'bp6p', 'bp8s', 'bp8p', 'bpa', 'bpb', 'bpc', 'dbr', 'abc'],
};
const _bereich = {
  'type': 'string',
  'enum': ['hifi', 'pa', 'car', 'instruments', 'all'],
};
const _entwurfSchema = {
  'anyOf': [
    {'type': 'string', 'description': 'Name eines gespeicherten Entwurfs'},
    {'type': 'object', 'description': 'Entwurf als JSON'},
  ],
};
const _setzeSchema = {'type': 'object', 'description': 'Pfad -> Wert, z. B. {"br.vb": 80, "br.fb": 45}. Pfade zeigt "types".'};
const _entwurf = P(_entwurfSchema, 'Name oder Entwurf', pflicht: true);
const _ersetzen = P(_ja, 'Vorhandenen Entwurf gleichen Namens ersetzen', standard: false);
const _bezug = P(_zahlen, 'Band in Hz, dessen Mittelwert Bezug für f3/f6/f10 ist. Standard 60 und 150 (Bass); für Tops höher legen');
const _bei = P(_zahlen, 'Frequenzen in Hz für die Ergebnistabelle, Standard Terzen');
const _von = P(_zahl, 'Untere Frequenz in Hz', standard: 15.0), _bis = P(_zahl, 'Obere Frequenz in Hz', standard: 400.0), _punkte = P(_ganz, 'Anzahl Frequenzen', standard: 170);
const _bild = P(_ja, 'Diagramm als PNG erzeugen', standard: false);
const _neuerName = P(_text, 'Neuer Name'), _entwurfsname = P(_text, 'Name des Entwurfs'), _speichern = P(_ja, 'Entwurf speichern', standard: true);
const _bandVon = P(_zahl, 'Beginn des Einsatzbereichs in Hz. Nur im Einsatzbereich zählen Pegel, Welligkeit und Luft', standard: 40.0), _bandBis = P(_zahl, 'Ende des Einsatzbereichs in Hz, z. B. die Trennfrequenz', standard: 120.0);
const _splMin = P(_zahl, 'Maximalpegel überall im Einsatzbereich mindestens in dB (1 m)');
const _welligMax = P(_zahl, 'Welligkeit im Einsatzbereich höchstens in dB, 0 = egal', standard: 6.0);
const _luftMax = P(_zahl, 'Luft in Ports und Kanälen höchstens in m/s bei vollem Pegel, 0 = egal. 17 für PA, 10 für HiFi', standard: 17.0);
const _projekt = P(_text, 'Pfad zur Projektdatei (*.projekt.json)', pflicht: true);

/// Name: (Beschreibung, Angaben, schreibt Dateien?)
const befehlstabelle = <String, (String, Map<String, P>, bool)>{
  'types': ('Gehäusetypen mit allen Feldern, Einheiten, Grenzen und Standardwerten zeigen. Mit type auch Treiber- und Umgebungsfelder.', {'type': P(_typ, 'Nur diesen Typ zeigen')}, false),
  'search_drivers': ('Treiberdatenbank (Datenblattwerte) durchsuchen und filtern.', {
    'text': P(_text, 'Teil von Hersteller oder Modell'),
    'inch': P(_zahl, 'Größe in Zoll'),
    'manufacturer': P(_text, 'Hersteller'),
    'kind': P({
      'type': 'string',
      'enum': ['cone', 'coax', 'compression', 'tweeter', 'horn', 'all'],
    }, 'Produktart: Konus, Koax, Kompressionstreiber, Hochtöner, Hörner oder alle. Standard: cone, mit favorites all'),
    'use': P(_bereich, 'Nur Treiber für HiFi (auch Studio, Heimkino), PA (auch Beschallung), Car-HiFi oder Instrumente (Gitarre, Bass). Manche gehören zu mehreren. all = auch abgeschaltete Treiber. Standard: was in driver_selection an ist'),
    'favorites': P(_ja, 'Nur die Favoriten des Benutzers, auch abgeschaltete und seine eigenen Treiber', standard: false),
    'rules': P(_texte, 'Regeln wie "xmax_comparison_mm>=7". Felder: inch, impedance_ohm, fs_hz, qts, vas_l, bl_tm, sd_cm2, xmax_mm, xmax_comparison_mm, aes_w, cutout_mm, depth_mm'),
    'only_complete': P(_ja, 'Nur Treiber mit vollständigen Werten', standard: true),
    'limit': P(_ganz, 'Höchstens so viele zeigen', standard: 30),
  }, false),
  'driver_selection': ('Einstellen, welche Treiber search_drivers, find_drivers und variants nehmen. Gilt dauerhaft, auch für die Treiberseite der App. Ohne Angaben nur zeigen.', {
    'use': P(_bereich, 'Nur diesen Bereich nehmen, all = jeden'),
    'off': P(_texte, 'Abschalten: hifi, pa, car, instruments, Hersteller oder einzelne Treiber. Ein Treiber mit mehreren Bereichen bleibt dabei, solange einer an ist'),
    'on': P(_texte, 'Einschalten: hifi, pa, car, instruments, Hersteller oder einzelne Treiber. Ein einzelner Treiber geht vor Hersteller und Bereich'),
    'reset': P(_ja, 'Vorher alles wieder einschalten', standard: false),
  }, true),
  'favorite_drivers': ('Lieblingstreiber zeigen, hinzufügen und entfernen, z. B. was im Regal liegt. Dieselbe Liste wie die Sterne in der App. Ohne Angaben nur zeigen.', {
    'add': P(_texte, 'Diese Treiber aufnehmen, Hersteller und Modell'),
    'remove': P(_texte, 'Diese Treiber aus der Liste nehmen'),
  }, true),
  'show_driver': ('Einen Treiber mit Simulationswerten, Einbaumaßen und Datenlücken zeigen.', {'name': P(_text, 'Hersteller und Modell, z. B. "B&C 12NDL88"', pflicht: true)}, false),
  'new_design': ('Neuen Entwurf aus Typ, Treiber und Werten anlegen und speichern.', {
    'type': P(_typ, 'Gehäusetyp', pflicht: true),
    'driver': P(_text, 'Treiber aus der Datenbank', pflicht: true),
    'name': P(_text, 'Name des Entwurfs', pflicht: true),
    'set': P(_setzeSchema, 'Abweichungen vom Standard'),
    'overwrite': _ersetzen,
  }, true),
  'edit_design': ('Entwurf ändern (Werte, Treiber) und unter neuem Namen speichern.', {
    'design': _entwurf,
    'set': P(_setzeSchema, 'Neue Werte'),
    'driver': P(_text, 'Anderer Treiber aus der Datenbank'),
    'name': _neuerName,
    'overwrite': _ersetzen,
  }, true),
  'list_designs': ('Gespeicherte Entwürfe auflisten.', {}, false),
  'simulate': ('Einen Entwurf rechnen: untere Grenze, Pegel, Maximalpegel, Impedanz, Hub, Hinweise. 1D-Simulation in Sekundenbruchteilen.', {
    'design': _entwurf,
    'at': _bei,
    'from': _von,
    'to': _bis,
    'points': _punkte,
    'reference_band': _bezug,
    'curves': P(_ja, 'Alle Kurvenpunkte mit ausgeben', standard: false),
    'image': _bild,
    'save': P(_ja, 'Lauf als Daten ablegen', standard: true),
  }, true),
  'compare': ('2 bis 6 Entwürfe nebeneinander rechnen.', {
    'designs': P({'type': 'array', 'items': _entwurfSchema, 'minItems': 2, 'maxItems': 6}, 'Namen oder Entwürfe', pflicht: true),
    'at': _bei,
    'from': _von,
    'to': _bis,
    'points': _punkte,
    'reference_band': _bezug,
    'image': _bild,
  }, true),
  'variants': ('Viele Varianten auf einmal rechnen (bis 1.000.000): Werte rastern oder zufällig streuen und/oder Treiber durchprobieren, nach Regeln filtern und sortieren.', {
    'design': P(_entwurfSchema, 'Ausgangsentwurf', pflicht: true),
    'grid': P({'type': 'object'}, 'Pfad -> Liste oder {"from","to","step"}, z. B. {"br.vb": [60, 80], "br.fb": {"from": 35, "to": 55, "step": 5}}'),
    'drivers': P(_texte, 'Diese Treiber durchprobieren, auch wenn sie abgeschaltet sind'),
    'inch': P(_zahl, 'Alle rechenbaren Treiber dieser Größe in Zoll'),
    'manufacturer': P(_text, 'Alle rechenbaren Treiber dieses Herstellers (mit inch kombinierbar)'),
    'use': P(_bereich, 'Alle rechenbaren Treiber für HiFi, PA, Car-HiFi oder Instrumente (mit inch und manufacturer kombinierbar), all = auch abgeschaltete. Standard: was in driver_selection an ist'),
    'favorites': P(_ja, 'Nur die Favoriten des Benutzers, auch abgeschaltete und seine eigenen Treiber', standard: false),
    'driver_rules': P(_texte, 'Treiberfilter wie "aes_w>=500"'),
    'rules': P(_texte, 'Ergebnisregeln wie "max_spl_db>=115". Felder: f3_hz, f6_hz, f10_hz, reference_level_db, ripple_db, max_spl_db, z_min_ohm, fb_hz, air_volume_l, v_max_ms (m/s)'),
    'sort': P(_text, 'Kennzahl, kleinster Wert vorn; mit "-" davor größter vorn', standard: 'f3_hz'),
    'limit': P(_ganz, 'So viele beste zeigen', standard: 10),
    'xmax': P({
      'type': 'string',
      'enum': ['catalog', 'comparison'],
    }, 'Xmax-Definition: Angabe des Herstellers (catalog) oder Vergleichswert (comparison). Standard: comparison bei mehreren Treibern, sonst catalog'),
    'random': P(_ganz, 'Statt aller Rasterkombinationen so viele Zufallsvarianten zwischen kleinstem und größtem Rasterwert rechnen. Gut bei vielen Größen gleichzeitig. 0 = aus', standard: 0),
    'seed': P(_ganz, 'Startwert des Zufalls, gleicher Wert ergibt gleiche Varianten', standard: 1),
    'from': _von,
    'to': _bis,
    'points': _punkte,
    'reference_band': _bezug,
    'save': P(_ja, 'Alle Varianten als CSV ablegen', standard: true),
  }, true),
  'optimize': ('Maße eines Entwurfs mit festem Treiber optimieren: sucht mehrere verschiedene Vorschläge (lautester, tiefster, gleichmäßigster, kleinster, ausgewogener), die alle Grenzen einhalten, und nennt, was eine lockerere Vorgabe bringt. Geht es nicht, nennt er die kleinste Lockerung, die hilft.', {
    'design': P(_entwurfSchema, 'Bauform, Treiber und Endstufe aus diesem Entwurf. Filter und Weiche zählen nicht mit', pflicht: true),
    'from': _bandVon, 'to': _bandBis,
    'volume_max': P(_zahl, 'Luftvolumen höchstens in Litern, 0 = egal. Standard: wie im Entwurf'),
    'spl_min': _splMin, 'ripple_max': _welligMax, 'air_max': _luftMax,
    'z_min': P(_zahl, 'Impedanz mindestens in Ohm, 0 = egal', standard: 0),
    'seed': P(_ganz, 'Startwert des Zufalls, gleicher Wert ergibt gleiche Vorschläge', standard: 1),
    'name': P(_text, 'Den ersten Vorschlag unter diesem Namen speichern'),
    'overwrite': _ersetzen,
  }, true),
  'find_drivers': ('Passende Treiber für eine Bauform finden: passt die Maße an jeden Treiber einzeln an, rechnet hunderte Varianten je Treiber und zeigt die besten. Mit keep_dimensions bleiben die Maße eines fertigen Plans, nur der Treiber wird getauscht.', {
    'type': P(_typ, 'Gehäusetyp. Pflicht ohne design'),
    'design': P(_entwurfSchema, 'Startmaße, Umgebung und Treiberzahl aus diesem Entwurf. Filter und Weiche zählen nicht mit'),
    'keep_dimensions': P(_ja, 'Maße aus design festhalten und nur den Treiber tauschen, z. B. für einen fertigen Plan. Ob er hineinpasst, mit inch und driver_rules wie "depth_mm<=170" eingrenzen', standard: false),
    'goal': P({
      'type': 'string',
      'enum': ['low', 'loud', 'smooth', 'small', 'balanced'],
    }, 'low = spielt am tiefsten, loud = höchster Maximalpegel, smooth = gleichmäßigster Pegel, small = kleinste Box, balanced = ausgewogen. Bei low und small gewinnen ohne spl_min oft leise Treiber', standard: 'loud'),
    'from': _bandVon, 'to': _bandBis,
    'volume_max': P(_zahl, 'Luftvolumen höchstens in Litern'),
    'spl_min': _splMin,
    'ripple_max': P(_zahl, 'Welligkeit im Einsatzbereich höchstens in dB, 0 = egal. Standard: 6, mit keep_dimensions egal'),
    'air_max': P(_zahl, 'Luft in Ports und Kanälen höchstens in m/s bei vollem Pegel, 0 = egal. 17 für PA, 10 für HiFi. Standard: 17, mit keep_dimensions egal'),
    'z_min': P(_zahl, 'Impedanz mindestens in Ohm, 0 = egal. Standard: 2.4 (passt für 4-Ohm-Treiber), mit keep_dimensions egal'),
    'amplifier_w': P(_zahl, 'Leistung der Endstufe je Treiber in W, für alle Impedanzen gleich. Ohne Angabe begrenzt sie nicht'),
    'drivers_per_box': P(_ganz, 'Treiber je Box, Standard: wie im Entwurf, sonst 1'),
    'wiring': P({
      'type': 'string',
      'enum': ['parallel', 'series'],
    }, 'Mehrere Treiber parallel oder in Reihe, Standard: wie im Entwurf, sonst parallel'),
    'drivers': P(_texte, 'Nur diese Treiber, auch wenn sie abgeschaltet sind'),
    'inch': P(_zahl, 'Nur Treiber dieser Größe in Zoll'),
    'manufacturer': P(_text, 'Nur Treiber dieses Herstellers'),
    'use': P(_bereich, 'Nur Treiber für HiFi, PA, Car-HiFi oder Instrumente, all = auch abgeschaltete. Standard: was in driver_selection an ist'),
    'favorites': P(_ja, 'Nur die Favoriten des Benutzers, auch abgeschaltete und seine eigenen Treiber', standard: false),
    'driver_rules': P(_texte, 'Treiberfilter wie "aes_w>=500"'),
    'limit': P(_ganz, 'So viele beste zeigen', standard: 10),
    'name': P(_text, 'Den besten Entwurf unter diesem Namen speichern'),
    'overwrite': _ersetzen,
  }, true),
  'import_hornresp': ('Hornresp-Exportdatei (.txt) als Entwurf übernehmen.', {
    'file': P(_text, 'Pfad zur Datei', pflicht: true),
    'name': _entwurfsname,
    'rear_chamber': P({
      'type': 'string',
      'enum': ['volume', 'pipe'],
    }, 'Rückkammer als reines Volumen (volume, Hornresp masked) oder Rohr der Länge Lrc (pipe, unmasked)', standard: 'volume'),
    'amplifier': P(_ja, 'Auch Pamp und Iamp übernehmen und die Wärme wie Hornresp über die Wirkleistung begrenzen', standard: false),
    'save': _speichern,
    'overwrite': _ersetzen,
  }, true),
  'export': ('Kurven als csv, frd (Pegel) oder zma (Impedanz) oder den Entwurf für die App (app) schreiben.', {
    'design': _entwurf,
    'format': P({
      'type': 'string',
      'enum': ['csv', 'frd', 'zma', 'app'],
    }, 'Dateiformat', pflicht: true),
    'from': P(_zahl, 'Untere Frequenz in Hz', standard: 10.0),
    'to': P(_zahl, 'Obere Frequenz in Hz', standard: 2000.0),
    'points': P(_ganz, 'Anzahl Frequenzen', standard: 400),
  }, true),
  'load_project': ('Entwurf aus der gemeinsamen Projektdatei einer Box laden: den eingetragenen 1D-Entwurf, sonst aus Treiber, Nettovolumen und Port gebildet. Zeigt Herkunft, Ziele und Abweichungen.', {
    'project': _projekt,
    'name': P(_text, 'Name des Entwurfs, Standard: Name im Projekt'),
    'from_dimensions': P(_ja, 'Den eingetragenen 1D-Entwurf übergehen und neu aus den Kastenmaßen bilden', standard: false),
    'save': _speichern,
    'overwrite': _ersetzen,
  }, true),
  'save_to_project': ('Entwurf mit Kennzahlen, CSV, FRD und ZMA in die Projektdatei eintragen. Ohne write nur Vorschau: zeigt jede Änderung und schreibt nichts. Immer erst die Vorschau zeigen.', {
    'project': _projekt,
    'design': _entwurf,
    'result': P(_text, 'Name des Ergebnisses im Projekt, Standard: Name des Entwurfs'),
    'apply_dimensions': P(_ja, 'Auch die Portlänge des Entwurfs in die Kastenmaße schreiben', standard: false),
    'write': P(_ja, 'Wirklich eintragen', standard: false),
    'overwrite': P(_ja, 'Vorhandenes 1D-Ergebnis gleichen Namens ersetzen', standard: false),
    'reference_band': _bezug,
  }, true),
  'verify': ('Rechenkern gegen die Hornresp-Referenzfälle prüfen.', {}, false),
  'design_format': ('Das Dateiformat der Entwürfe als JSON-Schema ausgeben.', {}, false),
  'commands': ('Diese Befehle als maschinenlesbaren Vertrag ausgeben.', {}, false),
  'analyze': ('Weitere Kurven eines Entwurfs: jede Öffnung einzeln, Wirkungsgrad, Leistung, Strom, Druck an der Membran, Impedanz am Hals, Bündelung, Klirr der Luft, Leistungskompression, Impuls, Nachschwingen.', {
    'design': _entwurf,
    'what': P({
      'type': 'string',
      'enum': ['curves', 'openings', 'heat', 'radiation', 'impulse', 'decay', 'profile'],
    }, 'curves (Leistung, Strom, Wirkungsgrad, Druck, Hals), openings (jede Öffnung), heat (Leistungskompression), radiation (Bündelung, Klirr der Luft), impulse (Impuls), decay (Nachschwingen), profile (Fläche über dem Weg)', standard: 'curves'),
    'from': _von,
    'to': _bis,
    'points': P(_ganz, 'Anzahl Frequenzen', standard: 60),
    'fine': P(_ja, 'Wo Kurven biegen, von selbst feiner rechnen', standard: false),
  }, false),
  'suggest_dimensions': ('Entwurf mit Startwerten aus Lehrbuchformeln auf seinen Treiber auslegen (closed, br, tl, horn, od, th) und speichern.', {
    'design': _entwurf,
    'target': P(_zahl, 'Zielfrequenz in Hz, gebraucht von horn, od und th', standard: 40),
    'name': _neuerName,
    'overwrite': _ersetzen,
  }, true),
  'scale_design': ('Gehäuse im Ganzen größer oder kleiner machen: Längen mal Faktor, Flächen mal Faktor hoch 2, Volumen mal Faktor hoch 3. Der Treiber bleibt.', {
    'design': _entwurf,
    'factor': P(_zahl, 'Faktor auf alle Längen, 0,1 bis 10', pflicht: true),
    'name': _neuerName,
    'overwrite': _ersetzen,
  }, true),
  'export_hornresp': ('Entwurf als Hornresp-Datei (.txt) schreiben. Hinweise nennen alles, was die Datei nicht enthält.', {'design': _entwurf}, true),
  'export_akabak': ('Entwurf als AKABAK-Skript (Version 2) schreiben. Hinweise nennen alles, was das Skript nicht enthält.', {'design': _entwurf}, true),
};

const anleitung = '''
Der Open Horn Designer simuliert Lautsprechergehäuse und Basshörner in 1D (geprüft gegen Hornresp).
Ablauf: search_drivers -> new_design -> simulate, dann edit_design oder variants. Felder eines Typs zeigt types.
"Welcher 12-Zöller spielt in 80 Litern am tiefsten?": find_drivers (type br, goal low, volume_max 80, inch 12, spl_min nach Bedarf) passt die Maße an jeden Treiber an. from und to sind der Einsatzbereich, für einen Sub z. B. 35 bis 100 Hz.
"Mach aus diesem Treiber die beste Box": new_design, dann optimize. Zeig mehrere Vorschläge mit ihren Unterschieden, nenne levers, und bei requirements_met false die Auswege aus ways_out statt selbst Grenzen zu lockern.
Welcher Treiber passt in einen fertigen Plan: Box mit new_design oder import_hornresp anlegen, dann find_drivers mit keep_dimensions, inch und amplifier_w.
Ein eigenes Raster: new_design, dann variants; dazu eine Regel für max_spl_db, ripple_db oder v_max_ms, sonst gewinnt eine unbrauchbare Abstimmung.
Soll es HiFi, PA, Car-HiFi oder ein Instrumentenverstärker werden, bei search_drivers, find_drivers und variants use angeben. Dauerhaft abschalten (Bereich, Hersteller, einzelne Treiber): driver_selection.
"Welcher meiner Favoriten passt am besten in 80 Liter?": find_drivers mit favorites und volume_max. favorite_drivers zeigt und ändert die Liste; ändern nur, wenn der Benutzer es möchte.
Ergebnisse immer als SIMULIERT nennen, nie als gemessen; Treiberwerte sind Datenblattwerte. Hinweise im Ergebnis (notes) weitergeben.
Projektdatei einer Box: load_project, ändern, dann save_to_project erst ohne write und die Änderungen zeigen.
1D ist Vorauswahl: Abstrahlverhalten und gefaltete Hörner im Detail brauchen 3D.
suggest_dimensions gibt Startwerte aus Formeln, analyze zeigt weitere Kurven. Filter, Weiche und Raum stehen im Entwurf unter env (siehe design_format).''';

/// Alle "description" eines Schemas.
Iterable<String> _beschreibungen(Object? x) sync* {
  if (x is Map) {
    if (x['description'] case final String s) yield s;
    for (final v in x.values) yield* _beschreibungen(v);
  } else if (x is List) {
    for (final v in x) yield* _beschreibungen(v);
  }
}

/// Alle Texte dieser Tabelle, die uebersetzt werden.
Set<String> befehlstexte() => {
      art, anleitung, //
      for (final (text, ps, _) in befehlstabelle.values) ...[text, for (final p in ps.values) ...[p.text, ..._beschreibungen(p.schema)]],
    };
