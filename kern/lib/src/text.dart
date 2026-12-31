/// Zahlen und Werte als Text, gleich geschrieben wie in hornlab (Python).
library;

/// Wie "%g": 6 gueltige Stellen, ohne ueberfluessige Nullen.
String g6(num x, [int stellen = 6]) {
  if (!x.isFinite) return '$x';
  if (x == 0) return '0';
  final e = x.toDouble().toStringAsExponential(stellen - 1), i = e.indexOf('e'), h = int.parse(e.substring(i + 1));
  String ohne(String s) => s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  if (h < -4 || h >= stellen) return '${ohne(e.substring(0, i))}e${h < 0 ? '-' : '+'}${h.abs().toString().padLeft(2, '0')}';
  return ohne(x.toDouble().toStringAsFixed(stellen - 1 - h));
}

String pyStr(Object? x) => switch (x) { null => 'None', true => 'True', false => 'False', _ => '$x' };
String pyRepr(Object? x) => x is String ? "'${x.replaceAll('\n', r'\n')}'" : pyStr(x);

/// Hoechstens [n] Zeichen, ohne Zeichen in der Mitte zu zerschneiden.
String kuerze(String s, int n) => s.runes.length <= n ? s : String.fromCharCodes(s.runes.take(n));

/// Auf [n] Nachkommastellen gerundete Zahl, null wenn nicht endlich.
double? rund(double? x, [int n = 3]) => x == null || !x.isFinite ? null : double.parse(x.toStringAsFixed(n));
