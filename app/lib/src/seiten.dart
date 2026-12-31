/// Fenster der App: Kopfleiste mit Name und Logo, Seitenleiste und die vier Seiten.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'diagramm.dart';
import 'dialoge.dart';
import 'eingaben.dart';
import 'modell.dart';
import 'werkzeuge.dart';
import 'zustand.dart';

const version = '0.1';

class Fenster extends StatelessWidget {
  const Fenster({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context);
    return Scaffold(
      body: Column(children: [
        const _Marke(),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Seitenleiste(a),
            Expanded(
              child: FocusTraversalGroup(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _Kopfzeile(a),
                  Expanded(child: switch (a.seite) { 'cmp' => _Vergleich(a), 'drv' => _Treiberseite(a), 'set' => _Einstellungen(a), _ => a.leer ? _Leer(a) : _Entwurf(a) }),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Name und Logo, immer sichtbar.
class _Marke extends StatelessWidget {
  const _Marke();
  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: const BoxDecoration(color: F.leiste, border: Border(bottom: BorderSide(color: F.trenn))),
        child: Row(children: [
          const Logo('ohd', groesse: 34),
          const SizedBox(width: 10),
          Text('Open Horn Designer', style: schrift(17, F.t1, fett, 1.3).copyWith(letterSpacing: -.17)),
          Container(width: 1, height: 20, color: F.linie, margin: const EdgeInsets.only(left: 14, right: 14)),
          const Logo('ost', groesse: 17),
          const SizedBox(width: 6),
          Expanded(child: Text('Open Speaker Tools', overflow: TextOverflow.ellipsis, style: schrift(13, F.t2))),
          Text('Version $version, Vorschau', style: schrift(12, F.t3)),
        ]),
      );
}

/// Rechtsklick auf einen Entwurf zeigt sein Menue, auf dem Mac auch ein Klick mit Ctrl. [bau] bekommt den gewoehnlichen Klick verpackt.
class _Entwurfsmenue extends StatefulWidget {
  final App a;
  final Json d;
  final Widget Function(VoidCallback Function(VoidCallback) klick) bau;
  const _Entwurfsmenue(this.a, this.d, this.bau);
  @override
  State<_Entwurfsmenue> createState() => _EntwurfsmenueState();
}

class _EntwurfsmenueState extends State<_Entwurfsmenue> {
  Offset _ort = Offset.zero;
  void _zeige() {
    final a = widget.a, id = widget.d['id'] as String, aussen = Navigator.of(context, rootNavigator: true).context;
    zeigeMenue(context, bei: _ort, (zu) => [
          Menuepunkt('Umbenennen', onTap: () {
            zu();
            a.waehle(id);
            zeigeDialog(aussen, const UmbenennenDialog());
          }),
          Menuepunkt('Duplizieren', onTap: () {
            zu();
            a.waehle(id);
            a.dupliziere();
          }),
          Menuepunkt('Löschen', farbe: F.rot, onTap: () {
            zu();
            a.loesche(id);
          }),
        ]);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) => _ort = e.position,
        child: GestureDetector(
          onSecondaryTap: _zeige,
          child: widget.bau((sonst) => () => defaultTargetPlatform == TargetPlatform.macOS && HardwareKeyboard.instance.isControlPressed ? _zeige() : sonst()),
        ),
      );
}

class _Seitenleiste extends StatelessWidget {
  final App a;
  const _Seitenleiste(this.a);
  Widget _punkt(BuildContext c, String k, String symbol, String text) {
    final s = schmal(c), an = a.seite == k, bild = Zeichen(symbol, farbe: an ? F.blau : F.t1), t = Text(text, overflow: TextOverflow.ellipsis, style: schrift(s ? 12 : 14, F.t1, FontWeight.w400, 1.3));
    return Taste(
      onTap: () => k == 'drv' ? oeffneTreiberseite(a) : a.stelle(() => a.seite = k),
      gewaehlt: an,
      bau: (_, ueber) => Container(
        height: s ? 58 : 38,
        padding: EdgeInsets.symmetric(horizontal: s ? 2 : 10),
        decoration: BoxDecoration(color: an || ueber ? F.feld : null, borderRadius: rund(6), border: Border.all(color: an ? F.kante : Colors.transparent)),
        child: s ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [bild, const SizedBox(height: 4), FittedBox(fit: BoxFit.scaleDown, child: t)]) : Row(children: [bild, const SizedBox(width: 10), Expanded(child: t)]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = schmal(context);
    return Container(
      width: s ? 94 : 228,
      padding: EdgeInsets.symmetric(horizontal: s ? 6 : 10, vertical: s ? 8 : 10),
      decoration: const BoxDecoration(color: F.basis, border: Border(right: BorderSide(color: F.trenn))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _punkt(context, 'design', 'design', 'Entwurf'),
        const SizedBox(height: 4),
        _punkt(context, 'cmp', 'cmp', 'Vergleich'),
        const SizedBox(height: 4),
        _punkt(context, 'drv', 'drv', 'Treiber'),
        if (s) const Spacer() else ...[
          const SizedBox(height: 14),
          Container(height: 1, color: F.linie),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 0, 8),
            child: Row(children: [Expanded(child: Text('Entwürfe', style: schrift(13, F.t1, fett))), Knopf('Neu', symbol: 'plus', klein: true, name: 'Neuer Entwurf', onTap: () => zeigeDialog(context, const NeuDialog()))]),
          ),
          Expanded(
            child: a.leer ? const Hinweis('Noch keine Entwürfe.', rand: EdgeInsets.fromLTRB(2, 4, 0, 0)) : ListView.separated(
              itemCount: a.entwuerfe.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final d = a.entwuerfe[i], an = a.seite == 'design' && d['id'] == a.aktuell;
                return _Entwurfsmenue(a, d, (klick) => Taste(
                  onTap: klick(() => a.waehle(d['id'])),
                  gewaehlt: an,
                  bau: (_, ueber) => Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: an ? Color.alphaBlend(F.ton, F.basis) : ueber ? F.feld : F.karte, borderRadius: rund(6), border: Border.all(color: an ? F.blau : F.linie)),
                    child: Row(children: [
                      FormBild(d['type'], breite: 34, farbe: F.t2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${d['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(14, F.t1, FontWeight.w400, 1.3)),
                          Text(bauformen[d['type']]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3, FontWeight.w400, 1.25)),
                        ]),
                      ),
                    ]),
                  ),
                ));
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        _punkt(context, 'set', 'set', 'Einstellungen'),
      ]),
    );
  }
}

const _titel = {
  'design': ('Entwurf', 'Noch kein Entwurf angelegt'),
  'cmp': ('Vergleich', 'Entwürfe übereinanderlegen'),
  'drv': ('Treiber', 'Auswählen, prüfen, eigene anlegen'),
  'set': ('Einstellungen', 'Vorgaben für neue Entwürfe'),
};

class _Kopfzeile extends StatelessWidget {
  final App a;
  const _Kopfzeile(this.a);
  @override
  Widget build(BuildContext context) {
    final s = schmal(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: EdgeInsets.symmetric(horizontal: s ? 12 : 16, vertical: 7),
      decoration: const BoxDecoration(color: F.leiste, border: Border(bottom: BorderSide(color: F.trenn))),
      child: a.seite == 'design' && !a.leer ? _entwurf(context, s) : _seite(context),
    );
  }

  Widget _seite(BuildContext context) {
    final (t, u) = _titel[a.seite]!;
    return Row(children: [
      Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: schrift(14, F.t1, fett, 1.3)), Text(u, style: schrift(12, F.t3))])),
      if (a.seite == 'design') ...[
        Werkzeugknopf('Rückgängig', 'undo', onTap: a.kannZurueck ? a.zurueck : null),
        const SizedBox(width: 14),
        Werkzeugknopf('Öffnen', 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
      ],
      if (a.seite == 'drv') Knopf('Eigener Treiber', symbol: 'plus', onTap: () => zeigeDialog(context, EigenerTreiberDialog(TreiberEintrag('Mein Treiber', '', 12, null, {'re': 5.5, 'le': 1, 'bl': 18, 'mmd': 70, 'cms': .15, 'rms': 4, 'sd': 530, 'xmax': 8, 'pe': 400})))),
      if (a.seite == 'cmp')
        Builder(
          builder: (c) => Knopf('Hinzufügen', symbol: 'plus', art: Art.haupt, onTap: () => zeigeMenue(c, (zu) => [
                for (final d in a.entwuerfe)
                  if (!a.vergleich.contains(d['id']))
                    Menuepunkt('Einblenden: ${d['name']}', onTap: () {
                      zu();
                      a.stelle(() => a.vergleich.add(d['id']));
                    }),
                Menuepunkt('Neuer Entwurf', onTap: () {
                  zu();
                  zeigeDialog(context, const NeuDialog());
                }),
                if (!a.leer) Menuepunkt('Kopie von „${a.entwurf['name']}“', onTap: () {
                  zu();
                  a.dupliziere();
                }),
                Menuepunkt('Aus Datei (Hornresp oder Projekt)', onTap: () {
                  zu();
                  zeigeDialog(context, const OeffnenDialog());
                }),
              ])),
        ),
    ]);
  }

  Widget _entwurf(BuildContext context, bool s) {
    final d = a.entwurf, h = auffaelligkeiten(a.rechner.entwurf(d), a.ergebnis), gap = SizedBox(width: s ? 10 : 14);
    return Row(children: [
      Expanded(
        child: Builder(
          builder: (c) => Align(alignment: Alignment.centerLeft, child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Taste(
              name: 'Entwurf ${d['name']}, wechseln',
              radius: 7,
              onTap: () => zeigeMenue(c, (zu) => [
                    for (final x in a.entwuerfe)
                      Menuepunkt('${x['name']}', gewaehlt: x['id'] == d['id'], autofokus: x['id'] == d['id'], onTap: () {
                        zu();
                        a.waehle(x['id']);
                      }),
                    Menuepunkt('Neuer Entwurf', symbol: 'plus', onTap: () {
                      zu();
                      zeigeDialog(context, const NeuDialog());
                    }),
                  ]),
              bau: (_, ueber) => Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: ueber ? F.feld : F.karte, border: Border.all(color: F.linie), borderRadius: rund(7)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (!s) ...[FormBild(d['type'], breite: 36), const SizedBox(width: 10)],
                  Flexible(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${d['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(14, F.t1, fett, 1.3)),
                      Text(bauformen[d['type']]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3, FontWeight.w400, 1.3)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  const Zeichen('down', groesse: 16, farbe: F.t2),
                ]),
              ),
            ),
          )),
        ),
      ),
      const SizedBox(width: 8),
      Werkzeugknopf('Rückgängig', 'undo', onTap: a.kannZurueck ? a.zurueck : null),
      const SizedBox(width: 6),
      Werkzeugknopf('Wiederholen', 'redo', onTap: a.kannVor ? a.vor : null),
      gap,
      Builder(
        builder: (c) => Werkzeugknopf(h.isEmpty ? 'Alles gut' : '${h.length} ${h.length > 1 ? 'Hinweise' : 'Hinweis'}', h.isEmpty ? 'ok' : 'warn',
            farbe: h.isEmpty ? F.gruen : F.gelb, onTap: () => zeigeMenue(c, (_) => h.isEmpty ? const [Menuetext('Impedanz, Hub und Port liegen im üblichen Bereich.', titel: 'Keine Auffälligkeiten')] : [for (final (t, x) in h) Menuetext(x, titel: t)])),
      ),
      gap,
      Builder(builder: (c) => Werkzeugknopf('Werkzeuge', 'opt', onTap: () => zeigeMenue(c, (zu) => werkzeugmenue(context, a, zu)))),
      gap,
      Werkzeugknopf('Öffnen', 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
      const SizedBox(width: 6),
      Werkzeugknopf('Exportieren', 'exp', onTap: () => zeigeDialog(context, const ExportDialog())),
      gap,
      Builder(
        builder: (c) => Werkzeugknopf('Mehr', 'dots', onTap: () => zeigeMenue(c, (zu) => [
              Menuepunkt('Umbenennen', onTap: () {
                zu();
                zeigeDialog(context, const UmbenennenDialog());
              }),
              Menuepunkt('Duplizieren', onTap: () {
                zu();
                a.dupliziere();
              }),
              Menuepunkt('Auf Anfang zurück', onTap: () {
                zu();
                a.holeStand(0);
                a.sage('Auf Anfang zurückgesetzt. Wiederholen holt die Änderungen zurück.');
              }),
              Menuepunkt('Löschen', farbe: F.rot, onTap: () {
                zu();
                a.loesche();
              }),
            ])),
      ),
    ]);
  }
}

class _Fuss extends StatelessWidget {
  final bool gespeichert;
  const _Fuss({this.gespeichert = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: const BoxDecoration(color: F.leiste, border: Border(top: BorderSide(color: F.trenn))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Gerechnet (1D), nicht gemessen', style: schrift(12, F.t3)),
          if (gespeichert) ValueListenableBuilder(valueListenable: App.lese(context).speicherFehler, builder: (_, f, _) => Text(f ? 'Speichern hat nicht geklappt. Bitte exportieren.' : 'Automatisch gespeichert', style: schrift(12, f ? F.gelb : F.t3))),
        ]),
      );
}

// ---- Diagramm-Knoepfe
Widget _bereichknopf(App a) => Builder(
      builder: (c) => Knopf(bereichText(a.bereich), pfeil: true, name: 'Frequenzbereich ${bereichText(a.bereich, ' bis ')}, ändern', onTap: () => zeigeMenue(c, (zu) => [
            for (var i = 0; i < bereiche.length; i++)
              Menuepunkt(bereichText(i, ' bis '), gewaehlt: i == a.bereich, autofokus: i == a.bereich, onTap: () {
                zu();
                a.stelle(() => a.bereich = i);
              }),
          ])),
    );

Widget _glaettknopf(App a, {bool klein = false}) => Builder(
      builder: (c) => Knopf('Glättung: ${a.glaettung > 0 ? '1/${a.glaettung}' : 'aus'}', symbol: 'wave', pfeil: true, klein: klein, an: a.glaettung > 0, onTap: () => zeigeMenue(c, (zu) => [
            for (final (n, t) in const [(0, 'Keine Glättung'), (12, '1/12 Oktave'), (6, '1/6 Oktave')])
              Menuepunkt(t, gewaehlt: n == a.glaettung, autofokus: n == a.glaettung, onTap: () {
                zu();
                a.stelle(() => a.glaettung = n);
              }),
            const Menuetext('Mittelt den Pegel nur in der Anzeige. Kennwerte und Export bleiben ungeglättet.'),
          ], breite: 280)),
    );

/// Knopf "Mehr" mit allen weiteren Diagrammen nach Gruppen.
Widget _ansichtknopf(App a, String wahl, ValueChanged<String> setze, bool Function(String) gibt) {
  final mehr = !hauptansichten.contains(wahl), gruppen = [for (final (g, l) in ansichtGruppen) if (l.any(gibt)) (g, l.where(gibt).toList())];
  return Builder(
    builder: (c) => Knopf(mehr ? ansichten[wahl]!.name : 'Mehr', pfeil: true, an: mehr, name: mehr ? 'Diagramm ${ansichten[wahl]!.name}, ändern' : 'Weitere Diagramme', onTap: () => zeigeMenue(c, (zu) => [
          Raster([
            for (final (g, l) in gruppen)
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 4), child: Text(g, style: schrift(12, F.t2, fett))),
                for (final k in l)
                  Menuepunkt(ansichten[k]!.name, gewaehlt: k == wahl, autofokus: k == wahl, onTap: () {
                    zu();
                    setze(k);
                  }),
              ]),
          ], mindestens: 186, zeilen: 4),
        ], breite: 620)),
  );
}

