/// Dateien: Datenordner, gespeicherte Entwuerfe, Treiberdatenbank.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../entwurf.dart';
import '../favoriten.dart';
import '../text.dart';
import '../treiber.dart';
import '../treiberauswahl.dart';

String pfad(String a, [String? b, String? c, String? d]) => [a, ?b, ?c, ?d].join(Platform.pathSeparator);
final _trenner = RegExp(r'[/\\]');
String _ordnerVon(String p) => File(p).parent.path;

String get datenOrdner {
  final e = Platform.environment;
  for (final k in ['OHD_DATA', 'OHD_DATEN', 'HORNLAB_DATEN']) if ((e[k] ?? '').isNotEmpty) return e[k]!;
  // Die App laeuft auf dem Mac abgeschottet, HOME zeigt dort in ihren Container
  return pfad((e['HOME'] ?? e['USERPROFILE'] ?? '.').replaceFirst(RegExp(r'/Library/Containers/[^/]+/Data/?$'), ''), 'OpenHornDesigner');
}

/// Unterordner. Einen vorhandenen mit dem frueheren deutschen Namen benutzt das Programm weiter.
String _unter(String neu, String alt) {
  final n = pfad(datenOrdner, neu), a = pfad(datenOrdner, alt);
  return !Directory(n).existsSync() && Directory(a).existsSync() ? a : n;
}

String get _entwuerfeOrdner => _unter('designs', 'entwuerfe');
String get _laeufeOrdner => _unter('runs', 'laeufe');
String get bilderOrdner => _unter('images', 'bilder');

String get _auswahlPfad => pfad(datenOrdner, 'treiberauswahl.json');

/// Was die automatische Suche nimmt. Ohne Datei ist alles an.
Treiberauswahl ladeTreiberauswahl() {
  final f = File(_auswahlPfad);
  if (!f.existsSync()) return const Treiberauswahl();
  try {
    return Treiberauswahl.ausJson(jsonDecode(f.readAsStringSync()));
  } catch (_) {
    throw Fehler(meldung('{0} ist nicht lesbar. Datei löschen, dann sind wieder alle Treiber an.', [f.path]));
  }
}

String speichereTreiberauswahl(Treiberauswahl a) => schreibe(_auswahlPfad, js(a.toJson()));

String get _favoritenPfad => pfad(datenOrdner, 'favoriten.json');

Favoriten ladeFavoriten() {
  final f = File(_favoritenPfad);
  if (!f.existsSync()) return const Favoriten();
  try {
    return Favoriten.ausJson(jsonDecode(f.readAsStringSync()));
  } catch (_) {
    throw Fehler(meldung('{0} ist nicht lesbar. Datei reparieren oder löschen, dann beginnt die Favoritenliste neu.', [f.path]));
  }
}

/// Liest vor jeder Aenderung neu, damit App und Befehle sich nichts ueberschreiben.
({Favoriten neu, String datei}) aendereFavoriten(Favoriten Function(Favoriten) tun) {
  final neu = tun(ladeFavoriten());
  return (neu: neu, datei: schreibe(_favoritenPfad, js(neu.toJson())));
}

String dateiname(String s) {
  const um = {'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss', 'Ä': 'Ae', 'Ö': 'Oe', 'Ü': 'Ue'};
  var x = s.trim().replaceAllMapped(RegExp('[äöüßÄÖÜ]'), (t) => um[t[0]]!).replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_').replaceAll(RegExp(r'^[._-]+|[._-]+$'), '');
  x = kuerze(x, 80);
  if (x.isEmpty) throw Fehler(meldung('Der Name braucht Buchstaben oder Ziffern'));
  return x;
}

String js(Object? o) => const JsonEncoder.withIndent(' ').convert(o);

/// Erst daneben schreiben, dann umbenennen: Es gibt nie eine halbe Datei.
String schreibe(String p, Object inhalt) {
  final f = File(p), t = File('$p.$pid.tmp');
  try {
    f.parent.createSync(recursive: true);
    inhalt is String ? t.writeAsStringSync(inhalt) : t.writeAsBytesSync(inhalt as List<int>);
    t.renameSync(p);
  } on FileSystemException catch (e) {
    throw Fehler(meldung('{0} lässt sich nicht schreiben: {1}', [p, e.osError?.message ?? e.message]));
  }
  return p;
}

String _entwurfPfad(String name) => pfad(_entwuerfeOrdner, '${dateiname(name)}.json');

({List<Json> entwuerfe, String ordner}) entwurfsliste() {
  final o = Directory(_entwuerfeOrdner);
  final namen = o.existsSync() ? ([for (final f in o.listSync()) if (f is File && f.path.endsWith('.json')) f.path.split(_trenner).last]..sort()) : const <String>[];
  return (
    ordner: o.path,
    entwuerfe: [
      for (final n in namen)
        () {
          final name = n.substring(0, n.length - 5);
          try {
            final d = jsonDecode(File(pfad(o.path, n)).readAsStringSync());
            return {'name': name, 'type': d['type'] as String, 'driver': d['drv']['label']};
          } catch (_) {
            return {'name': name, 'error': meldung('nicht lesbar')};
          }
        }(),
    ],
  );
}

