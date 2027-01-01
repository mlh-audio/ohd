/// Dialog "Passende Treiber finden": Bauform und Ziel vorgeben, die App rechnet die eingeschalteten Treiber durch.
library;

import 'dart:async';

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'modell.dart';
import 'vorgaben.dart';
import 'zustand.dart';

/// Eingaben und Ergebnis der letzten Suche. Bleibt bis zum Beenden der App, damit ein geschlossener Dialog nichts kostet.
final class Suchstand {
  String typ;
  Suchziel ziel = Suchziel.laut;
  double zoll = 0;
  (int, String) anzahl;
  bool eigene = true;
  final Map<String, String> felder;

  Json? basis;
  Pflichtenheft? heft;
  List<TreiberEintrag> treiber = const [];
  List<Treffer>? treffer;
  int wahl = 0;
  Suchstand(this.typ, this.anzahl, this.felder);

  factory Suchstand.neu(App a) {
    final d = a.leer ? null : a.entwurf;
    return Suchstand(d?['type'] ?? 'br', d == null ? (1, 'parallel') : ((d['drv']['n'] as num).toInt(), d['drv']['n'] == 1 ? 'parallel' : d['drv']['wiring']), {
      ...uebliche(a), 'z': '3', 'u': d == null ? '60' : knapp(hole(d, 'env.umax')), //
    });
  }

  /// Treiber, die mitrechnen: eingeschaltete aus der Datenbank und eigene.
  List<TreiberEintrag> auswahl(App a) => [for (final t in a.treiber) if ((t.eigen ? eigene : a.inSuche(t)) && passtZoll(t.zoll, zoll)) t];

  Json entwurf(int i) => treffer![i].fund.entwurf;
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
    final a = App.lese(context);
    final (werte, falsch) = liesVorgaben(_alle, (k) => _f[k]!.text);
    if (falsch != null) return setState(() => _fehler = falsch);
    final ts = s.auswahl(a);
    if (ts.isEmpty) return setState(() => _fehler = tr('Kein Treiber ist dafür eingeschaltet. Auf der Seite „Treiber“ stellst du ein, welche mitrechnen.'));
    final Json basis;
    final Pflichtenheft heft;
    try {
      heft = heftAus(werte);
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
      final l = await sucheTreiber(basis, [for (final t in ts) t.suchwerte], s.ziel, heft, rechne: rechneImHintergrund, kerne: suchkerne, abbruch: () => _lauf != lauf, fortschritt: (x) {
        // Nur sichtbare Schritte neu zeichnen, sonst kostet das Bild mehr Rechenzeit als noetig
        if (x - _anteil! >= .01) setState(() => _anteil = x);
      });
      if (l == null || _lauf != lauf) return;
      setState(() {
        // Erfuellt keiner alle Vorgaben, bleiben die naechsten stehen
        s.treffer = l.any(_passt) ? l.where(_passt).toList() : l;
        s.treiber = ts;
        s.basis = basis;
        s.heft = heft;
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

  static const _alle = [...vorgabefelder, feldEndstufe];
  static bool _passt(Treffer t) => t.fund.verstoss == 0;

  static String _anzahlText((int, String) x) => x.$1 == 1 ? tr('1 Treiber') : x.$2 == 'seriell' ? tr('{0} Treiber in Reihe', [x.$1]) : tr('{0} Treiber parallel', [x.$1]);

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), n = s.auswahl(a).length, laeuft = _anteil != null, l = s.treffer ?? const <Treffer>[];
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
          Raster([for (final x in _alle) Beschriftet(tr(x.name), Zahlkasten(_f[x.k]!, x.einheit, name: tr(x.name), onChanged: (t) => _aendere(() => s.felder[x.k] = t), onFertig: laeuft ? null : _los))], mindestens: 200),
          if (a.eigeneTreiber.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: Hakenfeld(tr('Eigene Treiber mitsuchen'), s.eigene, () => _aendere(() => s.eigene = !s.eigene))),
          ],
          Hinweis(tr('{0} Treiber rechnen mit. Welche das sind, stellst du auf der Seite „Treiber“ ein.', [n]), rand: const EdgeInsets.only(top: 10)),
          if (laeuft) ...[
            SizedBox(key: _unten, height: 14),
            Suchbalken(_anteil!),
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
    final t = l[s.wahl], L = t.fund.leistung, d = s.entwurf(s.wahl), typ = d['type'], vorher = a.leer ? null : rein(a.entwurf);
    Widget wert(String n, String v, String e) => Wertfeld(n, v, e);
    return [
      SizedBox(key: _unten, height: 16),
      if (!_passt(t)) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('Kein Treiber schafft alle Vorgaben. Am nächsten dran sind diese:'), style: schrift(14, F.gelb))),
      Ergebnistabelle(tr('Treiber'), [
        for (final (i, x) in l.indexed)
          (
            name: s.treiber[x.treiber].name,
            zusatz: s.treiber[x.treiber].eigen ? tr('eigener') : s.treiber[x.treiber].hersteller,
            taste: tr('Platz {0}: {1}', [i + 1, s.treiber[x.treiber].name]),
            l: x.fund.leistung,
            onTap: () => setState(() => s.wahl = i),
          ),
      ], s.wahl, s.heft!),
      const SizedBox(height: 12),
      Text(vorher == null ? s.treiber[t.treiber].name : tr('{0} (blau) und „{1}“ (grau)', [s.treiber[t.treiber].name, vorher['name']]), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(13, F.t2)),
      const SizedBox(height: 6),
      Kurvenvergleich(vorher, d, laut: s.ziel == Suchziel.laut),
      const SizedBox(height: 10),
      Raster([
        for (final q in regler[typ]!) wert(q.name, knapp(double.parse(q.wert(d).toStringAsFixed(1))), q.einheit),
        if (d[typ]['np'] case final num np) wert(tr('Anzahl Ports'), knapp(np), ''),
        if (L.luft > 0) wert(tr('Luftgeschwindigkeit'), fmt(L.luft, 0), 'm/s'),
        wert(tr('Kleinste Impedanz'), fmt(L.impedanz), 'Ω'),
      ], mindestens: 130, abstand: 8, zeilen: 8),
      Hinweis(tr('Pegel heißt: So laut spielt die Box überall im Einsatzbereich mindestens, in 1 m. Damit Hersteller vergleichbar sind, zählt Xmax hier nach einer gemeinsamen Regel, sofern bekannt. Im Entwurf steht wieder der Wert aus dem Datenblatt, der Pegel kann dort abweichen. Filter und Weiche rechnen nicht mit.'), rand: const EdgeInsets.only(top: 10)),
    ];
  }
}