class _Diagrammkopf extends StatelessWidget {
  final List<Widget> kinder;
  const _Diagrammkopf(this.kinder);
  @override
  Widget build(BuildContext context) => Wrap(spacing: schmal(context) ? 4 : 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: kinder);
}

double _diagrammhoehe(BuildContext c) => (MediaQuery.sizeOf(c).height * .46).clamp(260, 520).toDouble();
Widget _diagrammfeld(BuildContext c, Widget bild, {bool unten = true}) => Container(height: _diagrammhoehe(c), decoration: BoxDecoration(color: F.tief, border: Border(top: const BorderSide(color: F.linie), bottom: unten ? const BorderSide(color: F.linie) : BorderSide.none)), child: bild);

Punkte _glatt(App a, String v, Punkte p) => a.glaettung > 0 && glaettbar.contains(v) ? punkte(p.x, geglaettet(p.x, p.y, a.glaettung)) : p;

// ---- Kein Entwurf vorhanden
class _Leer extends StatelessWidget {
  final App a;
  const _Leer(this.a);
  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(color: F.karte, border: Border.all(color: F.linie), borderRadius: rund(8)),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Center(child: FormBild('horn', breite: 72, farbe: F.t2)),
                    const SizedBox(height: 14),
                    Text('Kein Entwurf vorhanden', textAlign: TextAlign.center, style: schrift(17, F.t1, fett, 1.3)),
                    const SizedBox(height: 6),
                    Text('Leg einen neuen Entwurf an oder öffne eine Datei aus Hornresp oder einem Projekt.', textAlign: TextAlign.center, style: schrift(14, F.t2)),
                    const SizedBox(height: 18),
                    Knopf('Neuer Entwurf', symbol: 'plus', art: Art.haupt, onTap: () => zeigeDialog(context, const NeuDialog())),
                    const SizedBox(height: 8),
                    Knopf('Datei öffnen', symbol: 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
                    if (a.papierkorb.lastOrNull case final g?) ...[
                      const SizedBox(height: 8),
                      Knopf('„${g.entwurf['name']}“ zurückholen', symbol: 'undo', onTap: a.holeGeloeschten),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
        const _Fuss(gespeichert: true),
      ]);
}

