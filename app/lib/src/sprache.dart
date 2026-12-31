/// Sprachen der Oberflaeche. Die deutschen Texte stehen im Quelltext, jede weitere Sprache ist eine Datei in assets/sprachen.
/// Eine neue Sprache braucht keine Zeile Programm, siehe docs/de/sprachen.md.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:horn_kern/horn_kern.dart' show deutscheMeldung, fuelle, uebersetzer;

final class Sprache {
  /// Kennung nach BCP 47, zum Beispiel "en" oder "pt-BR". So heisst auch die Datei.
  final String kennung;
  final Map<String, String> texte;
  const Sprache(this.kennung, this.texte);
  factory Sprache.ausDatei(String kennung, String json) => Sprache(kennung, (jsonDecode(json) as Map).cast<String, String>());

  /// Name in der eigenen Sprache.
  String get name => texte['@name'] ?? kennung;

  /// Dezimalzeichen, Komma oder Punkt.
  String get dezimal => texte['@dezimal'] ?? '.';
}

const deutscheSprache = Sprache('de', {'@name': 'Deutsch', '@dezimal': ','});

/// Alle eingebauten Sprachen, Deutsch zuerst.
Map<String, Sprache> sprachen = {'de': deutscheSprache};

/// Die Sprache, in der die App gerade spricht. Wer sie wechselt, baut die Oberflaeche neu auf.
final aktiveSprache = ValueNotifier<Sprache>(deutscheSprache);

/// Liest alle Dateien aus assets/sprachen.
Future<void> ladeSprachen(AssetBundle paket) async {
  const ordner = 'assets/sprachen/';
  final dateien = [for (final a in (await AssetManifest.loadFromAssetBundle(paket)).listAssets()) if (a.startsWith(ordner) && a.endsWith('.json')) a]..sort();
  sprachen = {
    'de': deutscheSprache,
    for (final d in dateien)
      if (d.substring(ordner.length, d.length - 5) case final k) k: Sprache.ausDatei(k, await paket.loadString(d)),
  };
}

/// Passende Sprache: die gewaehlte, sonst die erste des Systems, die es hier gibt, sonst Englisch.
Sprache findeSprache(String wahl, Iterable<String> system) {
  if (sprachen[wahl] case final s?) return s;
  for (final x in system) {
    if (sprachen[x] ?? sprachen[x.split('-').first] case final s?) return s;
  }
  return sprachen['en'] ?? deutscheSprache;
}

Iterable<String> get _system => [for (final l in PlatformDispatcher.instance.locales) l.toLanguageTag()];

/// Sprache, die ohne eigene Wahl gilt.
Sprache get systemSprache => findeSprache('', _system);

/// Sprache setzen, leer heisst wie das System.
void setzeSprache(String wahl) {
  verbindeKern();
  aktiveSprache.value = findeSprache(wahl, _system);
}

/// Fehler und Hinweise des Rechenkerns kommen ab jetzt in der aktiven Sprache.
void verbindeKern() => uebersetzer = (vorlage, werte) => tr(deutscheMeldung(vorlage), werte);

String _in(Sprache s, String vorlage, List<Object?> werte) => fuelle(s.texte[vorlage] ?? (s.kennung == 'de' ? null : sprachen['en']?.texte[vorlage]) ?? vorlage.split('|').first, werte);

/// Text in der aktiven Sprache. [vorlage] ist der deutsche Text, {0}, {1} … sind Platzhalter fuer [werte].
/// Hat ein deutsches Wort zwei Bedeutungen, steht hinter | welche gemeint ist. Das wird nicht angezeigt.
/// Fehlt eine Uebersetzung, erscheint der englische Text, sonst der deutsche.
String tr(String vorlage, [List<Object?> werte = const []]) => _in(aktiveSprache.value, vorlage, werte);

/// Derselbe Text in allen Sprachen, um einen frueher erzeugten Text wiederzuerkennen.
Set<String> trAlle(String vorlage, [List<Object?> werte = const []]) => {for (final s in sprachen.values) _in(s, vorlage, werte)};
