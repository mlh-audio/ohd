import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _datei() async => File('${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}zustand.json');

Future<String?> ladeZustand() async {
  final f = await _datei();
  return f.existsSync() ? f.readAsString() : null;
}

/// Erst daneben schreiben, dann umbenennen: Ein Absturz mitten im Schreiben zerstoert nichts.
Future<void> schreibeZustand(String text) async {
  final f = await _datei(), neu = File('${f.path}.neu');
  await f.parent.create(recursive: true);
  await neu.writeAsString(text, flush: true);
  await neu.rename(f.path);
}