// ---- Entwurf
class _Entwurf extends StatelessWidget {
  final App a;
  const _Entwurf(this.a);
  @override
  Widget build(BuildContext context) {
    final s = schmal(context), d = a.entwurf, spalte = switch (a.reiter) { 'all' => const AlleWerte(), 'filter' => const FilterSpalte(), _ => const ReglerSpalte() };
    return Column(children: [
      _Formenleiste(a),
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: s ? 312 : 360,
            child: SingleChildScrollView(
              key: PageStorageKey('eingabe-${a.reiter}-${d['type']}'),
              primary: false,
              padding: EdgeInsets.fromLTRB(s ? 12 : 16, 14, 10, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Segment([('slider', 'Regler'), ('all', 'Alle Werte'), ('filter', filterAn(d) ? 'Filter (an)' : 'Filter')], a.reiter, (k) => a.stelle(() => a.reiter = k), gleichBreit: true),
                const SizedBox(height: 12),
                KeyedSubtree(key: ValueKey('${d['id']}-${a.reiter}'), child: spalte),
              ]),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              padding: EdgeInsets.fromLTRB(4, 14, s ? 10 : 14, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_Diagrammkarte(a), const SizedBox(height: 12), _Kennzahlen(a), const SizedBox(height: 12), _Verlaufskarte(a)]),
            ),
          ),
        ]),
      ),
      const _Fuss(gespeichert: true),
    ]);
  }
}