/// Entwurf aus einem Objekt oder ueber den Namen aus dem Ordner der Entwuerfe.
Json ladeEntwurf(Object ref) {
  if (ref is Map) return pruefe(ref);
  final f = File(_entwurfPfad(ref as String));
  if (!f.existsSync()) {
    final da = entwurfsliste().entwuerfe.map((x) => x['name']).join(', ');
    throw Fehler(meldung('Entwurf "{0}" gibt es nicht. Vorhanden: {1}', [ref, da.isEmpty ? meldung('noch keiner') : da]));
  }
  try {
    return pruefe(jsonDecode(f.readAsStringSync()));
  } on FormatException {
    throw Fehler(meldung('Entwurf "{0}" ist kein gültiges JSON', [ref]));
  }
}

String speichereEntwurf(Json d, bool ueberschreiben) {
  final p = _entwurfPfad(d['name']), f = File(p);
  if (f.existsSync() && !ueberschreiben) {
    try {
      if (gleich(jsonDecode(f.readAsStringSync()), d)) return p;
    } on FormatException catch (_) {}
    throw Fehler(meldung('Entwurf "{0}" gibt es schon. Anderen Namen nehmen oder overwrite setzen.', [d['name']]));
  }
  return schreibe(p, js(d));
}

String fingerabdruck(List<int> x, int n) => sha256.convert(x).toString().substring(0, n);

/// Ordner fuer einen Lauf. Gleicher Inhalt gibt den gleichen Ordner, nichts liegt doppelt.
String laufOrdner(String name, String art, Object inhalt) {
  final w = Directory(_laeufeOrdner)..createSync(recursive: true);
  final ende = '_${art}_${dateiname(name)}_${fingerabdruck(utf8.encode(jsonEncode(inhalt)), 8)}';
  final da = [for (final o in w.listSync()) if (o is Directory && o.path.endsWith(ende)) o.path]..sort();
  return da.isNotEmpty ? da.first : pfad(w.path, DateTime.now().toIso8601String().substring(0, 10) + ende);
}

/// Zeit mit Zeitzone, auf Sekunden.
String jetzt() {
  final t = DateTime.now(), z = t.timeZoneOffset, a = z.abs();
  String n(int x) => '$x'.padLeft(2, '0');
  return '${t.toIso8601String().split('.').first}${z.isNegative ? '-' : '+'}${n(a.inHours)}:${n(a.inMinutes % 60)}';
}

/// Sucht [ziele] neben dem Programm und in allen Ordnern darueber, dann genauso ab dem Arbeitsordner.
String? _aufwaerts(List<String> ziele) {
  for (final start in [_ordnerVon(Platform.resolvedExecutable), if (Platform.script.isScheme('file')) _ordnerVon(Platform.script.toFilePath()), Directory.current.path]) {
    var o = Directory(start).absolute;
    while (true) {
      for (final z in ziele) {
        final p = pfad(o.path, z.replaceAll('/', Platform.pathSeparator));
        if (FileSystemEntity.typeSync(p) != FileSystemEntityType.notFound) return p;
      }
      if (o.parent.path == o.path) break;
      o = o.parent;
    }
  }
  return null;
}

Treiberdb? _db;
Treiberdb get treiberdb => _db ??= () {
      const n = 'treiberdatenbank.json';
      final e = Platform.environment, v = [for (final k in ['OHD_DRIVERS', 'OHD_TREIBER', 'HORNLAB_KETTE']) if ((e[k] ?? '').isNotEmpty) e[k]!];
      final p = [for (final x in v) ...[x, pfad(x, n)]].where((x) => FileSystemEntity.isFileSync(x)).firstOrNull ?? _aufwaerts([n, 'daten/$n', 'kette/$n', 'werkzeugkette/kette/$n', 'app/assets/daten/$n']);
      if (p == null) throw Fehler(meldung('Treiberdatenbank nicht gefunden. Lege {0} neben das Programm oder nenne den Ort in der Umgebungsvariable OHD_DRIVERS.', [n]));
      try {
        return Treiberdb(jsonDecode(File(p).readAsStringSync()) as Map);
      } catch (_) {
        throw Fehler(meldung('Treiberdatenbank {0} ist nicht lesbar', [p]));
      }
    }();

String get referenzOrdner =>
    Platform.environment['OHD_REFERENCE'] ?? Platform.environment['OHD_REFERENZ'] ??
    _aufwaerts(const ['test/golden/besonderes.json', 'hornlab/tests/golden/besonderes.json'])?.replaceFirst(RegExp(r'[/\\]besonderes\.json$'), '') ??
    (throw Fehler(meldung('Die Hornresp-Referenzdateien liegen nicht bei diesem Programm. Den Ordner nennt die Umgebungsvariable OHD_REFERENCE.')));
