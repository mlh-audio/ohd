/// Die festen Befehle. EINE Tabelle, daraus entstehen Kommandozeile und MCP-Server.
///
/// Name, Angaben und Ergebnisfelder sind ein fester Vertrag (Vertrag 1). Neues kommt nur dazu.
library;

const vertrag = 1;
const kern = 'open-horn-designer 0.1 (Dart)';
const art = 'simuliert (1D, verlustfrei), nicht gemessen';
const maxVarianten = 1000000;

/// Eine Angabe: JSON-Schema, Beschreibung, Pflicht oder Standardwert.
final class P {
  final Map<String, Object?> schema;
  final String text;
  final bool pflicht;
  final Object? standard;
  const P(this.schema, this.text, {this.pflicht = false, this.standard});
}

/// Name: (Beschreibung, Angaben, schreibt Dateien?)
const befehlstabelle = <String, (String, Map<String, P>, bool)>{
  'typen': ("Gehaeusetypen mit allen Feldern, Einheiten, Grenzen und Standardwerten zeigen. Mit typ auch Treiber- und Umgebungsfelder.", {
    'typ': P({"type": "string", "enum": ["closed", "br", "bp", "tl", "horn", "od", "th", "pf", "ph", "pm", "ch", "bp6s", "bp6p", "bp8s", "bp8p", "bpa", "bpb", "bpc", "dbr", "abc"]}, "Nur diesen Typ zeigen"),
  }, false),
  'treiber_suchen': ("Treiberdatenbank (Datenblattwerte) durchsuchen und filtern.", {
    'text': P({"type": "string"}, "Teil von Hersteller oder Modell"),
    'zoll': P({"type": "number"}, "Groesse in Zoll"),
    'hersteller': P({"type": "string"}, "Hersteller"),
    'art': P({"type": "string", "enum": ["Konus", "Koax", "Kompression", "Hochtöner", "Hörner", "alle"]}, "Produktart", standard: "Konus"),
    'bereich': P({"type": "string", "enum": ["hifi", "pa", "car", "instrumente", "alle"]}, "Nur Treiber fuer HiFi (auch Studio, Heimkino), PA (auch Beschallung), Car-HiFi oder Instrumente (Gitarre, Bass). Manche gehoeren zu mehreren. alle = auch abgeschaltete Treiber. Standard: was in treiberauswahl an ist"),
    'regeln': P({"type": "array", "items": {"type": "string"}}, "Regeln wie \"xmax_vergleich_mm>=7\". Felder: zoll, impedanz_ohm, fs_hz, qts, vas_l, bl_tm, sd_cm2, xmax_mm, xmax_vergleich_mm, aes_w"),
    'nur_rechenbare': P({"type": "boolean"}, "Nur Treiber mit vollstaendigen Werten", standard: true),
    'anzahl': P({"type": "integer"}, "Hoechstens so viele zeigen", standard: 30),
  }, false),
  'treiberauswahl': ("Einstellen, welche Treiber treiber_suchen, treiber_finden und varianten nehmen. Gilt dauerhaft, auch fuer die Treiberseite der App. Ohne Angaben nur zeigen.", {
    'bereich': P({"type": "string", "enum": ["hifi", "pa", "car", "instrumente", "alle"]}, "Nur diesen Bereich nehmen, alle = jeden"),
    'aus': P({"type": "array", "items": {"type": "string"}}, "Abschalten: hifi, pa, car, instrumente, Hersteller oder einzelne Treiber. Ein Treiber mit mehreren Bereichen bleibt dabei, solange einer an ist"),
    'an': P({"type": "array", "items": {"type": "string"}}, "Einschalten: hifi, pa, car, instrumente, Hersteller oder einzelne Treiber. Ein einzelner Treiber geht vor Hersteller und Bereich"),
    'zuruecksetzen': P({"type": "boolean"}, "Zuerst alles wieder einschalten", standard: false),
  }, true),
  'treiber_zeigen': ("Einen Treiber mit Simulationswerten, Einbaumassen und Datenluecken zeigen.", {
    'name': P({"type": "string"}, "Hersteller und Modell, z. B. \"B&C 12NDL88\"", pflicht: true),
  }, false),
  'entwurf_neu': ("Neuen Entwurf aus Typ, Treiber und Werten anlegen und speichern.", {
    'typ': P({"type": "string", "enum": ["closed", "br", "bp", "tl", "horn", "od", "th", "pf", "ph", "pm", "ch", "bp6s", "bp6p", "bp8s", "bp8p", "bpa", "bpb", "bpc", "dbr", "abc"]}, "Gehaeusetyp", pflicht: true),
    'treiber': P({"type": "string"}, "Treiber aus der Datenbank", pflicht: true),
    'name': P({"type": "string"}, "Name des Entwurfs", pflicht: true),
    'setze': P({"type": "object", "description": "Pfad -> Wert, z. B. {\"br.vb\": 80, \"br.fb\": 45}. Pfade zeigt \"typen\"."}, "Abweichungen vom Standard"),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'entwurf_aendern': ("Entwurf aendern (Werte, Treiber) und unter neuem Namen speichern.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'setze': P({"type": "object", "description": "Pfad -> Wert, z. B. {\"br.vb\": 80, \"br.fb\": 45}. Pfade zeigt \"typen\"."}, "Neue Werte"),
    'treiber': P({"type": "string"}, "Anderer Treiber aus der Datenbank"),
    'name': P({"type": "string"}, "Neuer Name"),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'entwuerfe': ("Gespeicherte Entwuerfe auflisten.", {
  }, false),
  'rechnen': ("Einen Entwurf rechnen: untere Grenze, Pegel, Maximalpegel, Impedanz, Hub, Hinweise. 1D-Simulation in Sekundenbruchteilen.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'bei': P({"type": "array", "items": {"type": "number"}}, "Frequenzen in Hz fuer die Ergebnistabelle, Standard Terzen"),
    'von': P({"type": "number"}, "Untere Frequenz in Hz", standard: 15.0),
    'bis': P({"type": "number"}, "Obere Frequenz in Hz", standard: 400.0),
    'punkte': P({"type": "integer"}, "Anzahl Frequenzen", standard: 170),
    'bezug': P({"type": "array", "items": {"type": "number"}}, "Band in Hz, dessen Mittelwert Bezug fuer f3/f6/f10 ist. Standard 60 und 150 (Bass); fuer Tops hoeher legen"),
    'kurven': P({"type": "boolean"}, "Alle Kurvenpunkte mit ausgeben", standard: false),
    'bild': P({"type": "boolean"}, "Diagramm als PNG erzeugen", standard: false),
    'speichern': P({"type": "boolean"}, "Lauf als Daten ablegen", standard: true),
  }, true),
  'vergleichen': ("2 bis 6 Entwuerfe nebeneinander rechnen.", {
    'entwuerfe': P({"type": "array", "items": {"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "minItems": 2, "maxItems": 6}, "Namen oder Entwuerfe", pflicht: true),
    'bei': P({"type": "array", "items": {"type": "number"}}, "Frequenzen in Hz fuer die Ergebnistabelle, Standard Terzen"),
    'von': P({"type": "number"}, "Untere Frequenz in Hz", standard: 15.0),
    'bis': P({"type": "number"}, "Obere Frequenz in Hz", standard: 400.0),
    'punkte': P({"type": "integer"}, "Anzahl Frequenzen", standard: 170),
    'bezug': P({"type": "array", "items": {"type": "number"}}, "Band in Hz, dessen Mittelwert Bezug fuer f3/f6/f10 ist. Standard 60 und 150 (Bass); fuer Tops hoeher legen"),
    'bild': P({"type": "boolean"}, "Diagramm als PNG erzeugen", standard: false),
  }, true),
  'varianten': ("Viele Varianten auf einmal rechnen (bis 1.000.000 auf einmal): Werte rastern oder zufaellig streuen und/oder Treiber durchprobieren, nach Regeln filtern und sortieren.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Ausgangsentwurf", pflicht: true),
    'raster': P({"type": "object"}, "Pfad -> Liste oder {\"von\",\"bis\",\"schritt\"}, z. B. {\"br.vb\": [60, 80], \"br.fb\": {\"von\": 35, \"bis\": 55, \"schritt\": 5}}"),
    'treiber': P({"type": "array", "items": {"type": "string"}}, "Diese Treiber durchprobieren, auch wenn sie abgeschaltet sind"),
    'zoll': P({"type": "number"}, "Alle rechenbaren Treiber dieser Groesse"),
    'hersteller': P({"type": "string"}, "Alle rechenbaren Treiber dieses Herstellers (mit zoll kombinierbar)"),
    'bereich': P({"type": "string", "enum": ["hifi", "pa", "car", "instrumente", "alle"]}, "Alle rechenbaren Treiber fuer HiFi, PA, Car-HiFi oder Instrumente (mit zoll und hersteller kombinierbar), alle = auch abgeschaltete. Standard: was in treiberauswahl an ist"),
    'treiberregeln': P({"type": "array", "items": {"type": "string"}}, "Treiberfilter wie \"aes_w>=500\""),
    'regeln': P({"type": "array", "items": {"type": "string"}}, "Ergebnisregeln wie \"max_spl_db>=115\". Felder: f3_hz, f6_hz, f10_hz, bezugspegel_db, welligkeit_db, max_spl_db, z_min_ohm, fb_hz, luftvolumen_l, v_max_ms"),
    'sortieren': P({"type": "string"}, "Kennzahl, kleinster Wert zuerst; mit \"-\" davor groesster zuerst", standard: "f3_hz"),
    'anzahl': P({"type": "integer"}, "So viele beste zeigen", standard: 10),
    'xmax': P({"type": "string", "enum": ["katalog", "vergleich"]}, "Xmax-Definition. Standard: vergleich bei mehreren Treibern, sonst katalog"),
    'zufall': P({"type": "integer"}, "Statt aller Rasterkombinationen so viele Zufallsvarianten zwischen kleinstem und groesstem Rasterwert rechnen. Gut bei vielen Groessen gleichzeitig. 0 = aus", standard: 0),
    'saat': P({"type": "integer"}, "Startwert des Zufalls, gleicher Wert ergibt gleiche Varianten", standard: 1),
    'von': P({"type": "number"}, "Untere Frequenz in Hz", standard: 15.0),
    'bis': P({"type": "number"}, "Obere Frequenz in Hz", standard: 400.0),
    'punkte': P({"type": "integer"}, "Anzahl Frequenzen", standard: 170),
    'bezug': P({"type": "array", "items": {"type": "number"}}, "Band in Hz, dessen Mittelwert Bezug fuer f3/f6/f10 ist. Standard 60 und 150 (Bass); fuer Tops hoeher legen"),
    'speichern': P({"type": "boolean"}, "Alle Varianten als CSV ablegen", standard: true),
  }, true),
  'treiber_finden': ("Passende Treiber fuer eine Bauform finden: passt die Masse an jeden Treiber einzeln an, rechnet hunderte Varianten je Treiber und zeigt die besten. Fuer feste Masse oder ein eigenes Raster: varianten.", {
    'typ': P({"type": "string", "enum": ["closed", "br", "bp", "tl", "horn", "od", "th", "pf", "ph", "pm", "ch", "bp6s", "bp6p", "bp8s", "bp8p", "bpa", "bpb", "bpc", "dbr", "abc"]}, "Gehaeusetyp. Pflicht ohne entwurf"),
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Startmasse, Umgebung und Treiberzahl aus diesem Entwurf. Filter und Weiche zaehlen nicht mit"),
    'ziel': P({"type": "string", "enum": ["tief", "laut", "glatt"]}, "tief = tiefste untere Grenze, laut = hoechster Maximalpegel, glatt = gleichmaessigster Pegel", standard: "tief"),
    'volumen_max': P({"type": "number"}, "Luftvolumen hoechstens in Litern"),
    'f3_max': P({"type": "number"}, "Untere Grenze (-3 dB) hoechstens in Hz"),
    'spl_min': P({"type": "number"}, "Maximalpegel von 45 bis 120 Hz mindestens in dB. Ohne Angabe gewinnen bei tief oft kleine, leise Treiber"),
    'z_min': P({"type": "number"}, "Impedanz mindestens in Ohm, 0 = egal", standard: 3),
    'umax': P({"type": "number"}, "Endstufe hoechstens in V (effektiv), Standard: wie im Entwurf, sonst 60"),
    'treiber_je_box': P({"type": "integer"}, "Treiber je Box, Standard: wie im Entwurf, sonst 1"),
    'schaltung': P({"type": "string", "enum": ["parallel", "seriell"]}, "Mehrere Treiber parallel oder in Reihe, Standard: wie im Entwurf, sonst parallel"),
    'treiber': P({"type": "array", "items": {"type": "string"}}, "Nur diese Treiber, auch wenn sie abgeschaltet sind"),
    'zoll': P({"type": "number"}, "Nur Treiber dieser Groesse"),
    'hersteller': P({"type": "string"}, "Nur Treiber dieses Herstellers"),
    'bereich': P({"type": "string", "enum": ["hifi", "pa", "car", "instrumente", "alle"]}, "Nur Treiber fuer HiFi, PA, Car-HiFi oder Instrumente, alle = auch abgeschaltete. Standard: was in treiberauswahl an ist"),
    'treiberregeln': P({"type": "array", "items": {"type": "string"}}, "Treiberfilter wie \"aes_w>=500\""),
    'anzahl': P({"type": "integer"}, "So viele beste zeigen", standard: 10),
    'name': P({"type": "string"}, "Den besten Entwurf unter diesem Namen speichern"),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'hornresp_lesen': ("Hornresp-Exportdatei (.txt) als Entwurf uebernehmen.", {
    'datei': P({"type": "string"}, "Pfad zur Datei", pflicht: true),
    'name': P({"type": "string"}, "Name des Entwurfs"),
    'rueckkammer': P({"type": "string", "enum": ["volumen", "rohr"]}, "Rueckkammer als reines Volumen (Hornresp masked) oder Rohr der Laenge Lrc (unmasked)", standard: "volumen"),
    'endstufe': P({"type": "boolean"}, "Auch Pamp und Iamp uebernehmen und die Waerme wie Hornresp ueber die Wirkleistung begrenzen", standard: false),
    'speichern': P({"type": "boolean"}, "Entwurf speichern", standard: true),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'exportieren': ("Kurven als csv, frd (Pegel) oder zma (Impedanz) oder den Entwurf fuer die Horn-App schreiben.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'format': P({"type": "string", "enum": ["csv", "frd", "zma", "app"]}, "Dateiformat", pflicht: true),
    'von': P({"type": "number"}, "Untere Frequenz in Hz", standard: 10.0),
    'bis': P({"type": "number"}, "Obere Frequenz in Hz", standard: 2000.0),
    'punkte': P({"type": "integer"}, "Anzahl Frequenzen", standard: 400),
  }, true),
  'projekt_laden': ("Entwurf aus der gemeinsamen Projektdatei einer Box laden: den eingetragenen 1D-Entwurf, sonst aus Treiber, Nettovolumen und Port gebildet. Zeigt Herkunft, Ziele und Abweichungen.", {
    'projekt': P({"type": "string"}, "Pfad zur Projektdatei (*.projekt.json)", pflicht: true),
    'name': P({"type": "string"}, "Name des Entwurfs, Standard: Name im Projekt"),
    'aus_massen': P({"type": "boolean"}, "Den eingetragenen 1D-Entwurf uebergehen und neu aus den Kastenmassen bilden", standard: false),
    'speichern': P({"type": "boolean"}, "Entwurf speichern", standard: true),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'projekt_eintragen': ("Entwurf mit Kennzahlen, CSV, FRD und ZMA in die Projektdatei eintragen. Ohne schreiben nur Vorschau: zeigt jede Aenderung und schreibt nichts. Immer zuerst die Vorschau zeigen.", {
    'projekt': P({"type": "string"}, "Pfad zur Projektdatei (*.projekt.json)", pflicht: true),
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'ergebnis': P({"type": "string"}, "Name des Ergebnisses im Projekt, Standard: Name des Entwurfs"),
    'masse_uebernehmen': P({"type": "boolean"}, "Auch die Portlaenge des Entwurfs in die Kastenmasse schreiben", standard: false),
    'schreiben': P({"type": "boolean"}, "Wirklich eintragen", standard: false),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenes 1D-Ergebnis gleichen Namens ersetzen", standard: false),
    'bezug': P({"type": "array", "items": {"type": "number"}}, "Band in Hz, dessen Mittelwert Bezug fuer f3/f6/f10 ist. Standard 60 und 150 (Bass); fuer Tops hoeher legen"),
  }, true),
  'pruefen': ("Rechenkern gegen die Hornresp-Referenzfaelle pruefen.", {
  }, false),
  'entwurfsformat': ("Das Dateiformat der Entwuerfe als JSON-Schema ausgeben.", {
  }, false),
  'befehle': ("Diese Befehle als maschinenlesbaren Vertrag ausgeben.", {
  }, false),
  'auswerten': ("Weitere Kurven eines Entwurfs: jede Oeffnung einzeln, Wirkungsgrad, Leistung, Strom, Druck an der Membran, Impedanz am Hals, Buendelung, Klirr der Luft, Leistungskompression, Impuls, Nachschwingen.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'was': P({"type": "string", "enum": ["kurven", "oeffnungen", "waerme", "abstrahlung", "impuls", "nachschwingen", "verlauf"]}, "kurven (Leistung, Strom, Wirkungsgrad, Druck, Hals), oeffnungen, waerme (Leistungskompression), abstrahlung (Buendelung, Klirr der Luft), impuls, nachschwingen, verlauf (Flaeche ueber dem Weg)", standard: "kurven"),
    'von': P({"type": "number"}, "Untere Frequenz in Hz", standard: 15.0),
    'bis': P({"type": "number"}, "Obere Frequenz in Hz", standard: 400.0),
    'punkte': P({"type": "integer"}, "Anzahl Frequenzen", standard: 60),
    'fein': P({"type": "boolean"}, "Wo Kurven biegen, von selbst feiner rechnen", standard: false),
  }, false),
  'auslegen': ("Entwurf mit Startwerten aus Lehrbuchformeln auf seinen Treiber auslegen (closed, br, tl, horn, od, th) und speichern.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'ziel': P({"type": "number"}, "Zielfrequenz in Hz, gebraucht von horn, od und th", standard: 40),
    'name': P({"type": "string"}, "Neuer Name"),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'groesse_aendern': ("Gehaeuse im Ganzen groesser oder kleiner machen: Laengen mal Faktor, Flaechen mal Faktor hoch 2, Volumen mal Faktor hoch 3. Der Treiber bleibt.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
    'faktor': P({"type": "number"}, "Faktor auf alle Laengen, 0,1 bis 10", pflicht: true),
    'name': P({"type": "string"}, "Neuer Name"),
    'ueberschreiben': P({"type": "boolean"}, "Vorhandenen Entwurf gleichen Namens ersetzen", standard: false),
  }, true),
  'hornresp_schreiben': ("Entwurf als Hornresp-Datei (.txt) schreiben. Hinweise nennen alles, was die Datei nicht enthaelt.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
  }, true),
  'akabak_schreiben': ("Entwurf als AKABAK-Skript (Version 2) schreiben. Hinweise nennen alles, was das Skript nicht enthaelt.", {
    'entwurf': P({"anyOf": [{"type": "string", "description": "Name eines gespeicherten Entwurfs"}, {"type": "object", "description": "Entwurf als JSON"}]}, "Name oder Entwurf", pflicht: true),
  }, true),
};

const anleitung = '''
Der Open Horn Designer simuliert Lautsprechergehaeuse und Bass-Hoerner in 1D (geprueft gegen Hornresp).
Ablauf: treiber_suchen -> entwurf_neu -> rechnen, dann entwurf_aendern oder varianten. Felder eines Typs zeigt typen.
"Welcher 12er spielt in 80 Litern am tiefsten?": treiber_finden (br, ziel tief, volumen_max 80, zoll 12, spl_min nach Bedarf) passt die Masse an jeden Treiber an.
Feste Masse oder ein eigenes Raster: entwurf_neu, dann varianten; dazu eine Regel fuer max_spl_db, welligkeit_db oder v_max_ms, sonst gewinnt eine unbrauchbare Abstimmung.
Soll es HiFi, PA, Car-HiFi oder ein Instrumentenverstaerker werden, bei treiber_suchen, treiber_finden und varianten bereich angeben. Dauerhaft abschalten (Bereich, Hersteller, einzelne Treiber): treiberauswahl.
Ergebnisse immer als SIMULIERT nennen, nie als gemessen; Treiberwerte sind Datenblattwerte. Hinweise im Ergebnis weitergeben.
Projektdatei einer Box: projekt_laden, aendern, dann projekt_eintragen erst ohne schreiben und die Aenderungen zeigen.
1D ist Vorauswahl: Abstrahlverhalten und gefaltete Hoerner im Detail braucht 3D.
auslegen gibt Startwerte aus Formeln, auswerten zeigt weitere Kurven. Filter, Weiche und Raum stehen im Entwurf unter env (siehe entwurfsformat).''';