class _Formenleiste extends StatelessWidget {
  final App a;
  const _Formenleiste(this.a);
  @override
  Widget build(BuildContext context) {
    final s = schmal(context), t = a.entwurf['type'] as String, haupt = bauformen.keys.take(hauptformen).toList(), extra = !haupt.contains(t);
    Widget feld(Widget bild, String text, bool an, VoidCallback tun, {bool pfeil = false, String? name}) => Taste(
          onTap: tun,
          gewaehlt: an,
          name: name,
          radius: 7,
          bau: (_, ueber) => Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: s ? 4 : 8),
            decoration: BoxDecoration(color: an ? Color.alphaBlend(F.ton, F.karte) : ueber ? F.feld : F.karte, border: Border.all(color: an ? F.blau : ueber ? F.kante : F.linie, width: an ? 2 : 1), borderRadius: rund(7)),
            child: Stack(alignment: Alignment.center, children: [
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [bild, const SizedBox(height: 4), Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(s ? 12 : 12.5, an || ueber ? F.t1 : F.t2, mittel, 1.2))]),
              if (pfeil) const Positioned(right: 2, top: 7, child: Zeichen('down', groesse: 14, farbe: F.t2)),
            ]),
          ),
        );
    Color f(bool an) => an ? F.t1 : F.t2;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: s ? 12 : 16, vertical: s ? 10 : 12),
      decoration: const BoxDecoration(color: F.basis, border: Border(bottom: BorderSide(color: F.trenn))),
      child: Row(children: [
        for (final k in haupt) ...[
          Expanded(flex: 40 + bauformen[k]!.length * 4, child: feld(FormBild(k, farbe: f(k == t)), bauformen[k]!, k == t, () => a.wechsleTyp(k))),
          SizedBox(width: s ? 6 : 8),
        ],
        Expanded(
          flex: 76,
          child: feld(extra ? FormBild(t) : const WeitereBild(farbe: F.t2), extra ? bauformen[t]!.replaceFirst('Bandpass ', 'BP ') : 'Weitere', extra, () => zeigeDialog(context, const BauformDialog()), pfeil: true, name: extra ? 'Bauform ${bauformen[t]}, weitere Bauformen' : 'Weitere Bauformen'),
        ),
      ]),
    );
  }
}

String _bedingung(Json d, String v) {
  final e = d['env'] as Json, u = '${fmt(e['u'], 2)} V', t = d['type'];
  final raum = switch (zahl(e, 'ang')) { 4 => 'freier Raum', 2 => 'Halbraum', 1 => 'Viertelraum', .5 => 'Achtelraum', final x => 'Raumwinkel ${fmt(x, 1)} π' };
  const kolben = 'Wie ein flacher runder Kolben von der Größe der Mündung.';
  final s = switch (v) {
    'max' => 'Lautester Pegel in 1 m, bevor Hub, Wärme oder Endstufe (${fmt(e['umax'], 0)} V) begrenzt.',
    'v' => 'Spitzenwert in Port oder Mündung beim Maximalpegel.',
    'x' => 'Spitzenhub in eine Richtung bei $u.',
    'vm' => 'Effektivwert bei $u.',
    'druck' => 'Effektivwert direkt vor und hinter der Membran bei $u.',
    'zak' => const {'horn', 'closed', 'br', 'pm'}.contains(t) ? 'Was die Membran oder der Horn-Hals an Luftlast sieht.' : 'Luftlast an der Vorderseite der Membran, mit allem, was dort angeschlossen ist.',
    'eta' => 'Abgestrahlte Leistung geteilt durch aufgenommene.',
    'pel' => 'Wirkleistung bei $u.',
    'i' => 'Bei $u.',
    'filt' => 'Aktive Filter, Weiche und Kabel zusammen.',
    'gd' => 'Laufzeit des Schalls aus allen Öffnungen.',
    'ph' => 'Schalldruck in 1 m, ohne den Weg durch die Luft.',
    'ax' => 'Bei $u in 1 m, mit Bündelung nach vorn.',
    'bw' || 'di' || 'pol' => kolben,
    'k2' => 'Richtwert beim Maximalpegel, nur die Luft im Horn.',
    'komp' => 'Verlust durch die heiße Schwingspule bei vollem Pegel.',
    'imp' => 'Bis 2 kHz gerechnet, ohne den Weg durch die Luft.',
    'hall' => 'Wie schnell jede Frequenz ausklingt, jede auf 0 dB gesetzt.',
    _ => 'Bei $u in 1 m Abstand, $raum.',
  };
  return s + (v == 'pol' ? '' : (filterAn(d) ? ' Mit Filter.' : '') + (zahl(e, 'boxen') > 1 ? ' ${fmt(e['boxen'], 0)} Boxen.' : ''));
}

class _Diagrammkarte extends StatelessWidget {
  final App a;
  const _Diagrammkarte(this.a);

  /// Bis zu vier fruehere Staende derselben Bauform mit anderen Kurven.
  List<Json> _fruehere() {
    final d = a.entwurf, v = a.verlauf, gesehen = {rechenschluessel(d)}, o = <Json>[];
    for (var i = v.stelle - 1; i >= 0 && o.length < 4; i--) {
      final g = auffuellen(jsonDecode(v.liste[i].stand));
      if (g['type'] == d['type'] && gesehen.add(rechenschluessel(g))) o.add(g);
    }
    return o;
  }

  Widget _bild() {
    final d = a.entwurf, v = a.ansicht, r = bereiche[a.bereich], q = a.rechner;
    if (v == 'imp') return Zeitbild(q.impuls(d));
    if (v == 'pol') return Farbkarte(q.richtWert(d, r), bereich: r, y0: -90, y1: 90, teil: 45, tiefe: 30, kopf: 'Winkel in Grad', einheit: '°');
    if (v == 'hall') return Farbkarte(q.nachhallWert(d, r), bereich: r, y0: -20, y1: q.nachhall(d, r).bisMs.clamp(30, 200), teil: 50, tiefe: 40, kopf: 'Zeit in ms', einheit: 'ms');
    final l = q.linien(d, r, v);
    if (l.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Hinweis('Diesen Klirr gibt es nur bei Bauformen mit Horn oder Kanal. Er entsteht, wenn sich die Luft im engen Hals stark verdichtet.'));
    if (mehrlinig.contains(v)) {
      return Kurvenbild([
        for (final (i, (_, p)) in l.indexed) Linie(_glatt(a, v, p), kurvenFarben[(i + 1) % 8]),
        if (v == 'out' && l.length > 1) Linie(_glatt(a, v, q.linien(d, r, 'spl').first.$2), F.blau, breite: 2.4),
      ], v, r, glaettung: a.glaettung, vergleich: true);
    }
    Punkte erste(Json x) => switch (q.linien(x, r, v)) { [(_, final p), ...] => _glatt(a, v, p), _ => punkte(const [], const []) };
    final me = d['meas'], k = v == 'max' ? q.kurven(d, r) : null;
    return Kurvenbild([
      if (v != 'komp') for (final (i, g) in _fruehere().indexed) Linie(erste(g), F.blau, geist: true, deckung: .42 - i * .08),
      if (a.festgehalten != null) Linie(erste(a.festgehalten!), F.gelb, breite: 1.8),
      if (me != null && v == 'spl') Linie(_glatt(a, v, punkte([for (final p in me['pts']) (p[0] as num).toDouble()], [for (final p in me['pts']) (p[1] as num).toDouble() + (me['off'] as num)])), F.gruen, breite: 1.8, gestrichelt: true),
      Linie(erste(d), F.blau),
    ], v, r, xmax: hole(d, 'drv.xmax'), f3: a.ergebnis.z.f3, grenze: k == null ? null : (k.f, k.grenze), glaettung: glaettbar.contains(v) ? a.glaettung : 0);
  }

