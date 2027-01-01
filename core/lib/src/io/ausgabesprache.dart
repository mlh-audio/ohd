/// Sprache von Hilfe, Hinweisen und Fehlern in Kommandozeile und MCP-Server. Befehle, Angaben und Ergebnisfelder bleiben immer englisch.
library;

import 'dart:io';

import '../entwurf.dart';
import '../text.dart';
import 'sprachtexte.dart';

const standardsprache = 'en';

/// Alle Sprachen, die das Programm kennt. Deutsch steht im Quelltext.
List<String> get ausgabesprachen => [...sprachtexte.keys, 'de']..sort();

String? _aktiv;

/// Eingestellte Sprache, null = keine, dann bleiben Meldungen deutsch.
String? get ausgabesprache => _aktiv;

/// Setzt die Sprache fuer alle Meldungen des Kerns, null schaltet die Uebersetzung wieder ab.
void setzeAusgabesprache(String? s) {
  if (s == null) {
    _aktiv = uebersetzer = null;
    return;
  }
  final k = ausgabesprachen.where((x) => x.toLowerCase() == s.trim().toLowerCase().replaceAll('_', '-')).firstOrNull;
  if (k == null) throw Fehler(meldung('Die Sprache "{0}" gibt es nicht. Möglich: {1}', [s, ausgabesprachen.join(', ')]));
  final texte = sprachtexte[k], ersatz = k == 'de' ? null : sprachtexte[standardsprache];
  _aktiv = k;
  uebersetzer = (vorlage, werte) {
    final de = deutscheMeldung(vorlage);
    return fuelle(texte?[de] ?? ersatz?[de] ?? de, werte);
  };
}

/// Nimmt --lang aus den Angaben [a] und stellt die Sprache ein: --lang, sonst OHD_LANG, sonst Englisch.
List<String> nimmSprache(List<String> a, {Map<String, String>? umgebung}) {
  setzeAusgabesprache(standardsprache); // damit auch der Fehler ueber eine falsche Sprache lesbar ist
  final rest = <String>[];
  String? wahl;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == '--lang') {
      wahl = i + 1 < a.length ? a[++i] : throw Fehler(meldung('--{0}: hier fehlt der Wert', ['lang']));
    } else if (a[i].startsWith('--lang=')) {
      wahl = a[i].substring(7);
    } else {
      rest.add(a[i]);
    }
  }
  wahl ??= (umgebung ?? Platform.environment)['OHD_LANG'];
  if (wahl != null && wahl.isNotEmpty) setzeAusgabesprache(wahl);
  return rest;
}
