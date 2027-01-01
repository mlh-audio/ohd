/// Dialog "Treiber vergleichen": mehrere Treiber nacheinander im offenen Entwurf gerechnet, alle Masse bleiben.
library;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'diagramm.dart';
import 'modell.dart';
import 'zustand.dart';

const hoechstensVergleich = App.hoechstensVergleich;

/// Farben der Treiber im Vergleich. Blau bleibt der Entwurf, Gelb der festgehaltene.
final vergleichsfarben = kurvenFarben.sublist(2);

/// Ein Treiber im Vergleich: sein Name, seine Farbe und der Entwurf mit ihm, null wenn er sich so nicht rechnen laesst.
typedef Vergleichsprobe = ({TreiberEintrag t, Color farbe, Json? d});
List<Vergleichsprobe> vergleichsproben(App a) => a.leer ? const [] : [for (final (i, t) in a.vergleichstreiber.indexed) (t: t, farbe: vergleichsfarben[i], d: a.probeMit(t))];

String treiberzeile(TreiberEintrag t) => '${t.name}, ${t.eigen ? tr('eigener') : t.hersteller}, ${knapp(t.zoll)}″';

void zeigeTreibervergleich(BuildContext c) => zeigeDialog(c, const TreibervergleichDialog());

/// Favoriten, die noch nicht im Vergleich sind, darunter der Weg zur ganzen Liste.
List<Widget> vergleichsmenue(App a, VoidCallback zu, VoidCallback zurListe) {
  final dabei = {for (final t in a.vergleichstreiber) t.id}, l = [for (final t in a.favoritenliste) if (!dabei.contains(t.id)) t], voll = dabei.length >= hoechstensVergleich;
  Widget punkt(String text, VoidCallback? tun, {String? symbol, Color? farbe}) => Menuepunkt(text, symbol: symbol, voll: farbe, onTap: tun == null ? null : () {
        zu();
        tun();
      });
  return [
    Menuetext(voll ? tr('Höchstens {0} Treiber auf einmal', [hoechstensVergleich]) : tr('Ein Treiber zum Vergleich, im selben Gehäuse. Der Entwurf bleibt, wie er ist.')),
    for (final t in l) punkt(treiberzeile(t), voll ? null : () => a.zumVergleich([t]), symbol: 'stern', farbe: F.gelb),
    if (l.length > 1 && dabei.length + l.length <= hoechstensVergleich) punkt(tr('Alle {0} dazunehmen', [l.length]), () => a.zumVergleich(l), symbol: 'plus'),
    if (l.isNotEmpty) const Divider(height: 9, color: F.linie),
    punkt(tr('Aus allen Treibern wählen'), zurListe, symbol: 'drv'),
  ];
}

/// Die Treiber im Vergleich unter dem Treiber des Entwurfs, mit den Farben aus dem Diagramm.
class Vergleichsliste extends StatelessWidget {
  final App a;
  const Vergleichsliste(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final l = vergleichsproben(a);
    if (l.isEmpty) return const SizedBox();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(height: 1, color: F.zart, margin: const EdgeInsets.only(bottom: 8)),
      Text(tr('Zum Vergleich im selben Gehäuse'), style: schrift(12.5, F.t2)),
      for (final x in l)
        Row(children: [
          Container(width: 16, height: 4, decoration: BoxDecoration(color: x.farbe, borderRadius: rund(2))),
          const SizedBox(width: 9),
          Expanded(child: Text.rich(TextSpan(text: x.t.name, children: [TextSpan(text: '  ${x.d == null ? tr('nicht rechenbar') : x.t.eigen ? tr('eigener') : x.t.hersteller}', style: schrift(12.5, x.d == null ? F.gelb : F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(14, F.t1, mittel))),
          Wegnehmen(a, x.t),
        ]),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 6, children: [
        Knopf(tr('Zahlen vergleichen'), symbol: 'cmp', klein: true, onTap: () => zeigeTreibervergleich(context)),
        Knopf(tr('Vergleich beenden'), klein: true, onTap: () => a.stelle(() => a.treibervergleich = [])),
      ]),
      const SizedBox(height: 12),
    ]);
  }
}

class Wegnehmen extends StatelessWidget {
  final App a;
  final TreiberEintrag t;
  const Wegnehmen(this.a, this.t, {super.key});
  @override
  Widget build(BuildContext context) => Taste(
        name: tr('{0} aus dem Vergleich nehmen', [t.name]),
        tipp: tr('Aus dem Vergleich nehmen'),
        onTap: () => a.ausVergleich(t),
        bau: (_, ueber) => Padding(padding: const EdgeInsets.all(7), child: Zeichen('x', groesse: 14, farbe: ueber ? F.t1 : F.t2)),
      );
}

class TreibervergleichDialog extends StatelessWidget {
  const TreibervergleichDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), d = a.entwurf, v = a.treiberansicht, r = bereiche[1], eng = schmal(context), l = vergleichsproben(a);
    final zeilen = <({TreiberEintrag? t, String name, String zusatz, Color farbe, Json? d})>[
      (t: null, name: '${d['drv']['label']}', zusatz: tr('jetzt'), farbe: F.blau, d: d),
      for (final x in l) (t: x.t, name: x.t.name, zusatz: x.t.eigen ? tr('eigener') : x.t.hersteller, farbe: x.farbe, d: x.d),
    ];
    final e = [for (final z in zeilen) z.d == null ? null : a.rechner.kennzahlen(z.d!)];
    // Spalten: Name, Wert, kleiner ist besser (null = nicht gewertet)
    final spalten = <(String, String Function(Ergebnis), double? Function(Ergebnis), bool?)>[
      (tr('Unten bis'), (x) => x.z.f3 == null ? '–' : '${fmt(x.z.f3, 0)} Hz', (x) => x.z.f3, true),
      (tr('Pegel'), (x) => '${fmt(x.z.bezug, 1)} dB', (x) => x.z.bezug, false),
      (tr('Welligkeit'), (x) => '${fmt(x.z.welligkeit, 1)} dB', (x) => x.z.welligkeit, true),
      (tr('Max. 50 Hz'), (x) => '${fmt(x.max50, 0)} dB', (x) => x.max50, false),
      (tr('Z min.'), (x) => '${fmt(x.z.zMin, 1)} Ω', (x) => x.z.zMin, null),
    ];
    // Verglichen wird, was dasteht: Gleiche gerundete Werte sind gleich gut
    String? bester(int s) {
      final (_, text, wert, klein) = spalten[s];
      final da = [for (final x in e) if (x != null && wert(x) != null && wert(x)!.isFinite) x];
      if (klein == null || da.length < 2) return null;
      da.sort((x, y) => wert(x)!.compareTo(wert(y)!) * (klein ? 1 : -1));
      return da.every((x) => text(x) == text(da.first)) ? null : text(da.first);
    }

