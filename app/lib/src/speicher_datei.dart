import 'dart:io';

import 'package:horn_kern/befehle.dart' show aendereFavoriten, ladeFavoriten, ladeTreiberauswahl, speichereTreiberauswahl;
import 'package:horn_kern/horn_kern.dart' show Favoriten, Treiberauswahl;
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

/// Betriebssystem mit Version, fuer Rueckmeldungen.
String systemname() {
  final v = Platform.operatingSystemVersion.replaceAll('"', '').trim();
  if (Platform.isMacOS) return v.replaceFirst('Version', 'macOS');
  return Platform.isLinux ? v.split(' ').take(2).join(' ') : v;
}

/// Dieselbe Datei wie `ohd` und der MCP-Server.
Future<Treiberauswahl> ladeAuswahl() async => ladeTreiberauswahl();
Future<void> schreibeAuswahl(Treiberauswahl a) async => speichereTreiberauswahl(a);
Future<Favoriten> leseFavoriten() async => ladeFavoriten();
Future<Favoriten> schreibeFavoriten(Favoriten Function(Favoriten) tun) async => aendereFavoriten(tun).neu;
