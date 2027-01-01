/// Was "Optimieren" und "Passende Treiber finden" gemeinsam haben: Ziele, Felder fuer die Vorgaben, Rechnen auf mehreren Kernen, Ergebnistabelle.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'diagramm.dart';
import 'modell.dart';
import 'zustand.dart';

/// Ziele der Suche: Name und Erklaerung.
const suchziele = <Suchziel, (String, String)>{
  Suchziel.laut: ('Möglichst laut', 'Der höchste Pegel, den die Box überall im Einsatzbereich schafft'),
  Suchziel.ausgewogen: ('Ausgewogen', 'Viel Pegel, tief und gleichmäßig, ohne unnötiges Volumen'),
  Suchziel.tief: ('Möglichst tief', 'Spielt so weit wie möglich unter den Einsatzbereich. Ohne geforderten Pegel gewinnen oft kleine, leise Treiber'),
  Suchziel.glatt: ('Möglichst gleichmäßig', 'Die kleinste Welligkeit im Einsatzbereich'),
  Suchziel.klein: ('Möglichst klein', 'Das kleinste Luftvolumen, das die Vorgaben noch schafft'),
};

/// Worin ein Vorschlag der beste ist.
const kurzziele = {Suchziel.laut: 'Lautester', Suchziel.ausgewogen: 'Ausgewogen', Suchziel.tief: 'Tiefster', Suchziel.glatt: 'Gleichmäßigster', Suchziel.klein: 'Kleinster'};

/// Eingabefelder der Vorgaben: Schluessel, Name, Einheit, kleinster und groesster Wert, darf leer bleiben.
typedef Vorgabefeld = ({String k, String name, String einheit, double min, double max, bool leer});
const vorgabefelder = <Vorgabefeld>[
  (k: 'f', name: 'Einsatzbereich von', einheit: 'Hz', min: 15, max: 500, leer: false),
  (k: 'b', name: 'Einsatzbereich bis', einheit: 'Hz', min: 20, max: 1000, leer: false),
  (k: 'v', name: 'Luftvolumen höchstens', einheit: 'L', min: .5, max: 5000, leer: true),
  (k: 'p', name: 'Pegel überall mindestens', einheit: 'dB', min: 50, max: 160, leer: true),
  (k: 'w', name: 'Welligkeit höchstens', einheit: 'dB', min: 1, max: 40, leer: true),
  (k: 'l', name: 'Luftgeschwindigkeit höchstens', einheit: 'm/s', min: 1, max: 100, leer: true),
  (k: 'z', name: 'Impedanz mindestens', einheit: 'Ω', min: .1, max: 100, leer: true),
];
const feldEndstufe = (k: 'u', name: 'Endstufe je Treiber höchstens', einheit: 'W', min: 1.0, max: 20000.0, leer: true);

/// Nur bei festen Massen: Was in die Box hineinpasst.
const einbaufelder = <Vorgabefeld>[
  (k: 'a', name: 'Ausschnitt höchstens', einheit: 'mm', min: 50, max: 700, leer: true),
  (k: 't', name: 'Einbautiefe höchstens', einheit: 'mm', min: 20, max: 600, leer: true),
];

/// Uebliche Vorgaben, fuer einen Entwurf aus dem, was er heute kann.
Map<String, String> uebliche(App a) {
  final d = a.leer ? null : a.entwurf, f3 = d == null ? null : a.ergebnis.z.f3;
  final von = ((f3 ?? 40) * 1.05 / 5).ceil().clamp(4, 40) * 5;
  return {'f': '$von', 'b': '${von <= 60 ? 120 : von * 2}', 'v': d == null ? '100' : fmt((a.ergebnis.z.volumen * 1.1).ceil(), 0), 'p': '', 'w': '6', 'l': '17', 'z': ''};
}

/// Liest die Felder. Zu Unlesbarem gibt es einen Satz statt der Werte.
(Map<String, double>, String?) liesVorgaben(List<Vorgabefeld> felder, String Function(String) text) {
  final werte = <String, double>{};
  for (final x in felder) {
    final t = text(x.k).trim(), w = lies(t);
    if (t.isEmpty && x.leer) continue;
    if (w == null || w < x.min || w > x.max) return (werte, tr('{0} geht von {1} bis {2}.', [tr(x.name), knapp(x.min), knapp(x.max)]));
    werte[x.k] = w;
  }
  return (werte, null);
}

Pflichtenheft heftAus(Map<String, double> w) => Pflichtenheft(von: w['f']!, bis: w['b']!, volumen: w['v'], pegel: w['p'], welligkeit: w['w'], luft: w['l'], impedanz: w['z'])..pruefe();

/// Rechnet im Hintergrund. Ein Prozessorkern bleibt frei, damit das Fenster fluessig bleibt.
Future<List<Fund?>> rechneImHintergrund(List<Suchauftrag> l) => compute(rechneAuftraege, l);
int get suchkerne => kIsWeb ? 1 : (Platform.numberOfProcessors - 1).clamp(1, 16);

