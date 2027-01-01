/// Dialog "Optimieren": Vorgaben eintragen, die App sucht dazu mehrere Vorschlaege mit demselben Treiber und derselben Bauform.
library;

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'modell.dart';
import 'vorgaben.dart';
import 'zustand.dart';

class OptimierDialog extends StatefulWidget {
  const OptimierDialog({super.key});
  @override
  State<OptimierDialog> createState() => OptimierDialogState();
}

class OptimierDialogState extends State<OptimierDialog> {
  late final _f = {for (final e in uebliche(App.lese(context)).entries) e.key: TextEditingController(text: e.value)};
  String? _fehler;
  double? _anteil;
  int _lauf = 0, _wahl = 0;
  final _unten = GlobalKey();

  Pflichtenheft? _heft;
  Suchergebnis? ergebnis;

  /// Waehlbare Entwuerfe: Vorschlaege oder, wenn es so nicht geht, die Auswege.
  List<({String name, Json entwurf, Leistung leistung})> _liste = const [];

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

  void _rolle() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_unten.currentContext case final c?) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 200));
      });

  void _verwirf() => setState(() {
        _lauf++;
        _anteil = null;
        _fehler = null;
        ergebnis = null;
        _liste = const [];
      });

  Future<void> _los() async {
    final a = App.lese(context);
    final (werte, falsch) = liesVorgaben(vorgabefelder, (k) => _f[k]!.text);
    if (falsch != null) return setState(() => _fehler = falsch);
    _verwirf();
    final lauf = _lauf;
    try {
      final heft = heftAus(werte);
      setState(() => _anteil = 0);
      _rolle();
      final e = await optimiere(rein(a.entwurf), heft, rechne: rechneImHintergrund, kerne: suchkerne, abbruch: () => _lauf != lauf, fortschritt: (x) {
        if (_lauf == lauf && x - _anteil! >= .01) setState(() => _anteil = x);
      });
      if (e == null || _lauf != lauf) return;
      setState(() {
        _anteil = null;
        _heft = heft;
        ergebnis = e;
        _wahl = 0;
        _liste = [
          for (final v in e.vorschlaege) (name: v.arten.map((z) => tr(kurzziele[z]!)).join(', '), entwurf: v.entwurf, leistung: v.leistung),
          for (final w in e.auswege) (name: w.lockern.map((x) => vorgabeText(x.$1, x.$2)).join(', '), entwurf: w.entwurf, leistung: w.leistung),
        ];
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

  @override
  Widget build(BuildContext context) {
    final a = App.von(context), laeuft = _anteil != null, e = ergebnis;
    return Dialograhmen(tr('Optimieren'),
        breit: true,
        text: tr('Trag ein, was die Box können muss. Die App sucht dazu mehrere Vorschläge, die alle Vorgaben einhalten und sich bauen lassen. Bauform und Treiber bleiben gleich. Ein leeres Feld heißt egal.'),
        fehler: _fehler,
        kinder: [
          const SizedBox(height: 12),
          Raster([
            for (final x in vorgabefelder) Beschriftet(tr(x.name), Zahlkasten(_f[x.k]!, x.einheit, name: tr(x.name), onChanged: (_) => _verwirf(), onFertig: laeuft ? null : _los)),
          ], mindestens: 200),
          Hinweis(tr('Der Einsatzbereich reicht vom tiefsten Ton, den die Box voll schaffen soll, bis zur Trennfrequenz. In Ports und Öffnungen sind 17 m/s bei PA üblich, 10 m/s bei HiFi. Filter und Weiche rechnen nicht mit.'), rand: const EdgeInsets.only(top: 10)),
          if (laeuft) ...[SizedBox(key: _unten, height: 14), Suchbalken(_anteil!)],
          if (e != null) ..._zeige(a, e),
        ],
        knoepfe: [
          abbrechen(context, e == null ? null : tr('Schließen')),
          if (laeuft) Knopf(tr('Suche anhalten'), onTap: _verwirf) else Knopf(e == null ? tr('Suchen') : tr('Nochmal suchen'), art: _liste.isEmpty ? Art.haupt : Art.normal, onTap: _los),
          if (_liste.isNotEmpty)
            Knopf(tr('Übernehmen'), art: Art.haupt, onTap: () {
              final x = _liste[_wahl], f = a.aendere(tr('Optimiert: {0}', [x.name]), (d) {
                d[d['type']] = kopie(x.entwurf[d['type']]);
                auffuellen(d);
              });
              if (f != null) return setState(() => _fehler = f);
              Navigator.of(context).pop();
              a.sage(tr('Vorschlag übernommen'), rueckgaengig: true);
            }),
        ]);
  }

  List<Widget> _zeige(App a, Suchergebnis e) {
    final g = _heft!, jetzt = suchbasis(rein(a.entwurf)), heute = Pruefer(g, Suchziel.laut, fein: true).pruefe(jetzt)?.leistung;
    Widget satz(String t, [Color f = F.t2]) => Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, style: schrift(14, f, FontWeight.w400, 1.45)));
    final kopf = SizedBox(key: _unten, height: 16);
    if (_liste.isEmpty) {
      return [kopf, satz(tr('Das geht mit diesem Treiber und dieser Bauform nicht, auch nicht mit einer gelockerten Vorgabe.'), F.gelb), if (e.naechster != null) satz(_verfehlt(e.naechster!.leistung, g))];
    }
    final x = _liste[_wahl], d = x.entwurf, np = (d[d['type']]['np'], jetzt[d['type']]['np']);
    String l(double v) => knapp(double.parse(v.toStringAsFixed(1)));
    return [
      kopf,
      if (e.vorschlaege.isEmpty) ...[
        satz(tr('Alle Vorgaben zusammen gehen nicht.'), F.gelb),
        if (e.naechster != null) satz(_verfehlt(e.naechster!.leistung, g)),
        satz(tr('Mit einer dieser Änderungen geht es:')),
        const SizedBox(height: 10),
      ],
      Ergebnistabelle(e.vorschlaege.isEmpty ? tr('Geht mit') : tr('Vorschlag'), [
        for (final (i, y) in _liste.indexed) (name: y.name, zusatz: null, taste: tr('Vorschlag {0}: {1}', [i + 1, y.name]), l: y.leistung, onTap: () => setState(() => _wahl = i)),
        if (heute != null) (name: tr('Jetzt'), zusatz: null, taste: tr('Jetzt'), l: heute, onTap: null),
      ], _wahl, g),
      satz(bremsText(x.leistung)),
      for (final h in e.hebel.take(2)) satz(tr('{0} brächte {1} dB mehr Pegel.', [vorgabeText(h.muss, h.wert), fmt(h.gewinn, 1)])),
      const SizedBox(height: 12),
      Text(tr('Vorschlag (blau) und jetzt (grau), Maximalpegel'), style: schrift(13, F.t2)),
      const SizedBox(height: 6),
      Kurvenvergleich(jetzt, d, laut: true),
      const SizedBox(height: 10),
      Raster([
        for (final q in regler[d['type']]!) Wertfeld(q.name, _vorherNachher(q.wert(jetzt), q.wert(d), l), q.einheit),
        if (np case (final num neu, final num alt)) Wertfeld(tr('Anzahl Ports'), _vorherNachher(alt, neu, (v) => knapp(v)), ''),
        if (x.leistung.luft > 0) Wertfeld(tr('Luftgeschwindigkeit'), fmt(x.leistung.luft, 0), 'm/s'),
        Wertfeld(tr('Kleinste Impedanz'), fmt(x.leistung.impedanz), 'Ω'),
      ], mindestens: 160, abstand: 8, zeilen: 8),
      Hinweis(tr('Pegel heißt: So laut spielt die Box überall im Einsatzbereich mindestens, in 1 m. Simuliert, nicht gemessen.'), rand: const EdgeInsets.only(top: 10)),
    ];
  }

  static String _vorherNachher(num alt, num neu, String Function(double) text) {
    final a = text(alt.toDouble()), b = text(neu.toDouble());
    return a == b ? a : tr('{0} statt {1}', [b, a]);
  }

  String _verfehlt(Leistung l, Pflichtenheft g) => tr('Am nächsten kam: {0}.', [
        [
          for (final x in l.verfehlt(g))
            switch (x) {
              Muss.volumen => tr('Volumen {0} statt {1} L', [fmt(l.volumen, 0), knapp(g.volumen!)]),
              Muss.pegel => tr('Pegel {0} statt {1} dB', [fmt(l.pegel, 1), knapp(g.pegel!)]),
              Muss.von => tr('spielt ab {0} statt {1} Hz', [fmt(l.von, 1), knapp(g.von)]),
              Muss.welligkeit => tr('Welligkeit {0} statt {1} dB', [fmt(l.welligkeit, 1), knapp(g.welligkeit!)]),
              Muss.luft => tr('Luft {0} statt {1} m/s', [fmt(l.luft, 1), knapp(g.luft!)]),
              Muss.impedanz => tr('Impedanz {0} statt {1} Ω', [fmt(l.impedanz), knapp(g.impedanz!)]),
            },
        ].join(', ')
      ]);
}
