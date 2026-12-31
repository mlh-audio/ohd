import 'package:shared_preferences/shared_preferences.dart';

const _k = 'open_horn_designer';
Future<String?> ladeZustand() async => (await SharedPreferences.getInstance()).getString(_k);
Future<void> schreibeZustand(String text) async {
  await (await SharedPreferences.getInstance()).setString(_k, text);
}
