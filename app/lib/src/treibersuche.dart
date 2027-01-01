/// Dialog "Passende Treiber finden": Bauform und Ziel vorgeben, die App rechnet die eingeschalteten Treiber durch.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'diagramm.dart';
import 'modell.dart';
import 'zustand.dart';

/// Ziele der Suche: Name und Erklaerung.
const suchziele = <Suchziel, (String, String)>{
  Suchziel.tief: ('Möglichst tief', 'Die tiefste untere Grenze. Ohne Maximalpegel gewinnen oft kleine, leise Treiber'),
  Suchziel.laut: ('Möglichst laut', 'Der höchste Maximalpegel von 45 bis 120 Hz'),
  Suchziel.glatt: ('Möglichst gleichmäßig', 'Die kleinste Welligkeit von 60 bis 150 Hz'),
};

/// Eingaben und Ergebnis der letzten Suche. Bleibt bis zum Beenden der App, damit ein geschlossener Dialog nichts kostet.
final class Suchstand {
  String typ;
  Suchziel ziel = Suchziel.tief;
  double zoll = 0;
  (int, String) anzahl;
  bool eigene = true;
  final Map<String, String> felder;

  Json? basis;
  List<TreiberEintrag> treiber = const [];
  List<Treffer>? treffer;
  int wahl = 0;
  Suchstand(this.typ, this.anzahl, this.felder);

  factory Suchstand.neu(App a) {
    final d = a.leer ? null : a.entwurf;
    return Suchstand(d?['type'] ?? 'br', d == null ? (1, 'parallel') : ((d['drv']['n'] as num).toInt(), d['drv']['n'] == 1 ? 'parallel' : d['drv']['wiring']), {
      'v': d == null ? '100' : fmt(a.ergebnis.z.volumen.ceil(), 0), 'f': '', 'p': '', 'z': '3', 'u': d == null ? '60' : knapp(hole(d, 'env.umax')), //
    });
  }

  /// Treiber, die mitrechnen: eingeschaltete aus der Datenbank und eigene.
  List<TreiberEintrag> auswahl(App a) => [for (final t in a.treiber) if ((t.eigen ? eigene : a.inSuche(t)) && passtZoll(t.zoll, zoll)) t];

  Json entwurf(int i) => trefferEntwurf(basis!, treiber[treffer![i].treiber].suchwerte, treffer![i].block);
}

class TreibersucheDialog extends StatefulWidget {
  const TreibersucheDialog({super.key});
  @override
  State<TreibersucheDialog> createState() => _TreibersucheDialogState();
}

class _TreibersucheDialogState extends State<TreibersucheDialog> {
  late final Suchstand s = App.lese(context).suchstand ??= Suchstand.neu(App.lese(context));
  late final _f = {for (final e in s.felder.entries) e.key: TextEditingController(text: e.value)};
  String? _fehler;

  /// Anteil der laufenden Suche, null = keine.
  double? _anteil;
  int _lauf = 0;
  final _unten = GlobalKey();