  Widget _eintrag(Color f, String t, {bool gestrichelt = false, double deckung = 1}) => Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 18, child: gestrichelt ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 0; i < 3; i++) Container(width: 5, height: 3, color: f)]) : Container(height: 3, decoration: BoxDecoration(color: f.withValues(alpha: deckung), borderRadius: rund(2)))),
        const SizedBox(width: 7),
        Flexible(child: Text(t, overflow: TextOverflow.ellipsis, style: schrift(13, F.t2))),
      ]);

  @override
  Widget build(BuildContext context) {
    final d = a.entwurf, v = a.ansicht, me = d['meas'], r = bereiche[a.bereich];
    final List<Widget> legende;
    if (v == 'imp') {
      legende = [_eintrag(F.blau, 'Impuls'), _eintrag(F.gelb, 'Sprung')];
    } else if (bilder.contains(v)) {
      legende = [Text('Heller heißt lauter.', style: schrift(13, F.t2))];
    } else if (mehrlinig.contains(v)) {
      final l = a.rechner.linien(d, r, v);
      legende = [for (final (i, (n, _)) in l.indexed) _eintrag(kurvenFarben[(i + 1) % 8], n), if (v == 'out' && l.length > 1) _eintrag(F.blau, 'Zusammen')];
    } else {
      legende = [
        _eintrag(F.blau, 'Aktuell'),
        if (v != 'komp' && _fruehere().isNotEmpty) _eintrag(F.blau, 'Frühere Stände', deckung: .45),
        if (a.festgehalten != null) _eintrag(F.gelb, '${a.festgehalten!['name']} (festgehalten)'),
        if (me != null) ...[
          _eintrag(F.gruen, '${me['name']} (gemessen)${v == 'spl' ? '' : ', nur unter Pegel sichtbar'}', gestrichelt: true),
          if (v == 'spl') ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Versatz', style: schrift(13, F.t2)),
              const SizedBox(width: 8),
              Zahlenfeld(hole(d, 'meas.off'), 'dB', name: 'Versatz der Messung', nachkomma: 1, breite: 98, onWert: (x) => x.abs() > 100 ? 'Versatz geht von −100 bis 100.' : a.aendere('Messung um ${fmt(x, 1)} dB verschoben', (d) => d['meas']['off'] = glatt(x))),
            ]),
            Knopf('Entfernen', symbol: 'x', klein: true, name: 'Messung entfernen', onTap: () => a.versuche('Messung entfernt', (d) => d.remove('meas'))),
          ],
        ],
      ];
    }
    final werkzeuge = [if (glaettbar.contains(v)) _glaettknopf(a, klein: true), if (!bilder.contains(v) && !mehrlinig.contains(v)) Knopf('Messung laden', symbol: 'open', klein: true, onTap: () => zeigeDialog(context, const MessungDialog()))];
    return Kasten(
      kopfRand: const EdgeInsets.all(8),
      kopf: _Diagrammkopf([Segment([for (final k in hauptansichten) (k, ansichten[k]!.name)], v, (k) => a.stelle(() => a.ansicht = k)), _ansichtknopf(a, v, (k) => a.stelle(() => a.ansicht = k), (_) => true)]),
      kinder: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(children: [
            Expanded(child: Text(_bedingung(d, v), style: schrift(13, F.t2))),
            const SizedBox(width: 8),
            Knopf(a.festgehalten == null ? 'Festhalten' : 'Lösen', symbol: 'pin', an: a.festgehalten != null, tipp: 'Aktuelle Kurve zum Vergleich stehen lassen', onTap: () => a.stelle(() => a.festgehalten = a.festgehalten == null ? kopie(d) as Json : null)),
            const SizedBox(width: 8),
            _bereichknopf(a),
          ]),
        ),
        _diagrammfeld(context, _bild()),
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(children: [
            Expanded(child: Wrap(spacing: 16, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: legende)),
            for (final w in werkzeuge) ...[const SizedBox(width: 6), w],
          ]),
        ),
      ],
    );
  }
}

class _Kennzahlen extends StatelessWidget {
  final App a;
  const _Kennzahlen(this.a);
  @override
  Widget build(BuildContext context) {
    final e = a.ergebnis, z = e.z;
    Widget w(String n, String v, String u) => Wertfeld(n, v, u, gross: true);
    return Raster([
      w('Unten bis (−3 dB)', fmt(z.f3, 0), z.f3 == null ? '' : 'Hz'),
      w('Pegel im Mittel', fmt(z.bezug, 1), 'dB'),
      w('Welligkeit 60–150 Hz', fmt(z.welligkeit, 1), 'dB'),
      w('Kleinste Impedanz', fmt(z.zMin, 1), 'Ω'),
      w('Maximal bei 50 Hz', fmt(e.max50, 0), 'dB'),
      w('Luftvolumen', fmt(z.volumen, 0), 'L'),
      if (z.fb != null) ...[w('Abstimmung', fmt(z.fb, 0), 'Hz'), e.hubPassiv == null ? w('Luft im Port', fmt(z.vMax, 0), 'm/s') : w('Hub Passivmembran', fmt(e.hubPassiv, 0), 'mm')],
    ], spalten: MediaQuery.sizeOf(context).width >= 1500 ? 6 : 3, abstand: 8, zeilen: 8);
  }
}

class _Verlaufskarte extends StatelessWidget {
  final App a;
  const _Verlaufskarte(this.a);
  @override
  Widget build(BuildContext context) {
    final v = a.verlauf, n = v.liste.length;
    return Kasten(
      kopf: Row(children: [Expanded(child: Text('Verlauf', style: schrift(14, F.t1, fett))), Text('Klick holt einen Stand zurück', style: schrift(12.5, F.t3))]),
      kinder: [
        for (var i = n - 1; i >= 0 && i >= n - 8; i--)
          () {
            final e = a.rechner.kennzahlen(auffuellen(jsonDecode(v.liste[i].stand))).z, an = i == v.stelle;
            return Taste(
              onTap: () => a.holeStand(i),
              gewaehlt: an,
              radius: 0,
              bau: (_, ueber) => Container(
                constraints: const BoxConstraints(minHeight: 38),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: an ? F.ton : ueber ? F.feld : null, border: Border(left: BorderSide(color: an ? F.blau : Colors.transparent, width: 3), bottom: BorderSide(color: i == n - 1 && n == 1 ? Colors.transparent : F.zart))),
                child: Row(children: [
                  Expanded(child: Text.rich(TextSpan(text: v.liste[i].text, children: [if (an) TextSpan(text: '   aktuell', style: schrift(12, F.link))]), style: schrift(14, an ? F.t1 : F.t2))),
                  const SizedBox(width: 12),
                  Text('${e.f3 == null ? '' : '${fmt(e.f3, 0)} Hz, '}${fmt(e.volumen, 0)} L', style: schrift(14, an ? F.t1 : F.t2)),
                ]),
              ),
            );
          }(),
      ],
    );
  }
}

