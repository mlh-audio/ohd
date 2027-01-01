import 'dart:convert';

import 'package:horn_kern/horn_kern.dart' show Treiberauswahl;
import 'package:shared_preferences/shared_preferences.dart';

const _k = 'open_horn_designer';
Future<String?> ladeZustand() async => (await SharedPreferences.getInstance()).getString(_k);
Future<void> schreibeZustand(String text) async {
  await (await SharedPreferences.getInstance()).setString(_k, text);
}

/// Welcher Browser, weiss die App hier nicht.
String systemname() => 'Web';

const _w = 'open_horn_designer_treiberauswahl';
Future<Treiberauswahl> ladeAuswahl() async {
  final t = (await SharedPreferences.getInstance()).getString(_w);
  return t == null ? const Treiberauswahl() : Treiberauswahl.ausJson(jsonDecode(t));
}

Future<void> schreibeAuswahl(Treiberauswahl a) async {
  await (await SharedPreferences.getInstance()).setString(_w, jsonEncode(a.toJson()));
}
