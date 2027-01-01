// Prueft jeden Eintrag der Treiberdatenbank, damit Ergaenzungen (docs/de/treiber.md) sofort auffallen, wenn etwas nicht passt.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:horn_kern/horn_kern.dart' show Datenblatt;

const texte = {'Hersteller', 'Modell', 'Bereich', 'Unterart', 'Quelle', 'Herkunft der Maße', 'Lochbild (mm)', 'Schrauben'};
const zahlen = {
  'Größe (Zoll)', 'Nennimpedanz (Ohm)', 'Empfindlichkeit (dB)', 'AES-Leistung (W)', 'Program-Leistung (W)', 'Frequenz von (Hz)', 'Frequenz bis (Hz)', 'Re (Ohm)', 'Le (mH)', 'Bl (Tm)', //
  'Sd (cm²)', 'Mms (g)', 'Mmd (g)', 'Cms (mm/N)', 'Cms gerechnet (mm/N)', 'Rms (kg/s)', 'Rms gerechnet (kg/s)', 'fs (Hz)', 'Qts', 'Qes', 'Qms', 'Vas (Liter)', 'Xmax (mm)', 'Xmax zum Vergleichen (mm)',
  'Schwingspule (mm)', 'Außenmaß (mm)', 'Lochkreis (mm)', 'Ausschnitt (mm)', 'Gesamttiefe (mm)', 'Flanschdicke (mm)', 'Eigenvolumen (Liter)', 'Gewicht (kg)',
  'Breite (mm)', 'Höhe (mm)', 'Löcher', 'Lochgröße (mm)', 'Langloch (mm)', 'Senkung (mm)', 'Ausschnitt hinten (mm)', 'Korbdurchmesser (mm)', 'Einbautiefe (mm)', 'Magnetdurchmesser (mm)', 'Magnethöhe (mm)',
};

void main() {
  test('Treiberdatenbank: Pflichtangaben, bekannte Spalten, nichts doppelt', () {
    final db = jsonDecode(File('assets/daten/treiberdatenbank.json').readAsStringSync())['daten'] as Map, gesehen = <String>{};
    expect(db.keys, everyElement(isIn(['Konus', 'Koax'])));
    for (final e in db.values.expand((l) => l as List)) {
      final t = e as Map, wer = '${t['Hersteller']} ${t['Modell']}, ${t['Nennimpedanz (Ohm)']} Ohm';
      for (final k in ['Hersteller', 'Modell', 'Quelle']) expect('${t[k] ?? ''}'.trim(), isNotEmpty, reason: '$wer: $k fehlt');
      expect(Datenblatt('', t.cast()).bereiche.join(', '), allOf(isNotEmpty, t['Bereich']), reason: '$wer: Bereich fehlt oder ist falsch geschrieben');
      expect(t['Größe (Zoll)'], isA<num>(), reason: wer);
      for (final MapEntry(key: k, value: v) in t.entries) {
        expect(texte.contains(k) || zahlen.contains(k), isTrue, reason: '$wer: Spalte "$k" gibt es nicht');
        if (zahlen.contains(k)) expect(v, isA<num>(), reason: '$wer: $k muss eine Zahl sein');
        if (texte.contains(k)) expect('$v'.length, lessThan(120), reason: '$wer: $k ist zu lang, Katalogtexte gehoeren nicht hierher');
      }
      double? m(String k) => (t['$k (mm)'] as num?)?.toDouble();
      void kleiner(String a, String b, [double luft = 0]) {
        if (m(a) != null && m(b) != null) expect(m(a), lessThanOrEqualTo(m(b)! + luft), reason: '$wer: $a passt nicht zu $b');
      }

      kleiner('Einbautiefe', 'Gesamttiefe', .5);
      kleiner('Ausschnitt', 'Außenmaß');
      kleiner('Korbdurchmesser', 'Außenmaß');
      kleiner('Lochgröße', 'Langloch');
      kleiner('Lochgröße', 'Senkung');
      expect(gesehen.add(wer), isTrue, reason: '$wer steht doppelt in der Datenbank');
    }
  });
}