// ---- Tabellen
Widget _zelle(Widget w, double breite, {bool links = false}) => breite == 0 ? const SizedBox() : SizedBox(width: breite, child: Align(alignment: links ? Alignment.centerLeft : Alignment.centerRight, child: w));

// ---- Vergleich
class _Vergleich extends StatelessWidget {
  final App a;
  const _Vergleich(this.a);
  @override
  Widget build(BuildContext context) {
    final v = a.vergleichAnsicht, r = bereiche[a.bereich], s = schmal(context);
    bool gibt(String k) => !bilder.contains(k) && !mehrlinig.contains(k);
    final linien = <Linie>[
      for (final (i, d) in a.entwuerfe.indexed)
        if (a.vergleich.contains(d['id']))
          if (a.rechner.linien(d, r, v) case [(_, final p), ...]) Linie(_glatt(a, v, p), kurvenFarben[i % 8]),
    ];
    const kopf = ['Typ', 'Unten bis', 'Pegel', 'Welligkeit', 'Max. 50 Hz', 'Z min.', 'Volumen'];
    final breiten = s ? [0.0, 66.0, 70.0, 72.0, 78.0, 54.0, 66.0] : [180.0, 86.0, 86.0, 92.0, 98.0, 74.0, 84.0];
    Text t(String x) => Text(x, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(s ? 13 : 14));
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(s ? 12 : 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Kasten(
              kopfRand: const EdgeInsets.all(8),
              kopf: _Diagrammkopf([
                Segment([for (final k in hauptansichten) (k, ansichten[k]!.name)], v, (k) => a.stelle(() => a.vergleichAnsicht = k)),
                _ansichtknopf(a, v, (k) => a.stelle(() => a.vergleichAnsicht = k), gibt),
                if (glaettbar.contains(v)) _glaettknopf(a),
                _bereichknopf(a),
              ]),
              kinder: [
                _diagrammfeld(context, linien.isEmpty ? Padding(padding: const EdgeInsets.all(20), child: Hinweis(a.leer ? 'Es gibt noch keinen Entwurf. „Hinzufügen“ oben legt einen an.' : a.vergleich.isEmpty ? 'Hake unten einen Entwurf an oder drück oben auf „Hinzufügen“.' : 'Für diese Bauformen gibt es dieses Diagramm nicht.')) : Kurvenbild(linien, v, r, vergleich: true, glaettung: glaettbar.contains(v) ? a.glaettung : 0), unten: false),
              ],
            ),
            const SizedBox(height: 12),
            if (!a.leer) Kasten(
              kopf: Row(children: [Expanded(child: Text('Entwürfe', style: schrift(14, F.t1, fett))), Text('Angehakte erscheinen oben im Diagramm', style: schrift(12.5, F.t3))]),
              kinder: [
                LayoutBuilder(builder: (_, g) {
                  final fest = breiten.fold(0.0, (x, y) => x + y) + 90 + 24, erste = (g.maxWidth - fest).clamp(190.0, 600.0);
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: Row(children: [_zelle(Text('Entwurf', style: schrift(12.5, F.t2, mittel)), erste, links: true), for (final (i, k) in kopf.indexed) _zelle(Text(k, style: schrift(12.5, F.t2, mittel)), breiten[i]), const SizedBox(width: 90)]),
                      ),
                      for (final (i, d) in a.entwuerfe.indexed)
                        () {
                          final e = a.rechner.kennzahlen(d), z = e.z, an = a.vergleich.contains(d['id']), farbe = kurvenFarben[i % 8];
                          return _Entwurfsmenue(a, d, (klick) => Container(
                            width: erste + fest,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: const BoxDecoration(border: Border(top: BorderSide(color: F.zart))),
                            child: Row(children: [
                              SizedBox(
                                width: erste,
                                child: Taste(
                                  name: '${d['name']} im Diagramm ${an ? 'ausblenden' : 'einblenden'}',
                                  gewaehlt: an,
                                  onTap: klick(() => a.stelle(() => an ? a.vergleich.remove(d['id']) : a.vergleich.add(d['id']))),
                                  bau: (_, _) => Row(children: [
                                    Kaestchen(an),
                                    const SizedBox(width: 9),
                                    Container(width: 18, height: 4, decoration: BoxDecoration(color: an ? farbe : null, border: Border.all(color: farbe), borderRadius: rund(2))),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Text('${d['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(s ? 13 : 14, F.t1, fett)),
                                        if (s) Text(bauformen[d['type']]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3)),
                                      ]),
                                    ),
                                  ]),
                                ),
                              ),
                              for (final (k, x) in [bauformen[d['type']]!, z.f3 == null ? '–' : '${fmt(z.f3, 0)} Hz', '${fmt(z.bezug, 1)} dB', '${fmt(z.welligkeit, 1)} dB', '${fmt(e.max50, 0)} dB', '${fmt(z.zMin, 1)} Ω', '${fmt(z.volumen, 0)} L'].indexed) _zelle(t(x), breiten[k]),
                              SizedBox(width: 90, child: Align(alignment: Alignment.centerRight, child: Knopf('Öffnen', klein: true, name: '${d['name']} öffnen', onTap: () => a.waehle(d['id'])))),
                            ]),
                          ));
                        }(),
                    ]),
                  );
                }),
              ],
            ),
          ]),
        ),
      ),
      const _Fuss(),
    ]);
  }
}

// ---- Treiber
typedef _T = ({TreiberEintrag e, double fs, double qts, double vas});

class _Treiberseite extends StatefulWidget {
  final App a;
  const _Treiberseite(this.a);
  @override
  State<_Treiberseite> createState() => _TreiberseiteState();
}

class _TreiberseiteState extends State<_Treiberseite> {
  late final _suche = TextEditingController(text: widget.a.suche);

  /// Beim Oeffnen steht der gewaehlte Treiber sichtbar in der Liste.
  late final _rolle = ScrollController(initialScrollOffset: ((_liste(widget.a).indexWhere((t) => t.e.id == widget.a.treiberwahl) - 4) * 40.0).clamp(0, double.infinity));
  @override
  void dispose() {
    _suche.dispose();
    _rolle.dispose();
    super.dispose();
  }

  static const _spalten = [('m', 'Treiber'), ('zoll', 'Zoll'), ('fs', 'Fs Hz'), ('qts', 'Qts'), ('vas', 'Vas L'), ('bl', 'Bl Tm'), ('xmax', 'Xmax mm'), ('pe', 'Pe W')];

  /// Uebliche Groessen; ein Treiber gehoert zur naechsten.
  static const _groessen = <double>[0, 8, 10, 12, 15, 18, 21];
  static bool _passt(double zoll, double wahl) => wahl == 0 || (wahl == 8 ? zoll < 9 : zoll >= wahl - 1 && zoll < wahl + 1);