/// Eine Vorgabe mit Wert als Satzteil, z. B. "Volumen bis 120 L".
String vorgabeText(Muss x, double w) => switch (x) {
      Muss.volumen => tr('Volumen bis {0} L', [knapp(w)]),
      Muss.pegel => tr('Pegel ab {0} dB', [knapp(w)]),
      Muss.von => tr('Einsatzbereich ab {0} Hz', [knapp(w)]),
      Muss.welligkeit => tr('Welligkeit bis {0} dB', [knapp(w)]),
      Muss.luft => tr('Luft bis {0} m/s', [knapp(w)]),
      Muss.impedanz => tr('Impedanz ab {0} Ω', [knapp(w)]),
    };

class Suchbalken extends StatelessWidget {
  final double anteil;
  const Suchbalken(this.anteil, {super.key});
  @override
  Widget build(BuildContext context) =>
      Semantics(label: tr('Fortschritt'), child: ClipRRect(borderRadius: rund(4), child: LinearProgressIndicator(value: anteil, minHeight: 8, color: F.blau, backgroundColor: F.tief)));
}

/// Zeile der Ergebnistabelle. Ohne [onTap] nur zum Vergleich.
typedef Ergebniszeile = ({String name, String? zusatz, String taste, Leistung l, VoidCallback? onTap});

/// Was die Entwuerfe im Einsatzbereich koennen. Gelb steht, was eine Vorgabe aus [heft] verfehlt.
class Ergebnistabelle extends StatelessWidget {
  final String kopf;
  final List<Ergebniszeile> zeilen;
  final int wahl;
  final Pflichtenheft heft;
  const Ergebnistabelle(this.kopf, this.zeilen, this.wahl, this.heft, {super.key});

  @override
  Widget build(BuildContext context) {
    final eng = schmal(context), stil = schrift(eng ? 13 : 14), klein = schrift(12.5, F.t2, mittel, 1.2);
    Widget reihe(List<Widget> z) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(children: [for (final (i, w) in z.indexed) Expanded(flex: i == 0 ? 36 : 13, child: Align(alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight, child: w))]),
        );
    return Container(
      decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.linie), borderRadius: rund(6)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 40, child: reihe([for (final (i, x) in [kopf, tr('Pegel'), tr('Spielt ab'), tr('Welligkeit'), tr('Volumen')].indexed) Text(x, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: klein)])),
        for (final (i, x) in zeilen.indexed)
          Taste(
            name: x.taste,
            gewaehlt: x.onTap == null ? null : i == wahl,
            radius: 0,
            onTap: x.onTap,
            bau: (_, ueber) => Container(
              height: 38,
              decoration: BoxDecoration(color: i == wahl ? F.ton : ueber ? F.feld : null, border: Border(top: const BorderSide(color: F.zart), left: BorderSide(color: i == wahl ? F.blau : Colors.transparent, width: 3))),
              child: reihe([
                Text.rich(TextSpan(text: x.name, children: [if (x.zusatz != null) TextSpan(text: '  ${x.zusatz}', style: schrift(12.5, F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: stil.copyWith(fontWeight: fett)),
                for (final (y, k) in [('${fmt(x.l.pegel, 1)} dB', Muss.pegel), ('${fmt(x.l.von, 0)} Hz', Muss.von), ('${fmt(x.l.welligkeit, 1)} dB', Muss.welligkeit), ('${fmt(x.l.volumen, x.l.volumen < 20 ? 1 : 0)} L', Muss.volumen)])
                  Text(y, maxLines: 1, style: x.l.daneben(heft, k) > .05 ? stil.copyWith(color: F.gelb) : stil),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Pegel oder Maximalpegel zweier Entwuerfe uebereinander, der alte grau.
class Kurvenvergleich extends StatelessWidget {
  final Json? alt;
  final Json neu;
  final bool laut;
  final double hoehe;
  const Kurvenvergleich(this.alt, this.neu, {super.key, required this.laut, this.hoehe = 190});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context), k = laut ? 'max' : 'spl', r = bereiche[1];
    return Container(
      height: hoehe,
      decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
      child: Kurvenbild([if (alt != null) Linie(a.rechner.linien(alt!, r, k).first.$2, const Color(0xFF949499), breite: 1.6), Linie(a.rechner.linien(neu, r, k).first.$2, F.blau)], k, r, still: true),
    );
  }
}

/// Was den Pegel an der schwaechsten Stelle begrenzt, als Satz.
String bremsText(Leistung l) => switch (l.bremse) {
      0 => tr('Am schwächsten ist die Box bei {0} Hz. Dort begrenzt der Hub des Treibers.', [fmt(l.pegelF, 0)]),
      1 => tr('Am schwächsten ist die Box bei {0} Hz. Dort begrenzt die Wärme in der Schwingspule.', [fmt(l.pegelF, 0)]),
      _ => tr('Am schwächsten ist die Box bei {0} Hz. Dort begrenzt die Endstufe.', [fmt(l.pegelF, 0)]),
    };