  /// Fortschritt und Ergebnis stehen unter den Eingaben, in kleinen Fenstern sonst ausserhalb des Bildes.
  void _rolle() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_unten.currentContext case final c?) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 200));
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f; // jetzt anlegen, beim Abbau gibt es die App nicht mehr
  }

  @override
  void dispose() {
    _lauf++;
    for (final x in _f.values) x.dispose();
    super.dispose();
  }

  /// Eingabe aendern: Das alte Ergebnis passt dann nicht mehr.
  void _aendere(void Function() tun) => setState(() {
        tun();
        _lauf++;
        _anteil = null;
        _fehler = null;
        s.treffer = null;
      });

  Future<void> _los() async {
    final a = App.lese(context), werte = <String, double?>{};
    for (final (k, lo, hi, leer) in const [('v', .5, 5000.0, true), ('f', 10.0, 200.0, true), ('p', 50.0, 160.0, true), ('z', .1, 100.0, true), ('u', 1.0, 400.0, false)]) {
      final t = _f[k]!.text.trim(), w = lies(t);
      if (t.isEmpty && leer) continue;
      if (w == null || w < lo || w > hi) return setState(() => _fehler = tr('{0} geht von {1} bis {2}.', [_namen[k], knapp(lo), knapp(hi)]));
      werte[k] = w;
    }
    final ts = s.auswahl(a);
    if (ts.isEmpty) return setState(() => _fehler = tr('Kein Treiber ist dafür eingeschaltet. Auf der Seite „Treiber“ stellst du ein, welche mitrechnen.'));
    final Json basis;
    try {
      final d = a.leer ? neuerEntwurf(formName(s.typ), s.typ, ts.first.drv, luft: a.luft) : kopie(a.entwurf) as Json;
      d['type'] = s.typ;
      (d['drv'] as Json).addAll({'n': s.anzahl.$1, 'wiring': s.anzahl.$2});
      d['env']['umax'] = werte['u'];
      basis = suchbasis(d);
    } catch (e) {
      return setState(() => _fehler = fehlertext(e));
    }
    final lauf = ++_lauf;
    setState(() {
      _fehler = null;
      _anteil = 0;
      s.treffer = null;
    });
    _rolle();
    try {
      // Ein Prozessorkern bleibt frei, damit das Fenster fluessig bleibt
      final kerne = kIsWeb ? 1 : (Platform.numberOfProcessors - 1).clamp(1, 16);
      final l = await sucheTreiber(basis, [for (final t in ts) t.suchwerte], s.ziel, Vorgaben(volumen: werte['v'], f3: werte['f'], pegel: werte['p'], impedanz: werte['z']),
          rechne: (t) => compute(rechneSuchteil, t), kerne: kerne, abbruch: () => _lauf != lauf, fortschritt: (x) {
        // Nur sichtbare Schritte neu zeichnen, sonst kostet das Bild mehr Rechenzeit als noetig
        if (x - _anteil! >= .01) setState(() => _anteil = x);
      });
      if (l == null || _lauf != lauf) return;
      setState(() {
        // Erfuellt keiner alle Vorgaben, bleiben die naechsten stehen
        s.treffer = l.any((t) => t.passt) ? [for (final t in l) if (t.passt) t] : l;
        s.treiber = ts;
        s.basis = basis;
        s.wahl = 0;
        _anteil = null;
        if (l.isEmpty) _fehler = tr('Mit diesen Werten kommt keine Kurve heraus.');
      });
      _rolle();
    } catch (e) {
      if (_lauf == lauf) {
        setState(() {
          _anteil = null;
          _fehler = fehlertext(e);
        });
      }
    }
  }

  Map<String, String> get _namen => {'v': tr('Luftvolumen höchstens'), 'f': tr('Unten bis mindestens'), 'p': tr('Maximalpegel mindestens'), 'z': tr('Impedanz mindestens'), 'u': tr('Endstufe höchstens')};

  static String _anzahlText((int, String) x) => x.$1 == 1 ? tr('1 Treiber') : x.$2 == 'seriell' ? tr('{0} Treiber in Reihe', [x.$1]) : tr('{0} Treiber parallel', [x.$1]);

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), n = s.auswahl(a).length, laeuft = _anteil != null, l = s.treffer ?? const <Treffer>[];
    Widget zahl(String k, String einheit) => Beschriftet(
        _namen[k]!,
        Zahlkasten(_f[k]!, einheit, name: _namen[k]!, onChanged: (t) => _aendere(() => s.felder[k] = t), onFertig: laeuft ? null : _los));
    const mehrere = [(1, 'parallel'), (2, 'parallel'), (2, 'seriell'), (4, 'parallel'), (4, 'seriell')];
    return Dialograhmen(tr('Passende Treiber finden'),
        breit: true,
        text: tr('Die App passt die Maße an jeden Treiber einzeln an, rechnet hunderte Varianten je Treiber und zeigt die besten. Ein leeres Feld heißt egal.'),
        fehler: _fehler,
        kinder: [
          const SizedBox(height: 12),
          Raster([
            Beschriftet(tr('Bauform'), Auswahl<String>(s.typ, [for (final k in bauformen.keys) (k, formName(k))], (k, _) => _aendere(() => s.typ = k), name: tr('Bauform'))),
            Beschriftet(tr('Treibergröße'), Auswahl<double>(s.zoll, [for (final z in zollgroessen) (z, z == 0 ? tr('Alle Größen') : zollText(z))], (z, _) => _aendere(() => s.zoll = z), name: tr('Treibergröße'))),
            Beschriftet(tr('Treiber je Box'), Auswahl<(int, String)>(s.anzahl, [for (final x in {...mehrere, s.anzahl}) (x, _anzahlText(x))], (x, _) => _aendere(() => s.anzahl = x), name: tr('Treiber je Box'))),
          ], mindestens: 200),
          const SizedBox(height: 6),
          for (final MapEntry(key: z, value: (name, text)) in suchziele.entries)
            Padding(padding: const EdgeInsets.only(top: 6), child: Wahlfeld(tr(name), tr(text), gewaehlt: z == s.ziel, onTap: () => _aendere(() => s.ziel = z))),
          const SizedBox(height: 12),
          Raster([zahl('v', 'L'), zahl('f', 'Hz'), zahl('p', 'dB'), zahl('z', 'Ω'), zahl('u', 'V')], mindestens: 200),
          if (a.eigeneTreiber.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Hakenfeld(tr('Eigene Treiber mitsuchen'), s.eigene, () => _aendere(() => s.eigene = !s.eigene))),
          ],
          Hinweis(tr('{0} Treiber rechnen mit. Welche das sind, stellst du auf der Seite „Treiber“ ein.', [n]), rand: const EdgeInsets.only(top: 10)),
          if (laeuft) ...[
            SizedBox(key: _unten, height: 14),
            Semantics(label: tr('Fortschritt'), child: ClipRRect(borderRadius: rund(4), child: LinearProgressIndicator(value: _anteil, minHeight: 8, color: F.blau, backgroundColor: F.tief))),
          ],
          if (l.isNotEmpty) ..._ergebnis(a, l),
        ],
        knoepfe: [
          abbrechen(context, l.isEmpty ? null : tr('Schließen')),
          if (laeuft) Knopf(tr('Suche anhalten'), onTap: () => _aendere(() {})) else Knopf(l.isEmpty ? tr('Suchen') : tr('Nochmal suchen'), art: l.isEmpty ? Art.haupt : Art.normal, onTap: _los),
          if (l.isNotEmpty)
            Knopf(tr('Als neuen Entwurf anlegen'), symbol: 'plus', art: Art.haupt, onTap: () {
              final t = s.treiber[l[s.wahl].treiber], d = s.entwurf(s.wahl);
              Navigator.of(context).pop();
              a.nimmTreffer(t, d);
            }),
        ]);
  }

  List<Widget> _ergebnis(App a, List<Treffer> l) {
    final schmaler = schmal(context), stil = schrift(schmaler ? 13 : 14), klein = schrift(12.5, F.t2, mittel, 1.2), mitPort = const {'br', 'bp'}.contains(s.typ) || familie.containsKey(s.typ);
    Widget reihe(List<Widget> z) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(children: [for (final (i, w) in z.indexed) Expanded(flex: i == 0 ? 36 : 13, child: Align(alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight, child: w))]),
        );
    final t = l[s.wahl], d = s.entwurf(s.wahl), vorher = a.leer ? null : a.entwurf, k = s.ziel == Suchziel.laut ? 'max' : 'spl', r = bereiche[1];
    Widget wert(String n, String v, String e) => Wertfeld(n, v, e);
    return [
      SizedBox(key: _unten, height: 16),
      if (!t.passt) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('Kein Treiber schafft alle Vorgaben. Am nächsten dran sind diese:'), style: schrift(14, F.gelb))),
      Container(
        decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.linie), borderRadius: rund(6)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 40, child: reihe([for (final (i, x) in [tr('Treiber'), tr('Unten bis'), tr('Maximal'), tr('Welligkeit'), tr('Volumen')].indexed) Text(x, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: klein)])),
          for (final (i, x) in l.indexed)
            Taste(
              name: tr('Platz {0}: {1}', [i + 1, s.treiber[x.treiber].name]),
              gewaehlt: i == s.wahl,
              radius: 0,
              onTap: () => setState(() => s.wahl = i),
              bau: (_, ueber) => Container(
                height: 38,
                decoration: BoxDecoration(color: i == s.wahl ? F.ton : ueber ? F.feld : null, border: Border(top: const BorderSide(color: F.zart), left: BorderSide(color: i == s.wahl ? F.blau : Colors.transparent, width: 3))),
                child: reihe([
                  Text.rich(TextSpan(text: s.treiber[x.treiber].name, children: [TextSpan(text: '  ${s.treiber[x.treiber].eigen ? tr('eigener') : s.treiber[x.treiber].hersteller}', style: schrift(12.5, F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: stil.copyWith(fontWeight: fett)),
                  for (final y in ['${fmt(x.z.f3, 0)} Hz', '${fmt(x.z.maxSpl, 0)} dB', '${fmt(x.z.welligkeit, 1)} dB', '${fmt(x.z.volumen, x.z.volumen < 20 ? 1 : 0)} L']) Text(y, maxLines: 1, style: stil),
                ]),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Text(vorher == null ? s.treiber[t.treiber].name : tr('{0} (blau) und „{1}“ (grau)', [s.treiber[t.treiber].name, vorher['name']]), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(13, F.t2)),
      const SizedBox(height: 6),
      Container(
        height: 190,
        decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
        child: Kurvenbild([if (vorher != null) Linie(a.rechner.linien(vorher, r, k).first.$2, const Color(0xFF949499), breite: 1.6), Linie(a.rechner.linien(d, r, k).first.$2, F.blau)], k, r, still: true),
      ),
      const SizedBox(height: 10),
      Raster([
        for (final q in regler[s.typ]!) wert(q.name, knapp(q.wert(d)), q.einheit),
        if (t.block['np'] case final num np) wert(tr('Anzahl Ports'), knapp(np), ''),
        if (mitPort) wert(tr('Luft im Port'), fmt(t.z.vMax, 0), 'm/s'),
        wert(tr('Kleinste Impedanz'), fmt(t.z.zMin), 'Ω'),
        wert(tr('Pegel im Mittel'), fmt(t.z.bezug, 0), 'dB'),
      ], mindestens: 130, abstand: 8, zeilen: 8),
      Hinweis(tr('Die Reihenfolge richtet sich nach dem Ziel, dazu kosten Buckel im Pegel, starke Welligkeit und mehr als 20 m/s im Port Plätze. Der Maximalpegel gilt von 45 bis 120 Hz. Damit Hersteller vergleichbar sind, zählt Xmax hier nach einer gemeinsamen Regel, sofern bekannt. Im Entwurf steht wieder der Wert aus dem Datenblatt, der Maximalpegel kann dort abweichen. Filter und Weiche rechnen nicht mit.'), rand: const EdgeInsets.only(top: 10)),
    ];
  }
}