  List<_T> _liste(App a) {
    final c = a.luft['c'] as num, rho = a.luft['rho'] as num, worte = a.suche.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final (k, auf) = a.sortierung;
    final l = <_T>[
      for (final t in a.treiber)
        if (_passt(t.zoll, a.zoll) && worte.every('${t.hersteller} ${t.name}'.toLowerCase().contains))
          () {
            final x = thieleSmall(t.drv, c: c.toDouble(), rho: rho.toDouble());
            return (e: t, fs: x.fs, qts: x.qts, vas: x.vas);
          }(),
    ];
    Comparable<dynamic> w(_T t) => switch (k) { 'm' => t.e.name.toLowerCase(), 'zoll' => t.e.zoll, 'fs' => t.fs, 'qts' => t.qts, 'vas' => t.vas, _ => t.e.w(k) };
    l.sort((x, y) {
      final v = w(x).compareTo(w(y)) * (auf ? 1 : -1);
      return v != 0 ? v : x.e.name.compareTo(y.e.name);
    });
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, s = schmal(context), l = _liste(a), wahl = a.treiber.firstWhere((t) => t.id == a.treiberwahl, orElse: () => a.treiber.first);
    final (k, auf) = a.sortierung;
    if (_suche.text != a.suche) _suche.text = a.suche;
    final g = schrift(s ? 13 : 14);
    Widget reihe(List<Widget> z) => Padding(padding: EdgeInsets.symmetric(horizontal: s ? 10 : 14), child: Row(children: [for (final (i, w) in z.indexed) Expanded(flex: i == 0 ? (s ? 36 : 34) : i == 6 ? 13 : 10, child: Align(alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight, child: w))]));
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Padding(
          padding: EdgeInsets.all(s ? 12 : 16),
          child: Container(
            decoration: BoxDecoration(color: F.karte, borderRadius: rund(8)),
            foregroundDecoration: BoxDecoration(border: Border.all(color: F.linie), borderRadius: rund(8)),
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: F.kopf, border: Border(bottom: BorderSide(color: F.linie))),
                child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  SizedBox(width: 220, child: Textzeile(_suche, name: 'Treiber suchen', leertext: 'Treiber oder Hersteller', onChanged: (t) => a.stelle(() => a.suche = t))),
                  Segment<double>([for (final z in _groessen) (z, z == 0 ? 'Alle' : z == 8 ? 'bis 8″' : '${fmt(z, 0)}″')], a.zoll, (z) => a.stelle(() => a.zoll = z)),
                ]),
              ),
              SizedBox(
                height: 38,
                child: reihe([
                  for (final (id, n) in _spalten)
                    Taste(
                      name: '$n, sortieren${id == k ? auf ? ', aufsteigend' : ', absteigend' : ''}',
                      onTap: () => a.stelle(() => a.sortierung = (id, id == k ? !auf : true)),
                      bau: (_, ueber) => Padding(padding: EdgeInsets.symmetric(vertical: s ? 4 : 8), child: Text('${s ? n.replaceFirst(' ', '\n') : n}${id == k ? auf ? ' ↑' : ' ↓' : ''}', textAlign: id == 'm' ? TextAlign.left : TextAlign.right, style: schrift(s ? 12 : 12.5, ueber || id == k ? F.t1 : F.t2, mittel, 1.2))),
                    ),
                ]),
              ),
              Container(height: 1, color: F.linie),
              Expanded(
                child: l.isEmpty
                    ? const Padding(padding: EdgeInsets.all(14), child: Hinweis('Kein Treiber gefunden. Ändere die Suche oder leg einen eigenen an.'))
                    : Scrollbar(
                        controller: _rolle,
                        child: ListView.builder(
                          controller: _rolle,
                          itemExtent: 40,
                          itemCount: l.length,
                          itemBuilder: (_, i) {
                            final t = l[i], an = t.e.id == wahl.id;
                            return Taste(
                              name: '${t.e.name} ${t.e.eigen ? 'eigener' : t.e.hersteller}, ${fmt(t.e.zoll, 0)} Zoll',
                              gewaehlt: an,
                              radius: 0,
                              onTap: () => a.stelle(() => a.treiberwahl = t.e.id),
                              bau: (_, ueber) => Container(
                                decoration: BoxDecoration(color: an ? F.ton : ueber ? F.feld : null, border: Border(left: BorderSide(color: an ? F.blau : Colors.transparent, width: 3), bottom: const BorderSide(color: F.zart))),
                                child: reihe([
                                  Text.rich(TextSpan(text: t.e.name, children: [TextSpan(text: '  ${t.e.eigen ? 'eigener' : t.e.hersteller}', style: schrift(12.5, F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: g.copyWith(fontWeight: fett)),
                                  for (final x in [knapp(t.e.zoll), fmt(t.fs, 0), fmt(t.qts, 2), fmt(t.vas, t.vas < 10 ? 1 : 0), fmt(t.e.w('bl'), 1), fmt(t.e.w('xmax'), 1), fmt(t.e.w('pe'), 0)]) Text(x, maxLines: 1, style: g),
                                ]),
                              ),
                            );
                          },
                        ),
                      ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: const BoxDecoration(color: F.kopf, border: Border(top: BorderSide(color: F.linie))),
                child: Text('${l.length} von ${a.treiber.length} Treibern. Fs, Qts und Vas sind aus den Grundwerten gerechnet.', style: schrift(12.5, F.t3)),
              ),
            ]),
          ),
        ),
      ),
      SizedBox(width: s ? 288 : 340, child: SingleChildScrollView(primary: false, padding: EdgeInsets.fromLTRB(0, s ? 12 : 16, s ? 12 : 16, 16), child: _Datenblatt(a, wahl))),
    ]);
  }
}

