/// Erzeugt lib/src/io/sprachtexte.dart: die Texte des Kerns aus app/assets/sprachen, damit `ohd` ohne weitere Dateien auskommt.
/// Aufruf in core: dart run werkzeug/sprachen_erzeugen.dart
library;

import 'dart:convert';
import 'dart:io';

import 'package:horn_kern/src/io/tabellentexte.dart';
import 'package:horn_kern/src/text.dart';

const ziel = 'lib/src/io/sprachtexte.dart';

/// Jeder Text, den der Kern ausgeben kann, in der Schreibweise der Sprachdateien.
Set<String> kerntexte() {
  final muster = RegExp('\\bmeldung\\(\\s*\'((?:[^\'\\\\]|\\\\.)*)\'');
  return {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
      for (final t in muster.allMatches(f.readAsStringSync())) if (!t[1]!.startsWith(r'${')) deutscheMeldung(t[1]!.replaceAllMapped(RegExp(r'\\(.)'), (x) => x[1]!)),
    for (final s in tabellentexte()) deutscheMeldung(s),
  };
}

String erzeuge() {
  String d(String s) => jsonEncode(s).replaceAll(r'$', r'\$');
  final texte = kerntexte().toList()..sort(), s = StringBuffer('/// Erzeugt von werkzeug/sprachen_erzeugen.dart aus app/assets/sprachen. Nicht von Hand aendern.\nlibrary;\n\n/// Sprache: {deutscher Text: Uebersetzung}.\nconst sprachtexte = <String, Map<String, String>>{\n');
  final dateien = Directory('../app/assets/sprachen').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()..sort((a, b) => a.path.compareTo(b.path));
  for (final f in dateien) {
    final j = jsonDecode(f.readAsStringSync()) as Map;
    s.writeln('  ${d(f.uri.pathSegments.last.replaceFirst('.json', ''))}: {');
    for (final t in texte) if (j[t] case final String u) s.writeln('    ${d(t)}: ${d(u)},');
    s.writeln('  },');
  }
  return '$s};\n';
}

void main() {
  File(ziel).writeAsStringSync(erzeuge());
  stdout.writeln('$ziel geschrieben');
}
