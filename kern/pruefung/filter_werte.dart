import 'dart:convert';

import 'package:horn_kern/src/entwurf.dart';
import 'package:horn_kern/src/filter.dart';
import 'package:horn_kern/src/tabellen.dart';

void main() {
  const f = [5.0, 20.0, 35.0, 50.0, 70.0, 120.0, 300.0, 900.0];
  final faelle = [];
  for (final MapEntry(key: a, value: (_, ordnungen)) in filterArten.entries) {
    for (final n in ordnungen) {
      for (final k in ['hp', 'lp']) {
        final x = neuerFilter()..[k] = {'f': 70, 'art': a, 'n': n, 'q': 1.3}, h = filterAus(x)!;
        faelle.add([a, n, k, [for (final q in f) [h(q).re, h(q).im]]]);
      }
    }
  }
  print(jsonEncode({'f': f, 'faelle': faelle}));
}