class _Datenblatt extends StatelessWidget {
  final App a;
  final TreiberEintrag t;
  const _Datenblatt(this.a, this.t);
  @override
  Widget build(BuildContext context) {
    final x = thieleSmall(t.drv, c: (a.luft['c'] as num).toDouble(), rho: (a.luft['rho'] as num).toDouble());
    Widget wert(String n, String v, [String e = '']) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(color: F.tief, border: Border.all(color: F.linie), borderRadius: rund(6)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(n, style: schrift(13, F.t2)),
            const SizedBox(width: 6),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text.rich(TextSpan(text: v, children: [if (e.isNotEmpty) TextSpan(text: ' $e', style: schrift(12, F.t2))]), maxLines: 1, style: schrift(13, F.t1, fett)))),
          ]),
        );
    Widget titel(String s) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(s, style: schrift(12.5, F.t2, fett)));
    return Kasten(
      kopfRand: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      kopf: Treiberkopf(t.name, '${t.eigen ? 'Eigener Treiber' : t.hersteller}, ${knapp(t.zoll)} Zoll${t.ohm == null ? '' : ', ${knapp(t.ohm!)} Ω'}'),
      kinder: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final h in t.hinweise)
              Padding(padding: const EdgeInsets.only(top: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Zeichen('warn', farbe: F.gelb, groesse: 16), const SizedBox(width: 8), Expanded(child: Text(h, style: schrift(13, F.gelb)))])),
            titel(t.eigen ? 'Eigene Angaben' : 'Datenblatt'),
            Raster([
              wert('Re', fmt(t.w('re'), 2), 'Ω'), wert('Le', fmt(t.w('le'), 2), 'mH'), wert('Bl', fmt(t.w('bl'), 1), 'Tm'), wert('Sd', fmt(t.w('sd'), 0), 'cm²'), wert('Xmax', fmt(t.w('xmax'), 1), 'mm'), wert('Pe', fmt(t.w('pe'), 0), 'W'), //
            ], spalten: 2, abstand: 6, zeilen: 6),
            titel(t.eigen ? 'Weitere Werte' : 'Gerechnet'),
            Raster([
              wert('Mmd', fmt(t.w('mmd'), 1), 'g'), wert('Cms', fmt(t.w('cms'), 3), 'mm/N'), wert('Rms', fmt(t.w('rms'), 1), 'kg/s'), wert('Fs', fmt(x.fs, 0), 'Hz'), //
              wert('Qms', fmt(x.qms, 1)), wert('Qes', fmt(x.qes, 2)), wert('Qts', fmt(x.qts, 2)), wert('Vas', fmt(x.vas, x.vas < 10 ? 1 : 0), 'L'),
            ], spalten: 2, abstand: 6, zeilen: 6),
            if (t.quelle.isNotEmpty) Hinweis('Quelle: ${t.quelle}', rand: const EdgeInsets.only(top: 12)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(color: F.kopf, border: Border(top: BorderSide(color: F.linie))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            a.leer ? Knopf('Neuer Entwurf damit', symbol: 'plus', art: Art.haupt, onTap: () => zeigeDialog(context, const NeuDialog())) : Knopf('Verwenden in „${a.entwurf['name']}“', art: Art.haupt, onTap: () => a.setzeTreiber(t)),
            const SizedBox(height: 8),
            if (t.eigen) ...[
              Knopf('Bearbeiten', onTap: () => zeigeDialog(context, EigenerTreiberDialog(t, bearbeite: true))),
              const SizedBox(height: 8),
              Knopf('Löschen', art: Art.schlecht, onTap: () => zeigeDialog(context, FrageDialog('„${t.name}“ löschen?', 'Entwürfe mit diesem Treiber behalten seine Werte.', 'Löschen', () {
                    a.stelle(() {
                      a.eigeneTreiber.removeWhere((j) => j['name'] == t.name);
                      a.treiberwahl = a.treiber.first.id;
                    });
                    a.sage('Eigener Treiber gelöscht');
                  }))),
            ] else
              Knopf('Als eigenen kopieren', symbol: 'copy', onTap: () => zeigeDialog(context, EigenerTreiberDialog(TreiberEintrag('${t.name} (eigener)', '', t.zoll, null, t.drv)))),
          ]),
        ),
      ],
    );
  }
}

// ---- Einstellungen
class _Einstellungen extends StatelessWidget {
  final App a;
  const _Einstellungen(this.a);
  @override
  Widget build(BuildContext context) {
    Widget luft(String kurz, String name, String k, String einheit, int nk, double lo, double hi) =>
        Zeile(name, Zahlenfeld((a.luft[k] as num).toDouble(), einheit, name: name, nachkomma: nk, breite: 130, onWert: (v) {
          if (v < lo || v > hi) return '$name geht von ${knapp(lo)} bis ${knapp(hi)}.';
          a.stelle(() => a.luft = {...a.luft, k: glatt(v)});
          return null;
        }), kurz: kurz);
    Widget text(String s) => Hinweis(s, rand: const EdgeInsets.only(top: 8));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Karte('Luft', [
              const Hinweis('Gilt für neue Entwürfe. Jeder Entwurf hat eigene Luftwerte unter „Alle Werte“, Luft.', rand: EdgeInsets.only(top: 12)),
              luft('c', 'Schallgeschwindigkeit', 'c', 'm/s', 1, 300, 400),
              luft('ρ', 'Luftdichte', 'rho', 'kg/m³', 3, .8, 1.6),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Knopf('Wie Hornresp (344 m/s)', onTap: () {
                  a.stelle(() => a.luft = {'c': 344, 'rho': 1.205});
                  a.sage('Luftwerte wie in Hornresp gesetzt');
                }),
                Knopf('Auf alle Entwürfe anwenden', onTap: a.luftAufAlle),
              ]),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte('Über den Rechenkern', [
              const SizedBox(height: 12),
              Text('Die App rechnet mit einem 1D-Netzwerk aus Kanälen, Kammern, Port und Treiber. Alles läuft auf diesem Rechner, es werden keine Daten verschickt.', style: schrift()),
              text('Gegen 42 gespeicherte Hornresp-Ergebnisse geprüft (beides simuliert): Hörner, geschlossene Box, Bassreflex und Passivmembran weichen höchstens 0,05 dB ab, Bandpässe und Dämmstoff im Horn höchstens 0,1 dB. Beim 6. Ordnung in Reihe und 8. Ordnung parallel sind es an einer schmalen Stelle über 490 Hz bis 0,35 dB. Sonderform A ist nicht gegen Hornresp geprüft, bei Sonderform C und Doppelkammer-Reflex nur die Impedanz.'),
              text('Mehrere Ports, die vereinfachte Paraflex, Traktrix, OS-Waveguide und die Linkwitz-Transformation sind nicht gegen Hornresp geprüft. Dämmstoff in Kammern ist geschätzt, die Dämmschicht an der Rückwand kann oberhalb von 100 Hz deutlich abweichen. Abstrahlung, Klirr, Kompression und Raum sind Richtwerte. Das AKABAK-Skript ist noch nicht in AKABAK selbst geöffnet.'),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte('Treiberdatenbank', [
              const SizedBox(height: 12),
              Text('${a.datenbank.length} Treiber mit technischen Werten aus den Datenblättern der Hersteller. Die Quelle steht bei jedem Treiber.', style: schrift()),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte('Zurücksetzen', [
              const Hinweis('Setzt alle Entwürfe und eigenen Treiber auf den Anfang zurück.', rand: EdgeInsets.symmetric(vertical: 12)),
              Align(alignment: Alignment.centerLeft, child: Knopf('Alles zurücksetzen', art: Art.schlecht, onTap: () => zeigeDialog(context, FrageDialog('Alles zurücksetzen?', 'Alle Entwürfe, eigenen Treiber und Messungen in der App gehen verloren.', 'Zurücksetzen', a.allesZuruecksetzen)))),
              const SizedBox(height: 14),
            ]),
          ]),
        ),
      ),
    );
  }
}