    final beste = [for (var i = 0; i < spalten.length; i++) bester(i)];
    Widget reihe(List<Widget> z, Widget rechts) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(children: [for (final (i, w) in z.indexed) Expanded(flex: i == 0 ? 36 : 12, child: Align(alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight, child: w)), SizedBox(width: 132, child: rechts)]),
        );
    final klein = schrift(12.5, F.t2, mittel, 1.2), stil = schrift(eng ? 13 : 14);
    return Dialograhmen(
      tr('Treiber vergleichen'),
      breit: true,
      text: tr('Jeder Treiber sitzt in „{0}“, alle Maße bleiben gleich. Am Entwurf ändert sich erst etwas, wenn du „Verwenden“ drückst.', [d['name']]),
      kinder: [
        const SizedBox(height: 12),
        if (l.isEmpty)
          Hinweis(tr('Noch kein Treiber im Vergleich. „Treiber dazunehmen“ zeigt deine Favoriten und den Weg zur ganzen Liste.'))
        else ...[
          Segment([for (final k in hauptansichten) (k, ansichten[k]!.name)], v, (k) => a.stelle(() => a.treiberansicht = k), gleichBreit: true),
          const SizedBox(height: 8),
          Container(
            height: 250,
            decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
            child: Kurvenbild([
              for (final z in zeilen) if (z.t != null && z.d != null) Linie(a.rechner.linien(z.d!, r, v).first.$2, z.farbe),
              Linie(a.rechner.linien(d, r, v).first.$2, F.blau, breite: 2.4),
            ], v, r, vergleich: true),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.linie), borderRadius: rund(6)),
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(height: 38, child: reihe([Text(tr('Treiber'), style: klein), for (final s in spalten) Text(s.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: klein)], const SizedBox())),
              for (final (i, z) in zeilen.indexed)
                Container(
                  height: 42,
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: F.zart))),
                  child: reihe([
                    Row(children: [
                      Container(width: 16, height: 4, decoration: BoxDecoration(color: z.farbe, borderRadius: rund(2))),
                      const SizedBox(width: 8),
                      Expanded(child: Text.rich(TextSpan(text: z.name, children: [TextSpan(text: '  ${z.zusatz}', style: schrift(12.5, F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: stil.copyWith(fontWeight: fett))),
                    ]),
                    for (final (k, s) in spalten.indexed)
                      () {
                        final x = e[i] == null ? '–' : s.$2(e[i]!), gut = x == beste[k];
                        return Text(x, maxLines: 1, style: gut ? stil.copyWith(color: F.gruen, fontWeight: fett) : stil);
                      }(),
                  ], z.t == null
                      ? const SizedBox()
                      : Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          Flexible(
                            child: Knopf(tr('Verwenden'), klein: true, name: tr('{0} verwenden', [z.name]), onTap: z.d == null ? null : () {
                              Navigator.of(context).pop();
                              a.setzeTreiber(z.t!);
                            }),
                          ),
                          const SizedBox(width: 4),
                          Wegnehmen(a, z.t!),
                        ])),
                ),
            ]),
          ),
          if (e.contains(null)) Hinweis(tr('Mit einem dieser Treiber lässt sich der Entwurf nicht rechnen.'), rand: const EdgeInsets.only(top: 8)),
          Hinweis(tr('Grün ist der beste Wert je Spalte. Für den Maximalpegel gilt Xmax aus dem Datenblatt, und das messen die Hersteller verschieden. Ob ein Treiber in den Ausschnitt passt, prüft die App hier nicht.'), rand: const EdgeInsets.only(top: 8)),
        ],
      ],
      knoepfe: [
        if (l.isNotEmpty) Knopf(tr('Vergleich beenden'), onTap: () => a.stelle(() => a.treibervergleich = [])),
        Builder(
          builder: (c) => Knopf(tr('Treiber dazunehmen'), symbol: 'plus', pfeil: true, onTap: () => zeigeMenue(c, (zu) => vergleichsmenue(a, zu, () {
                Navigator.of(context).pop();
                a.stelle(() => a.seite = 'drv');
              }), mindestens: 260)),
        ),
      ],
    );
  }
}
