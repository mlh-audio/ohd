/// Fenster der App: Kopfleiste mit Name und Logo, Seitenleiste und die vier Seiten.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show HardwareKeyboard, KeyDownEvent, LengthLimitingTextInputFormatter, LogicalKeyboardKey;
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'diagramm.dart';
import 'dialoge.dart';
import 'eingaben.dart';
import 'feedback.dart';
import 'modell.dart';
import 'treibersuche.dart';
import 'treibervergleich.dart';
import 'updatedialog.dart';
import 'vorgaben.dart';
import 'werkzeuge.dart';
import 'zustand.dart';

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
          Expanded(child: Text('Open Horn Designer', overflow: TextOverflow.ellipsis, style: schrift(17, F.t1, fett, 1.3).copyWith(letterSpacing: -.17))),
          if (App.von(context).update case final r?) ...[UpdateKnopf(r), const SizedBox(width: 12)],
          Text(tr('Version {0}, Vorschau', [version]), style: schrift(12, F.t3)),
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
          Menuepunkt(tr('Umbenennen'), onTap: () {
            zu();
            a.waehle(id);
            zeigeDialog(aussen, const UmbenennenDialog());
          }),
          Menuepunkt(tr('Duplizieren'), onTap: () {
            zu();
            a.waehle(id);
            a.dupliziere();
          }),
          Menuepunkt(tr('Löschen'), farbe: F.rot, onTap: () {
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

/// Entwurf in der Seitenleiste. Ein Klick waehlt ihn aus, beim ausgewaehlten oeffnet ein Klick auf den Namen das Eingabefeld.
class _Entwurfszeile extends StatefulWidget {
  final App a;
  final Json d;
  const _Entwurfszeile(this.a, this.d, {super.key});
  @override
  State<_Entwurfszeile> createState() => _EntwurfszeileState();
}

class _EntwurfszeileState extends State<_Entwurfszeile> {
  final _t = TextEditingController();
  final _f = FocusNode();
  bool _offen = false, _amNamen = false;

  @override
  void initState() {
    super.initState();
    _f.onKeyEvent = (_, e) {
      if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
      setState(() => _offen = false);
      return KeyEventResult.handled;
    };
    _f.addListener(() {
      if (!_f.hasFocus) _fertig();
    });
  }

  @override
  void dispose() {
    _t.dispose();
    _f.dispose();
    super.dispose();
  }

  void _oeffne() {
    final n = '${widget.d['name']}';
    _t.value = TextEditingValue(text: n, selection: TextSelection(baseOffset: 0, extentOffset: n.length));
    setState(() => _offen = true);
    _f.requestFocus();
  }

  /// Leer oder unveraendert: Der alte Name bleibt.
  void _fertig() {
    if (!_offen || !mounted) return;
    setState(() => _offen = false);
    final n = _t.text.trim();
    if (n.isNotEmpty && n != widget.d['name'] && widget.a.aktuell == widget.d['id']) widget.a.versuche(App.umbenannt(n), (d) => d['name'] = n);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, d = widget.d, an = a.seite == 'design' && d['id'] == a.aktuell;
    Widget zeile(bool ueber, Widget name) => Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: an ? Color.alphaBlend(F.ton, F.basis) : ueber ? F.feld : F.karte, borderRadius: rund(6), border: Border.all(color: an ? F.blau : F.linie)),
          child: Row(children: [
            FormBild(d['type'], breite: 34, farbe: F.t2),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                name,
                Text(formName(d['type']), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3, FontWeight.w400, 1.25)),
              ]),
            ),
          ]),
        );
    final stil = schrift(14, F.t1, FontWeight.w400, 1.3);
    if (_offen) {
      // Ohne Taste darum, sonst schluckt sie Leertaste und Enter
      return zeile(
        false,
        Semantics(
          label: tr('Name'),
          child: Container(
            decoration: const BoxDecoration(color: F.tief, border: Border(bottom: BorderSide(color: F.blau))),
            child: TextField(
              controller: _t,
              focusNode: _f,
              maxLines: 1,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              style: stil,
              cursorHeight: 16,
              decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
              onEditingComplete: _fertig,
              onTapOutside: (_) => _fertig(),
            ),
          ),
        ),
      );
    }
    final text = Text('${d['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: an && _amNamen ? stil.copyWith(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted) : stil);
    return _Entwurfsmenue(a, d, (klick) => Taste(
          onTap: klick(() => a.waehle(d['id'])),
          gewaehlt: an,
          bau: (_, ueber) => zeile(
            ueber,
            !an
                ? text
                : Tooltip(
                    message: tr('Klicken zum Umbenennen'),
                    waitDuration: const Duration(milliseconds: 600),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.text,
                      onEnter: (_) => setState(() => _amNamen = true),
                      onExit: (_) => setState(() => _amNamen = false),
                      child: GestureDetector(onTap: klick(_oeffne), child: text),
                    ),
                  ),
          ),
        ));
  }
}

class _Seitenleiste extends StatelessWidget {
  final App a;
  const _Seitenleiste(this.a);
  Widget _punkt(BuildContext c, String k, String symbol, String text, {VoidCallback? onTap}) {
    final s = schmal(c), an = a.seite == k, bild = Zeichen(symbol, farbe: an ? F.blau : F.t1), t = Text(text, overflow: TextOverflow.ellipsis, style: schrift(s ? 12 : 14, F.t1, FontWeight.w400, 1.3));
    return Taste(
      onTap: onTap ?? () => k == 'drv' ? oeffneTreiberseite(a) : a.stelle(() => a.seite = k),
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
        _punkt(context, 'design', 'design', tr('Entwurf')),
        const SizedBox(height: 4),
        _punkt(context, 'cmp', 'cmp', tr('Vergleich')),
        const SizedBox(height: 4),
        _punkt(context, 'drv', 'drv', tr('Treiber|Mehrzahl')),
        if (s) const Spacer() else ...[
          const SizedBox(height: 14),
          Container(height: 1, color: F.linie),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 0, 8),
            child: Row(children: [Expanded(child: Text(tr('Entwürfe'), style: schrift(13, F.t1, fett))), Knopf(tr('Neu'), symbol: 'plus', klein: true, name: tr('Neuer Entwurf'), onTap: () => zeigeDialog(context, const NeuDialog()))]),
          ),
          Expanded(
            child: a.leer ? Hinweis(tr('Noch keine Entwürfe.'), rand: EdgeInsets.fromLTRB(2, 4, 0, 0)) : ListView.separated(
              itemCount: a.entwuerfe.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final d = a.entwuerfe[i];
                return _Entwurfszeile(a, d, key: ValueKey(d['id']));
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        _punkt(context, 'feedback', 'feedback', tr('Feedback'), onTap: () => zeigeDialog(context, const FeedbackDialog())),
        const SizedBox(height: 4),
        _punkt(context, 'set', 'set', tr('Einstellungen')),
      ]),
    );
  }
}

Map<String, (String, String)> get _titel => {
  'design': (tr('Entwurf'), tr('Noch kein Entwurf angelegt')),
  'cmp': (tr('Vergleich'), tr('Entwürfe übereinanderlegen')),
  'drv': (tr('Treiber|Mehrzahl'), tr('Auswählen, prüfen, eigene anlegen')),
  'set': (tr('Einstellungen'), tr('Vorgaben für neue Entwürfe')),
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
        Werkzeugknopf(tr('Rückgängig'), 'undo', onTap: a.kannZurueck ? a.zurueck : null),
        const SizedBox(width: 14),
        Werkzeugknopf(tr('Öffnen'), 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
      ],
      if (a.seite == 'drv') ...[
        Knopf(tr('Passende Treiber finden'), symbol: 'opt', art: Art.haupt, onTap: () => zeigeDialog(context, const TreibersucheDialog())),
        const SizedBox(width: 8),
        Knopf(tr('Eigener Treiber'), symbol: 'plus', onTap: () => zeigeDialog(context, EigenerTreiberDialog(TreiberEintrag(tr('Mein Treiber'), '', 12, null, {'re': 5.5, 'le': 1, 'bl': 18, 'mmd': 70, 'cms': .15, 'rms': 4, 'sd': 530, 'xmax': 8, 'pe': 400})))),
      ],
      if (a.seite == 'cmp')
        Builder(
          builder: (c) => Knopf(tr('Hinzufügen'), symbol: 'plus', art: Art.haupt, onTap: () => zeigeMenue(c, (zu) => [
                for (final d in a.entwuerfe)
                  if (!a.vergleich.contains(d['id']))
                    Menuepunkt(tr('Einblenden: {0}', [d['name']]), onTap: () {
                      zu();
                      a.stelle(() => a.vergleich.add(d['id']));
                    }),
                Menuepunkt(tr('Neuer Entwurf'), onTap: () {
                  zu();
                  zeigeDialog(context, const NeuDialog());
                }),
                if (!a.leer) Menuepunkt(tr('Kopie von „{0}“', [a.entwurf['name']]), onTap: () {
                  zu();
                  a.dupliziere();
                }),
                Menuepunkt(tr('Aus Datei (Hornresp oder Projekt)'), onTap: () {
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
              name: tr('Entwurf {0}, wechseln', [d['name']]),
              radius: 7,
              onTap: () => zeigeMenue(c, (zu) => [
                    for (final x in a.entwuerfe)
                      Menuepunkt('${x['name']}', gewaehlt: x['id'] == d['id'], autofokus: x['id'] == d['id'], onTap: () {
                        zu();
                        a.waehle(x['id']);
                      }),
                    Menuepunkt(tr('Neuer Entwurf'), symbol: 'plus', onTap: () {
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
                      Text(formName(d['type']), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3, FontWeight.w400, 1.3)),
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
      Werkzeugknopf(tr('Rückgängig'), 'undo', onTap: a.kannZurueck ? a.zurueck : null),
      const SizedBox(width: 6),
      Werkzeugknopf(tr('Wiederholen'), 'redo', onTap: a.kannVor ? a.vor : null),
      gap,
      Builder(
        builder: (c) => Werkzeugknopf(h.isEmpty ? tr('Alles gut') : h.length > 1 ? tr('{0} Hinweise', [h.length]) : tr('1 Hinweis'), h.isEmpty ? 'ok' : 'warn',
            farbe: h.isEmpty ? F.gruen : F.gelb, onTap: () => zeigeMenue(c, (_) => h.isEmpty ? [Menuetext(tr('Impedanz, Hub und Port liegen im üblichen Bereich.'), titel: tr('Keine Auffälligkeiten'))] : [for (final (t, x) in h) Menuetext(x, titel: t)])),
      ),
      gap,
      Builder(builder: (c) => Werkzeugknopf(tr('Werkzeuge'), 'opt', onTap: () => zeigeMenue(c, (zu) => werkzeugmenue(context, a, zu)))),
      gap,
      Werkzeugknopf(tr('Öffnen'), 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
      const SizedBox(width: 6),
      Werkzeugknopf(tr('Exportieren'), 'exp', onTap: () => zeigeDialog(context, const ExportDialog())),
      gap,
      Builder(
        builder: (c) => Werkzeugknopf(tr('Mehr'), 'dots', onTap: () => zeigeMenue(c, (zu) => [
              Menuepunkt(tr('Umbenennen'), onTap: () {
                zu();
                zeigeDialog(context, const UmbenennenDialog());
              }),
              Menuepunkt(tr('Duplizieren'), onTap: () {
                zu();
                a.dupliziere();
              }),
              Menuepunkt(tr('Auf Anfang zurück'), onTap: () {
                zu();
                a.holeStand(0);
                a.sage(tr('Auf Anfang zurückgesetzt. Wiederholen holt die Änderungen zurück.'));
              }),
              Menuepunkt(tr('Löschen'), farbe: F.rot, onTap: () {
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
          Text(tr('Gerechnet (1D), nicht gemessen'), style: schrift(12, F.t3)),
          if (gespeichert) ValueListenableBuilder(valueListenable: App.lese(context).speicherFehler, builder: (_, f, _) => Text(f ? tr('Speichern hat nicht geklappt. Bitte exportieren.') : tr('Automatisch gespeichert'), style: schrift(12, f ? F.gelb : F.t3))),
        ]),
      );
}

// ---- Diagramm-Knoepfe
Widget _bereichknopf(App a) => Builder(
      builder: (c) => Knopf(bereichText(a.bereich), pfeil: true, name: tr('Frequenzbereich {0}, ändern', [bereichText(a.bereich, tr(' bis '))]), onTap: () => zeigeMenue(c, (zu) => [
            for (var i = 0; i < bereiche.length; i++)
              Menuepunkt(bereichText(i, tr(' bis ')), gewaehlt: i == a.bereich, autofokus: i == a.bereich, onTap: () {
                zu();
                a.stelle(() => a.bereich = i);
              }),
          ])),
    );

Widget _glaettknopf(App a, {bool klein = false}) => Builder(
      builder: (c) => Knopf(tr('Glättung: {0}', [a.glaettung > 0 ? '1/${a.glaettung}' : tr('aus')]), symbol: 'wave', pfeil: true, klein: klein, an: a.glaettung > 0, onTap: () => zeigeMenue(c, (zu) => [
            for (final (n, t) in [(0, tr('Keine Glättung')), (12, tr('1/12 Oktave')), (6, tr('1/6 Oktave'))])
              Menuepunkt(t, gewaehlt: n == a.glaettung, autofokus: n == a.glaettung, onTap: () {
                zu();
                a.stelle(() => a.glaettung = n);
              }),
            Menuetext(tr('Mittelt den Pegel nur in der Anzeige. Kennwerte und Export bleiben ungeglättet.')),
          ], breite: 280)),
    );

/// Knopf "Mehr" mit allen weiteren Diagrammen nach Gruppen.
/// [alle] nimmt die vier Hauptdiagramme mit in die Liste, fuer Stellen ohne eigene Knoepfe dafuer.
Widget _ansichtknopf(App a, String wahl, ValueChanged<String> setze, bool Function(String) gibt, {bool alle = false}) {
  final mehr = alle || !hauptansichten.contains(wahl), gruppen = [for (final (g, l) in [if (alle) ('Die wichtigsten', hauptansichten), ...ansichtGruppen]) if (l.any(gibt)) (g, l.where(gibt).toList())];
  return Builder(
    builder: (c) => Knopf(mehr ? ansichten[wahl]!.name : tr('Mehr'), pfeil: true, klein: alle, an: mehr && !alle, name: mehr ? tr('Diagramm {0}, ändern', [ansichten[wahl]!.name]) : tr('Weitere Diagramme'), onTap: () => zeigeMenue(c, (zu) => [
          Raster([
            for (final (g, l) in gruppen)
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 4), child: Text(tr(g), style: schrift(12, F.t2, fett))),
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

Widget _diagrammfeld(Widget bild, {bool unten = true}) => Container(decoration: BoxDecoration(color: F.tief, border: Border(top: const BorderSide(color: F.linie), bottom: unten ? const BorderSide(color: F.linie) : BorderSide.none)), child: bild);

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
                    Text(tr('Kein Entwurf vorhanden'), textAlign: TextAlign.center, style: schrift(17, F.t1, fett, 1.3)),
                    const SizedBox(height: 6),
                    Text(tr('Leg einen neuen Entwurf an oder öffne eine Datei aus Hornresp oder einem Projekt.'), textAlign: TextAlign.center, style: schrift(14, F.t2)),
                    const SizedBox(height: 18),
                    Knopf(tr('Neuer Entwurf'), symbol: 'plus', art: Art.haupt, onTap: () => zeigeDialog(context, const NeuDialog())),
                    const SizedBox(height: 8),
                    Knopf(tr('Datei öffnen'), symbol: 'open', onTap: () => zeigeDialog(context, const OeffnenDialog())),
                    if (a.papierkorb.lastOrNull case final g?) ...[
                      const SizedBox(height: 8),
                      Knopf(tr('„{0}“ zurückholen', [g.entwurf['name']]), symbol: 'undo', onTap: a.holeGeloeschten),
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
class _Entwurf extends StatefulWidget {
  final App a;
  const _Entwurf(this.a);
  @override
  State<_Entwurf> createState() => _EntwurfState();
}

class _EntwurfState extends State<_Entwurf> {
  final _spalte = GlobalKey();

  /// Alle Felder der Spalte mit Ueberschrift, in ihrer Reihenfolge.
  List<(String, BuildContext)> _karten() {
    final o = <(String, BuildContext)>[];
    void such(Element e) => e.widget is Karte ? o.add(((e.widget as Karte).titel, e)) : e.visitChildElements(such);
    _spalte.currentContext?.visitChildElements(such);
    return o;
  }

  Widget _springen() => Builder(
        builder: (c) => Knopf(tr('Springen zu'), pfeil: true, klein: true, onTap: () {
          final karten = _karten();
          zeigeMenue(c, (zu) => [
                for (final (t, k) in karten)
                  Menuepunkt(t, onTap: () {
                    zu();
                    if (k.mounted) Scrollable.ensureVisible(k, duration: const Duration(milliseconds: 200));
                  }),
              ]);
        }),
      );

  @override
  Widget build(BuildContext context) {
    final a = widget.a, s = schmal(context), d = a.entwurf, lang = a.reiter == 'all' || a.reiter == 'filter';
    final spalte = switch (a.reiter) { 'all' => const AlleWerte(), 'filter' => const FilterSpalte(), 'verlauf' => _Verlaufskarte(a), _ => const ReglerSpalte() };
    return Column(children: [
      _Formenleiste(a),
      Expanded(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: s ? 312 : 360,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Steht fest, nur die Felder darunter rollen
              Padding(
                padding: EdgeInsets.fromLTRB(s ? 12 : 16, 14, 10, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Segment([('slider', tr('Regler')), ('all', tr('Alle Werte')), ('filter', filterAn(d) ? tr('Filter (an)') : tr('Filter')), ('verlauf', tr('Verlauf'))], a.reiter, (k) => a.stelle(() => a.reiter = k), gleichBreit: true),
                  if (lang) ...[const SizedBox(height: 8), _springen()],
                ]),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: PageStorageKey('eingabe-${a.reiter}-${d['type']}'),
                  primary: false,
                  padding: EdgeInsets.fromLTRB(s ? 12 : 16, 0, 10, 16),
                  child: KeyedSubtree(key: ValueKey('${d['id']}-${a.reiter}'), child: KeyedSubtree(key: _spalte, child: spalte)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(4, 14, s ? 10 : 14, 12),
              child: LayoutBuilder(builder: (_, g) {
                final werte = _Kennzahlen(a), mindestens = a.zweite.isEmpty ? 280.0 : 370.0, rest = g.maxHeight - werte.hoehe(g.maxWidth) - 10;
                // Diagramm und Kennzahlen teilen sich den Platz. Nur in sehr niedrigen Fenstern wird gerollt.
                if (rest >= mindestens) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: _Diagrammkarte(a)), const SizedBox(height: 10), werte]);
                return SingleChildScrollView(
                  primary: false,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SizedBox(height: mindestens, child: _Diagrammkarte(a)), const SizedBox(height: 10), werte]),
                );
              }),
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
          Expanded(flex: 40 + formName(k).length * 4, child: feld(FormBild(k, farbe: f(k == t)), formName(k), k == t, () => a.wechsleTyp(k))),
          SizedBox(width: s ? 6 : 8),
        ],
        Expanded(
          flex: 76,
          child: feld(extra ? FormBild(t) : const WeitereBild(farbe: F.t2), extra ? formName(t).replaceFirst('${formName('bp')} ', 'BP ') : tr('Weitere'), extra, () => zeigeDialog(context, const BauformDialog()), pfeil: true, name: extra ? tr('Bauform {0}, weitere Bauformen', [formName(t)]) : tr('Weitere Bauformen')),
        ),
      ]),
    );
  }
}

String _bedingung(Json d, String v) {
  final e = d['env'] as Json, u = '${fmt(e['u'], 2)} V', t = d['type'];
  final raum = switch (zahl(e, 'ang')) { 4 => tr('freier Raum'), 2 => tr('Halbraum'), 1 => tr('Viertelraum'), .5 => tr('Achtelraum'), final x => tr('Raumwinkel {0} π', [fmt(x, 1)]) };
  final kolben = tr('Wie ein flacher runder Kolben von der Größe der Mündung.');
  final s = switch (v) {
    'max' => tr('Lautester Pegel in 1 m, bevor Hub, Wärme oder Endstufe ({0} V) begrenzt.', [fmt(e['umax'], 0)]),
    'v' => tr('Spitzenwert in Port oder Mündung beim Maximalpegel. Die Linien sind Richtwerte.'),
    'x' => tr('Spitzenhub in eine Richtung bei {0}.', [u]),
    'vm' => tr('Effektivwert bei {0}.', [u]),
    'druck' => tr('Effektivwert direkt vor und hinter der Membran bei {0}.', [u]),
    'zak' => const {'horn', 'closed', 'br', 'pm'}.contains(t) ? tr('Was die Membran oder der Horn-Hals an Luftlast sieht.') : tr('Luftlast an der Vorderseite der Membran, mit allem, was dort angeschlossen ist.'),
    'eta' => tr('Abgestrahlte Leistung geteilt durch aufgenommene.'),
    'pel' => tr('Wirkleistung bei {0}.', [u]),
    'i' => tr('Bei {0}.', [u]),
    'filt' => tr('Aktive Filter, Weiche und Kabel zusammen.'),
    'gd' => tr('Laufzeit aus allen Öffnungen. Hörbar ist nur der Anstieg zum Bass hin.'),
    'ph' => tr('Schalldruck in 1 m, ohne den Weg durch die Luft.'),
    'ax' => tr('Bei {0} in 1 m, mit Bündelung nach vorn.', [u]),
    'bw' || 'di' || 'pol' => kolben,
    'k2' => tr('Richtwert beim Maximalpegel, nur die Luft im Horn.'),
    'komp' => tr('Verlust durch die heiße Schwingspule bei vollem Pegel.'),
    'imp' => tr('Bis 2 kHz gerechnet, ohne den Weg durch die Luft.'),
    'hall' => tr('Wie schnell jede Frequenz ausklingt, jede auf 0 dB gesetzt.'),
    _ => tr('Bei {0} in 1 m Abstand, {1}.', [u, raum]),
  };
  return s + (v == 'pol' ? '' : (filterAn(d) ? tr(' Mit Filter.') : '') + (zahl(e, 'boxen') > 1 ? tr(' {0} Boxen.', [fmt(e['boxen'], 0)]) : ''));
}

class _Diagrammkarte extends StatefulWidget {
  final App a;
  const _Diagrammkarte(this.a);
  @override
  State<_Diagrammkarte> createState() => _DiagrammkarteState();
}

class _DiagrammkarteState extends State<_Diagrammkarte> {
  /// Beide Diagramme haben dieselbe Frequenzachse, der Zeiger steht in beiden.
  final _zeiger = ValueNotifier<Offset?>(null);
  App get a => widget.a;
  @override
  void dispose() {
    _zeiger.dispose();
    super.dispose();
  }

  /// Bis zu vier fruehere Staende derselben Bauform mit anderen Kurven.
  List<Json> _fruehere() {
    final d = a.entwurf, v = a.verlauf, gesehen = {rechenschluessel(d)}, o = <Json>[];
    for (var i = v.stelle - 1; i >= 0 && o.length < 4; i--) {
      final g = auffuellen(jsonDecode(v.liste[i].stand));
      if (g['type'] == d['type'] && gesehen.add(rechenschluessel(g))) o.add(g);
    }
    return o;
  }

  Widget _bild(String v) {
    final d = a.entwurf, r = bereiche[a.bereich], q = a.rechner;
    if (v == 'imp') return Zeitbild(q.impuls(d));
    if (v == 'pol') return Farbkarte(q.richtWert(d, r), bereich: r, y0: -90, y1: 90, teil: 45, tiefe: 30, kopf: tr('Winkel in Grad'), einheit: '°');
    if (v == 'hall') return Farbkarte(q.nachhallWert(d, r), bereich: r, y0: -20, y1: q.nachhall(d, r).bisMs.clamp(30, 200), teil: 50, tiefe: 40, kopf: tr('Zeit in ms'), einheit: 'ms');
    final l = q.linien(d, r, v);
    if (l.isEmpty) return Padding(padding: EdgeInsets.all(20), child: Hinweis(tr('Diesen Klirr gibt es nur bei Bauformen mit Horn oder Kanal. Er entsteht, wenn sich die Luft im engen Hals stark verdichtet.')));
    if (mehrlinig.contains(v)) {
      return Kurvenbild([
        for (final (i, (_, p)) in l.indexed) Linie(_glatt(a, v, p), kurvenFarben[(i + 1) % 8]),
        if (v == 'out' && l.length > 1) Linie(_glatt(a, v, q.linien(d, r, 'spl').first.$2), F.blau, breite: 2.4),
      ], v, r, glaettung: a.glaettung, vergleich: true, zeiger: _zeiger);
    }
    Punkte erste(Json x) => switch (q.linien(x, r, v)) { [(_, final p), ...] => _glatt(a, v, p), _ => punkte(const [], const []) };
    final me = _messpunkte(v), k = v == 'max' ? q.kurven(d, r) : null;
    return Kurvenbild([
      if (v != 'komp' && a.vergleichstreiber.isEmpty) for (final (i, g) in _fruehere().indexed) Linie(erste(g), F.blau, geist: true, deckung: .42 - i * .08),
      if (a.festgehalten != null) Linie(erste(a.festgehalten!), F.gelb, breite: 1.8),
      if (me != null) Linie(_glatt(a, v, me), F.gruen, breite: 1.8, gestrichelt: true),
      for (final x in vergleichsproben(a)) if (x.d != null) Linie(erste(x.d!), x.farbe, breite: 1.8),
      Linie(erste(d), F.blau),
    ], v, r, xmax: hole(d, 'drv.xmax'), f3: a.ergebnis.z.f3, grenze: k == null ? null : (k.f, k.grenze), glaettung: glaettbar.contains(v) ? a.glaettung : 0, zeiger: _zeiger);
  }

  /// Gemessene Kurve zur Ansicht [v]: Pegel, Impedanz oder ihre Phase.
  Punkte? _messpunkte(String v) {
    final me = a.entwurf[const {'spl': 'meas', 'z': 'measz', 'zp': 'measz'}[v]], i = v == 'zp' ? 2 : 1;
    if (me == null || (me['pts'] as List).first.length <= i) return null;
    final plus = v == 'spl' ? zahl(me, 'off') : 0;
    return punkte([for (final p in me['pts']) (p[0] as num).toDouble()], [for (final p in me['pts']) (p[i] as num).toDouble() + plus]);
  }

  /// Welche Messung die Ansicht [v] zeigt, sonst null.
  String? _messart(String v) => _messpunkte(v) == null ? null : v == 'spl' ? 'meas' : 'measz';

  Widget _messname(String k) => _eintrag(F.gruen, tr('{0} (gemessen)', [a.entwurf[k]['name']]), gestrichelt: true);

  /// Laden. Liegt schon eine Messung im Entwurf, ein Menue mit Versatz und Entfernen: So bleibt der Platz den Kurven.
  Widget _messknopf(BuildContext context, String v) {
    final da = [for (final k in messarten) if (a.entwurf[k] != null) k];
    void laden() => zeigeDialog(context, MessungDialog(impedanz: v == 'z' || v == 'zp'));
    if (da.isEmpty) return Knopf(tr('Messung laden'), symbol: 'open', klein: true, onTap: laden);
    return Builder(
      builder: (c) => Knopf(tr('Messung'), symbol: 'open', pfeil: true, klein: true, an: true, name: tr('Messung ändern, laden oder entfernen'), onTap: () => zeigeMenue(c, (zu) => [
            if (da.contains('meas'))
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                child: Row(children: [
                  Expanded(child: Text(tr('Versatz der Messung'), style: schrift(14, F.t1))),
                  const SizedBox(width: 12),
                  Zahlenfeld(hole(a.entwurf, 'meas.off'), 'dB', name: tr('Versatz der Messung'), nachkomma: 1, breite: 98, onWert: (x) => x.abs() > 100 ? tr('Versatz geht von −100 bis 100.') : a.aendere(tr('Messung um {0} dB verschoben', [fmt(x, 1)]), (d) => d['meas']['off'] = glatt(x))),
                ]),
              ),
            for (final k in da)
              Menuepunkt(k == 'meas' ? tr('Pegelmessung entfernen') : tr('Impedanzmessung entfernen'), symbol: 'x', onTap: () {
                zu();
                a.versuche(tr('Messung entfernt'), (d) => d.remove(k));
              }),
            Menuepunkt(tr('Messung laden'), symbol: 'open', onTap: () {
              zu();
              laden();
            }),
          ])),
    );
  }

  /// Messungen in der Legende von [v]. Was kein Diagramm zeigt, sagt, wo es zu sehen ist.
  List<Widget> _messungen(String v) {
    final hier = _messart(v), dort = a.zweite.isEmpty ? null : _messart(a.zweite);
    return [
      if (hier != null) _messname(hier),
      for (final k in messarten)
        if (a.entwurf[k] case final Map me when k != hier && k != dort)
          _eintrag(F.gruen, k == 'meas' ? tr('{0} (gemessen), nur unter Pegel sichtbar', [me['name']]) : tr('{0} (gemessen), nur unter Impedanz sichtbar', [me['name']]), gestrichelt: true),
    ];
  }

  Widget _eintrag(Color f, String t, {bool gestrichelt = false, double deckung = 1}) => Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 18, child: gestrichelt ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 0; i < 3; i++) Container(width: 5, height: 3, color: f)]) : Container(height: 3, decoration: BoxDecoration(color: f.withValues(alpha: deckung), borderRadius: rund(2)))),
        const SizedBox(width: 7),
        Flexible(child: Text(t, overflow: TextOverflow.ellipsis, style: schrift(13, F.t2))),
      ]);

  List<Widget> _legende(String v) {
    final d = a.entwurf, r = bereiche[a.bereich];
    if (v == 'imp') {
      return [_eintrag(F.blau, tr('Impuls')), _eintrag(F.gelb, tr('Sprung'))];
    } else if (bilder.contains(v)) {
      return [Text(tr('Heller heißt lauter.'), style: schrift(13, F.t2))];
    } else if (mehrlinig.contains(v)) {
      final l = a.rechner.linien(d, r, v);
      return [for (final (i, (n, _)) in l.indexed) _eintrag(kurvenFarben[(i + 1) % 8], n), if (v == 'out' && l.length > 1) _eintrag(F.blau, tr('Zusammen'))];
    } else {
      return [
        _eintrag(F.blau, tr('Aktuell')),
        // In niedrigen Fenstern zaehlt jede Zeile fuers Diagramm, die Farben stehen auch links beim Treiber
        if (MediaQuery.sizeOf(context).height >= (a.zweite.isEmpty ? 760 : 900)) for (final x in vergleichsproben(a)) if (x.d != null) _eintrag(x.farbe, x.t.name),
        if (v != 'komp' && a.vergleichstreiber.isEmpty && _fruehere().isNotEmpty) _eintrag(F.blau, tr('Frühere Stände'), deckung: .45),
        if (a.festgehalten != null) _eintrag(F.gelb, tr('{0} (festgehalten)', [a.festgehalten!['name']])),
        ..._messungen(v),
      ];
    }
  }

  Widget _satz(String v) => Padding(padding: const EdgeInsets.fromLTRB(14, 5, 8, 5), child: Text(_bedingung(a.entwurf, v), style: schrift(12.5, F.t2, FontWeight.w400, 1.3)));

  Widget _fuss(Widget links, List<Widget> rechts) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        child: SizedBox(width: double.infinity, child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 6, children: [links, if (rechts.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: rechts)])),
      );

  @override
  Widget build(BuildContext context) {
    final v = a.ansicht, w = a.zweite, zwei = w.isNotEmpty;
    return Kasten(
      kopfRand: const EdgeInsets.all(8),
      kopf: SizedBox(
        width: double.infinity,
        child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _Diagrammkopf([Segment([for (final k in hauptansichten) (k, ansichten[k]!.name)], v, (k) => a.stelle(() => a.ansicht = k)), _ansichtknopf(a, v, (k) => a.stelle(() => a.ansicht = k), (_) => true)]),
          _Diagrammkopf([
            if (!zwei) Knopf(tr('Zweites Diagramm'), symbol: 'plus', tipp: tr('Zwei Diagramme gleichzeitig sehen, zum Beispiel Pegel und Auslenkung'), onTap: () => a.stelle(() => a.zweite = v == 'x' ? 'spl' : 'x')),
            _bereichknopf(a),
          ]),
        ]),
      ),
      kinder: [
        _satz(v),
        Expanded(flex: 55, child: _diagrammfeld(_bild(v))),
        if (zwei) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(children: [
              _ansichtknopf(a, w, (k) => a.stelle(() => a.zweite = k), (_) => true, alle: true),
              const SizedBox(width: 10),
              // Eine Messung in diesem Diagramm steht hier, so bleibt unten mehr Platz fuer die Kurven
              if (_messart(w) case final k? when k != _messart(v))
                Expanded(child: Align(alignment: Alignment.centerLeft, child: _messname(k)))
              else
                Expanded(child: Text(_bedingung(a.entwurf, w), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12.5, F.t2))),
              const SizedBox(width: 8),
              Knopf(tr('Ausblenden'), symbol: 'x', klein: true, name: tr('Zweites Diagramm ausblenden'), onTap: () => a.stelle(() => a.zweite = '')),
            ]),
          ),
          Expanded(flex: 45, child: _diagrammfeld(_bild(w))),
          // Eigene Zeile nur, wenn die Farben dort etwas anderes heissen
          if (bilder.contains(w) || mehrlinig.contains(w)) _fuss(Wrap(spacing: 16, runSpacing: 6, children: _legende(w)), const []),
        ],
        _fuss(Wrap(spacing: 16, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: _legende(v)), [
          Knopf(a.festgehalten == null ? tr('Festhalten') : tr('Lösen'), symbol: 'pin', klein: true, an: a.festgehalten != null, tipp: tr('Aktuelle Kurve zum Vergleich stehen lassen'), onTap: () => a.stelle(() => a.festgehalten = a.festgehalten == null ? kopie(a.entwurf) as Json : null)),
          if (glaettbar.contains(v)) _glaettknopf(a, klein: true),
          if (!bilder.contains(v) && !mehrlinig.contains(v) || messarten.any((k) => a.entwurf[k] != null)) _messknopf(context, v),
        ]),
      ],
    );
  }
}

/// Kennzahl in einem flachen Feld, darunter der Wert, mit dem man vergleicht.
class _Kennzahl extends StatelessWidget {
  final String name, wert, einheit;
  final String? alt;
  final bool fest, flach, probe;

  /// [flach] setzt den alten Wert daneben statt darunter, [probe] nennt ihn "jetzt".
  const _Kennzahl(this.name, this.wert, this.einheit, this.alt, {this.fest = false, this.flach = false, this.probe = false});
  @override
  Widget build(BuildContext context) {
    final anders = alt != null && alt != wert, text = !anders ? '' : probe ? tr('jetzt {0}', [alt]) : fest ? tr('fest {0}', [alt]) : tr('vorher {0}', [alt]);
    final zahl = Text.rich(TextSpan(text: wert, children: [if (einheit.isNotEmpty) TextSpan(text: ' $einheit', style: schrift(12, F.t2))]), maxLines: 1, style: schrift(18, F.t1, fett, 1.25));
    final neben = Text(text, maxLines: 1, style: schrift(12, fest ? F.gelb : F.link, FontWeight.w400, 1.2));
    return Semantics(
      label: '$name: $wert $einheit${anders ? ', $text' : ''}',
      excludeSemantics: true,
      child: Container(
        height: flach ? 50 : 64,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(color: F.karte, border: Border.all(color: F.linie), borderRadius: rund(7)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, style: schrift(11.5, F.t2, FontWeight.w400, 1.3))),
          if (flach)
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [zahl, const SizedBox(width: 9), Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: neben))])
          else ...[
            FittedBox(fit: BoxFit.scaleDown, child: zahl),
            // Die Zeile bleibt auch leer stehen, damit beim Ziehen nichts springt
            neben,
          ],
        ]),
      ),
    );
  }
}

/// Alle Kennzahlen auf einen Blick, immer unter dem Diagramm.
class _Kennzahlen extends StatelessWidget {
  final App a;
  const _Kennzahlen(this.a);

  int get _anzahl => a.ergebnis.z.fb == null ? 6 : 8;
  int _spalten(double breite) {
    final n = _anzahl;
    return breite >= n * 124 ? n : n ~/ 2;
  }

  /// In breiten Feldern passt der alte Wert neben den neuen.
  bool _flach(double breite) => breite / _spalten(breite) >= 160;
  double hoehe(double breite) {
    final zeilen = _anzahl ~/ _spalten(breite);
    return zeilen * (_flach(breite) ? 50 : 64) + (zeilen - 1) * 6;
  }

  @override
  Widget build(BuildContext context) {
    final e = a.ergebnis, z = e.z, o = a.vergleichsstand, v = o == null ? null : a.rechner.kennzahlen(o);
    return LayoutBuilder(builder: (_, g) {
      Widget w(String n, String u, int nk, double? Function(Ergebnis) f) {
        final x = f(e), y = v == null ? null : f(v);
        return _Kennzahl(n, fmt(x, nk), x == null ? '' : u, y == null ? null : fmt(y, nk), fest: a.festgehalten != null, flach: _flach(g.maxWidth));
      }

      return Raster([
        w(tr('Unten bis (−3 dB)'), 'Hz', 0, (e) => e.z.f3),
        w(tr('Pegel im Mittel'), 'dB', 1, (e) => e.z.bezug),
        w(tr('Welligkeit 60–150 Hz'), 'dB', 1, (e) => e.z.welligkeit),
        w(tr('Kleinste Impedanz'), 'Ω', 1, (e) => e.z.zMin),
        w(tr('Maximal bei 50 Hz'), 'dB', 0, (e) => e.max50),
        w(tr('Luftvolumen'), 'L', 0, (e) => e.z.volumen),
        if (z.fb != null) ...[
          w(tr('Abstimmung'), 'Hz', 0, (e) => e.z.fb),
          e.hubPassiv == null ? w(tr('Luft im Port'), 'm/s', 0, (e) => e.z.fb == null ? null : e.z.vMax) : w(tr('Hub Passivmembran'), 'mm', 0, (e) => e.hubPassiv),
        ],
      ], spalten: _spalten(g.maxWidth), abstand: 6, zeilen: 6);
    });
  }
}

class _Verlaufskarte extends StatelessWidget {
  final App a;
  const _Verlaufskarte(this.a);
  @override
  Widget build(BuildContext context) {
    final v = a.verlauf, n = v.liste.length;
    return Kasten(
      kopf: Row(children: [Expanded(child: Text(tr('Verlauf'), style: schrift(14, F.t1, fett))), Flexible(child: Text(tr('Klick holt einen Stand zurück'), textAlign: TextAlign.right, style: schrift(12.5, F.t3)))]),
      kinder: [
        for (var i = n - 1; i >= 0 && i >= n - 20; i--)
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
                  Expanded(child: Text.rich(TextSpan(text: v.liste[i].text, children: [if (an) TextSpan(text: tr('   aktuell'), style: schrift(12, F.link))]), style: schrift(14, an ? F.t1 : F.t2))),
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
    final kopf = [tr('Typ'), tr('Unten bis'), tr('Pegel'), tr('Welligkeit'), tr('Max. 50 Hz'), tr('Z min.'), tr('Volumen')];
    final breiten = s ? [0.0, 66.0, 70.0, 72.0, 78.0, 54.0, 66.0] : [180.0, 86.0, 86.0, 92.0, 98.0, 74.0, 84.0];
    Text t(String x) => Text(x, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(s ? 13 : 14));
    return Column(children: [
      Expanded(
        // Das Diagramm steht, nur die Tabelle rollt
        child: Padding(
          padding: EdgeInsets.fromLTRB(s ? 12 : 16, s ? 12 : 16, s ? 12 : 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 62, child: Kasten(
              kopfRand: const EdgeInsets.all(8),
              kopf: _Diagrammkopf([
                Segment([for (final k in hauptansichten) (k, ansichten[k]!.name)], v, (k) => a.stelle(() => a.vergleichAnsicht = k)),
                _ansichtknopf(a, v, (k) => a.stelle(() => a.vergleichAnsicht = k), gibt),
                if (glaettbar.contains(v)) _glaettknopf(a),
                _bereichknopf(a),
              ]),
              kinder: [
                Expanded(child: _diagrammfeld(linien.isEmpty ? Padding(padding: const EdgeInsets.all(20), child: Hinweis(a.leer ? tr('Es gibt noch keinen Entwurf. „Hinzufügen“ oben legt einen an.') : a.vergleich.isEmpty ? tr('Hake unten einen Entwurf an oder drück oben auf „Hinzufügen“.') : tr('Für diese Bauformen gibt es dieses Diagramm nicht.'))) : Kurvenbild(linien, v, r, vergleich: true, glaettung: glaettbar.contains(v) ? a.glaettung : 0), unten: false)),
              ],
            )),
            const SizedBox(height: 12),
            if (!a.leer) Expanded(flex: 38, child: SingleChildScrollView(primary: false, padding: EdgeInsets.only(bottom: s ? 12 : 16), child: Kasten(
              kopf: Row(children: [Expanded(child: Text(tr('Entwürfe'), style: schrift(14, F.t1, fett))), Text(tr('Angehakte erscheinen oben im Diagramm'), style: schrift(12.5, F.t3))]),
              kinder: [
                LayoutBuilder(builder: (_, g) {
                  final fest = breiten.fold(0.0, (x, y) => x + y) + 90 + 24, erste = (g.maxWidth - fest).clamp(190.0, 600.0);
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: Row(children: [_zelle(Text(tr('Entwurf'), style: schrift(12.5, F.t2, mittel)), erste, links: true), for (final (i, k) in kopf.indexed) _zelle(Text(k, style: schrift(12.5, F.t2, mittel)), breiten[i]), const SizedBox(width: 90)]),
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
                                  name: an ? tr('{0} im Diagramm ausblenden', [d['name']]) : tr('{0} im Diagramm einblenden', [d['name']]),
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
                                        if (s) Text(formName(d['type']), maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(12, F.t3)),
                                      ]),
                                    ),
                                  ]),
                                ),
                              ),
                              for (final (k, x) in [formName(d['type']), z.f3 == null ? '–' : '${fmt(z.f3, 0)} Hz', '${fmt(z.bezug, 1)} dB', '${fmt(z.welligkeit, 1)} dB', '${fmt(e.max50, 0)} dB', '${fmt(z.zMin, 1)} Ω', '${fmt(z.volumen, 0)} L'].indexed) _zelle(t(x), breiten[k]),
                              SizedBox(width: 90, child: Align(alignment: Alignment.centerRight, child: Knopf(tr('Öffnen'), klein: true, name: tr('{0} öffnen', [d['name']]), onTap: () => a.waehle(d['id'])))),
                            ]),
                          ));
                        }(),
                    ]),
                  );
                }),
              ],
            ))),
          ]),
        ),
      ),
      const _Fuss(),
    ]);
  }
}

// ---- Treiber
String _bereichText(String b) => switch (b) { 'HiFi' => tr('HiFi'), 'PA' => tr('PA'), 'Car-HiFi' => tr('Car-HiFi'), _ => tr('Instrumente') };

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
  final _fokus = FocusNode(debugLabel: 'Treiberliste');
  late final _rolle = ScrollController(initialScrollOffset: ((_liste(widget.a).indexWhere((t) => t.e.id == widget.a.treiberwahl) - 4) * 40.0).clamp(0, double.infinity));
  @override
  void dispose() {
    _suche.dispose();
    _rolle.dispose();
    _fokus.dispose();
    super.dispose();
  }

  static List<(String, String)> get _spalten => [('m', tr('Treiber')), ('zoll', tr('Zoll')), ('fs', 'Fs Hz'), ('qts', 'Qts'), ('vas', tr('Vas L')), ('bl', 'Bl Tm'), ('xmax', tr('Xmax mm')), ('pe', 'Pe W')];

  /// Pfeil hoch und runter blaettern durch die Treiber, die Vorschau rechnet mit.
  void _blaettere(List<_T> l, int um) {
    final a = widget.a, i = l.indexWhere((t) => t.e.id == a.treiberwahl), n = (i < 0 ? 0 : i + um).clamp(0, l.length - 1);
    a.stelle(() => a.treiberwahl = l[n].e.id);
    final oben = n * 40.0, p = _rolle.position;
    if (oben < p.pixels) _rolle.jumpTo(oben);
    if (oben + 40 > p.pixels + p.viewportDimension) _rolle.jumpTo(oben + 40 - p.viewportDimension);
  }

  List<_T> _liste(App a) {
    final c = a.luft['c'] as num, rho = a.luft['rho'] as num, worte = a.suche.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final (k, auf) = a.sortierung;
    final l = <_T>[
      for (final t in a.treiber)
        if (passtZoll(t.zoll, a.zoll) && (!a.nurFavoriten || a.istFavorit(t)) && (a.treiberbereich.isEmpty || t.bereiche.contains(a.treiberbereich)) && worte.every('${t.hersteller} ${t.name}'.toLowerCase().contains))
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
    final imSpiel = a.datenbank.where(a.inSuche).length;
    Widget reihe(List<Widget> z, [Widget? kaestchen, Widget? stern]) => Padding(padding: EdgeInsets.symmetric(horizontal: s ? 10 : 14), child: Row(children: [SizedBox(width: 28, child: stern), SizedBox(width: 28, child: kaestchen), for (final (i, w) in z.indexed) Expanded(flex: i == 0 ? (s ? 36 : 34) : i == 6 ? 13 : 10, child: Align(alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight, child: w))]));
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
                  SizedBox(width: 220, child: Textzeile(_suche, name: tr('Treiber suchen'), leertext: tr('Treiber oder Hersteller'), onChanged: (t) => a.stelle(() => a.suche = t))),
                  Segment<String>([('', tr('Alle Bereiche')), for (final b in bereichsnamen) (b, _bereichText(b))], a.treiberbereich, (b) => a.stelle(() => a.treiberbereich = b)),
                  Knopf(tr('Favoriten ({0})', [a.favoritenliste.length]), symbol: 'stern', symbolfarbe: F.gelb, vollesSymbol: a.nurFavoriten, an: a.nurFavoriten, onTap: () => a.stelle(() => a.nurFavoriten = !a.nurFavoriten)),
                  if (!a.leer) Knopf(tr('Treiber vergleichen ({0})', [a.vergleichstreiber.length]), symbol: 'cmp', onTap: () => zeigeTreibervergleich(context)),
                  Segment<double>([for (final z in zollgroessen) (z, zollText(z))], a.zoll, (z) => a.stelle(() => a.zoll = z)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: F.linie))),
                child: Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(tr('Automatische Suche mit:'), style: schrift(14, F.t1, mittel)),
                  for (final b in bereichsnamen)
                    Hakenfeld(_bereichText(b), !a.auswahl.bereicheAus.contains(b), () => a.waehleFuerSuche(a.auswahl.mitBereich(b, a.auswahl.bereicheAus.contains(b))), name: tr('{0} für die automatische Suche', [_bereichText(b)])),
                  Text(tr('{0} von {1} an', [imSpiel, a.datenbank.length]), style: schrift(12.5, F.t3)),
                  if (!a.auswahl.allesAn) Knopf(tr('Alle einschalten'), klein: true, onTap: () => a.waehleFuerSuche(const Treiberauswahl())),
                ]),
              ),
              SizedBox(
                height: 38,
                child: reihe([
                  for (final (id, n) in _spalten)
                    Taste(
                      name: tr('{0}, sortieren{1}', [n, id == k ? auf ? tr(', aufsteigend') : tr(', absteigend') : '']),
                      onTap: () => a.stelle(() => a.sortierung = (id, id == k ? !auf : true)),
                      bau: (_, ueber) => Padding(padding: EdgeInsets.symmetric(vertical: s ? 4 : 8), child: Text('${s ? n.replaceFirst(' ', '\n') : n}${id == k ? auf ? ' ↑' : ' ↓' : ''}', textAlign: id == 'm' ? TextAlign.left : TextAlign.right, style: schrift(s ? 12 : 12.5, ueber || id == k ? F.t1 : F.t2, mittel, 1.2))),
                    ),
                ]),
              ),
              Container(height: 1, color: F.linie),
              Expanded(
                child: l.isEmpty
                    ? Padding(padding: EdgeInsets.all(14), child: Hinweis(!a.nurFavoriten ? tr('Kein Treiber gefunden. Ändere die Suche oder leg einen eigenen an.') : a.favoritenliste.isEmpty ? tr('Noch keine Favoriten. Klick auf den Stern vor einem Treiber, dann steht er hier.') : tr('Kein Favorit passt zu Suche, Bereich und Größe.')))
                    : CallbackShortcuts(
                        bindings: {const SingleActivator(LogicalKeyboardKey.arrowUp): () => _blaettere(l, -1), const SingleActivator(LogicalKeyboardKey.arrowDown): () => _blaettere(l, 1)},
                        child: Focus(focusNode: _fokus, skipTraversal: true, child: Scrollbar(
                        controller: _rolle,
                        child: ListView.builder(
                          controller: _rolle,
                          itemExtent: 40,
                          itemCount: l.length,
                          itemBuilder: (_, i) {
                            final t = l[i], an = t.e.id == wahl.id;
                            return Taste(
                              name: tr('{0} {1}, {2} Zoll', [t.e.name, t.e.eigen ? tr('eigener') : t.e.hersteller, fmt(t.e.zoll, 0)]),
                              gewaehlt: an,
                              radius: 0,
                              onTap: () {
                                _fokus.requestFocus();
                                a.stelle(() => a.treiberwahl = t.e.id);
                              },
                              bau: (_, ueber) => Container(
                                decoration: BoxDecoration(color: an ? F.ton : ueber ? F.feld : null, border: Border(left: BorderSide(color: an ? F.blau : Colors.transparent, width: 3), bottom: const BorderSide(color: F.zart))),
                                child: reihe([
                                  Text.rich(TextSpan(text: t.e.name, children: [TextSpan(text: '  ${t.e.eigen ? tr('eigener') : t.e.hersteller}', style: schrift(12.5, F.t3))]), maxLines: 1, overflow: TextOverflow.ellipsis, style: g.copyWith(fontWeight: fett)),
                                  for (final x in [knapp(t.e.zoll), fmt(t.fs, 0), fmt(t.qts, 2), fmt(t.vas, t.vas < 10 ? 1 : 0), fmt(t.e.w('bl'), 1), fmt(t.e.w('xmax'), 1), fmt(t.e.w('pe'), 0)]) Text(x, maxLines: 1, style: g),
                                ], t.e.eigen
                                    ? null
                                    : Taste(
                                        name: tr('{0} für die automatische Suche', [t.e.id]),
                                        gewaehlt: a.inSuche(t.e),
                                        onTap: () => _schalte(a, t.e),
                                        bau: (_, _) => Align(alignment: Alignment.centerLeft, child: Kaestchen(a.inSuche(t.e))),
                                      ), Taste(
                                  name: tr('{0} als Favorit', [t.e.name]),
                                  tipp: a.istFavorit(t.e) ? tr('Aus den Favoriten nehmen') : tr('Zu den Favoriten'),
                                  gewaehlt: a.istFavorit(t.e),
                                  onTap: () => a.schalteFavorit(t.e),
                                  bau: (_, ueber) => Align(alignment: Alignment.centerLeft, child: Zeichen('stern', farbe: a.istFavorit(t.e) ? F.gelb : ueber ? F.t1 : F.aus, voll: a.istFavorit(t.e))),
                                )),
                              ),
                            );
                          },
                        ),
                      ))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: const BoxDecoration(color: F.kopf, border: Border(top: BorderSide(color: F.linie))),
                child: Text(tr('{0} von {1} Treibern. Fs, Qts und Vas sind aus den Grundwerten gerechnet. Pfeiltasten blättern.', [l.length, a.treiber.length]), style: schrift(12.5, F.t3)),
              ),
            ]),
          ),
        ),
      ),
      SizedBox(width: s ? 288 : 340, child: SingleChildScrollView(primary: false, padding: EdgeInsets.fromLTRB(0, s ? 12 : 16, s ? 12 : 16, 16), child: _Datenblatt(a, wahl))),
    ]);
  }
}

void _schalte(App a, TreiberEintrag t) => a.waehleFuerSuche(a.auswahl.mitTreiber(t.id, t.hersteller, t.bereiche, !a.inSuche(t)));

/// Der gewaehlte Treiber im aktuellen Entwurf, neben dem jetzigen.
class _Probe extends StatelessWidget {
  final App a;
  final TreiberEintrag t;
  const _Probe(this.a, this.t);
  @override
  Widget build(BuildContext context) {
    final d = a.entwurf, neu = a.probeMit(t);
    if (neu == null) return Hinweis(tr('Mit diesem Treiber lässt sich der Entwurf nicht rechnen.'));
    final e = a.rechner.kennzahlen(neu), v = a.ergebnis, laut = a.probeAnsicht == 'max';
    Widget w(String n, String u, double? x, double? y, [int nk = 0]) => _Kennzahl(n, fmt(x, nk), x == null ? '' : u, y == null ? null : fmt(y, nk), probe: true);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(tr('In deinem Entwurf: {0} (blau), jetzt (grau)', [t.name]), style: schrift(12.5, F.t2))),
      Segment([for (final k in const ['spl', 'max']) (k, ansichten[k]!.name)], laut ? 'max' : 'spl', (k) => a.stelle(() => a.probeAnsicht = k), gleichBreit: true),
      const SizedBox(height: 6),
      Kurvenvergleich(d, neu, laut: laut, hoehe: 180),
      const SizedBox(height: 6),
      Raster([w(tr('Unten bis (−3 dB)'), 'Hz', e.z.f3, v.z.f3), w(tr('Pegel im Mittel'), 'dB', e.z.bezug, v.z.bezug, 1), w(tr('Kleinste Impedanz'), 'Ω', e.z.zMin, v.z.zMin, 1), w(tr('Maximal bei 50 Hz'), 'dB', e.max50, v.max50)], spalten: 2, abstand: 6, zeilen: 6),
    ]);
  }
}

/// Einbaumasse fuer das Datenblatt: Name, Wert, Einheit. Fehlt eines der Masse, die man zum Einbauen immer braucht, steht das da. Andere Luecken bleiben weg.
List<(String, String, String)> einbauzeilen(TreiberEintrag t) {
  final m = t.einbau;
  String z(String k) => knapp(m[k] as num, 2);
  bool da(String k) => m[k] is num;
  (String, String, String) fehlt(String n) => (n, tr('nicht angegeben'), '');
  final loch = [if (da('loecher')) '${z('loecher')} ×', if (m['schrauben'] case final s?) '$s' else if (da('lochgroesse_mm')) da('langloch_mm') ? '${z('lochgroesse_mm')} × ${z('langloch_mm')}' : 'Ø ${z('lochgroesse_mm')}'];
  return [
    if (da('korb_mm')) (tr('Außenmaß'), z('korb_mm'), 'mm') else if (!da('breite_mm')) fehlt(tr('Außenmaß')),
    if (da('breite_mm')) (da('hoehe_mm') ? tr('Breite × Höhe') : tr('Breite über flache Seiten'), da('hoehe_mm') ? '${z('breite_mm')} × ${z('hoehe_mm')}' : z('breite_mm'), 'mm'),
    if (da('lochkreis_mm')) (tr('Lochkreis'), z('lochkreis_mm'), 'mm') else if (m['lochbild_mm'] == null) fehlt(tr('Lochkreis')),
    if (m['lochbild_mm'] case final String s) (tr('Lochabstand'), s.replaceAll(' x ', ' × ').replaceAll('.', aktiveSprache.value.dezimal), 'mm'),
    if (loch.isNotEmpty) (tr('Schraublöcher'), loch.length == 1 && da('loecher') ? z('loecher') : loch.join(' '), m['schrauben'] == null && da('lochgroesse_mm') ? 'mm' : '') else fehlt(tr('Schraublöcher')),
    if (da('senkung_mm')) (tr('Senkung'), 'Ø ${z('senkung_mm')}', 'mm'),
    if (da('ausschnitt_mm')) (tr('Ausschnitt'), z('ausschnitt_mm'), 'mm') else if (!da('korb_hinten_mm')) fehlt(tr('Ausschnitt')),
    if (da('ausschnitt_hinten_mm')) (tr('Ausschnitt von hinten'), z('ausschnitt_hinten_mm'), 'mm'),
    if (da('korb_hinten_mm')) (tr('Korb hinter dem Flansch'), z('korb_hinten_mm'), 'mm'),
    if (da('einbautiefe_mm')) (tr('Tiefe hinter dem Flansch'), z('einbautiefe_mm'), 'mm'),
    if (da('tiefe_mm')) (tr('Gesamttiefe'), z('tiefe_mm'), 'mm') else if (!da('einbautiefe_mm')) fehlt(tr('Gesamttiefe')),
    if (da('flansch_mm')) (tr('Flanschdicke'), z('flansch_mm'), 'mm'),
    if (da('magnet_mm')) (tr('Durchmesser am Magneten'), z('magnet_mm'), 'mm'),
    if (da('magnethoehe_mm')) (tr('Höhe des Magneten'), z('magnethoehe_mm'), 'mm'),
    if (da('eigenvolumen_l')) (tr('Eigenvolumen'), z('eigenvolumen_l'), 'L'),
    if (da('gewicht_kg')) (tr('Gewicht'), z('gewicht_kg'), 'kg'),
  ];
}

class _Datenblatt extends StatelessWidget {
  final App a;
  final TreiberEintrag t;
  const _Datenblatt(this.a, this.t);
  @override
  Widget build(BuildContext context) {
    final x = thieleSmall(t.drv, c: (a.luft['c'] as num).toDouble(), rho: (a.luft['rho'] as num).toDouble()), herstellerAus = a.auswahl.herstellerAus.contains(t.hersteller);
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
      kopf: Treiberkopf(t.name, tr('{0}, {1} Zoll{2}', [t.eigen ? tr('Eigener Treiber') : t.hersteller, knapp(t.zoll), t.ohm == null ? '' : ', ${knapp(t.ohm!)} Ω'])),
      kinder: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 12),
            a.leer ? Knopf(tr('Neuer Entwurf damit'), symbol: 'plus', art: Art.haupt, onTap: () => zeigeDialog(context, const NeuDialog())) : Knopf(tr('Verwenden in „{0}“', [a.entwurf['name']]), art: Art.haupt, onTap: () => a.setzeTreiber(t)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Knopf(a.istFavorit(t) ? tr('Favorit') : tr('Zu den Favoriten'), name: tr('{0} als Favorit', [t.name]), symbol: 'stern', symbolfarbe: F.gelb, vollesSymbol: a.istFavorit(t), an: a.istFavorit(t), klein: true, onTap: () => a.schalteFavorit(t)),
              if (!a.leer)
                () {
                  final dabei = a.vergleichstreiber.any((x) => x.id == t.id), voll = a.vergleichstreiber.length >= hoechstensVergleich;
                  return Knopf(dabei ? tr('Im Vergleich') : tr('Zum Vergleich'), symbol: 'cmp', an: dabei, klein: true, tipp: !dabei && voll ? tr('Höchstens {0} Treiber auf einmal', [hoechstensVergleich]) : null, onTap: !dabei && voll ? null : () => dabei ? a.ausVergleich(t) : a.zumVergleich([t]));
                }(),
            ]),
            if (!a.leer) _Probe(a, t),
            for (final h in t.hinweise)
              Padding(padding: const EdgeInsets.only(top: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Zeichen('warn', farbe: F.gelb, groesse: 16), const SizedBox(width: 8), Expanded(child: Text(h, style: schrift(13, F.gelb)))])),
            if (t.bereiche.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(tr('Für {0}', [t.bereiche.map(_bereichText).join(', ')]), style: schrift(13, F.t2))),
            titel(t.eigen ? tr('Eigene Angaben') : tr('Datenblatt')),
            Raster([
              wert('Re', fmt(t.w('re'), 2), 'Ω'), wert('Le', fmt(t.w('le'), 2), 'mH'), wert('Bl', fmt(t.w('bl'), 1), 'Tm'), wert('Sd', fmt(t.w('sd'), 0), 'cm²'), wert('Xmax', fmt(t.w('xmax'), 1), 'mm'), wert('Pe', fmt(t.w('pe'), 0), 'W'), //
            ], spalten: 2, abstand: 6, zeilen: 6),
            titel(t.eigen ? tr('Weitere Werte') : tr('Gerechnet')),
            Raster([
              wert('Mmd', fmt(t.w('mmd'), 1), 'g'), wert('Cms', fmt(t.w('cms'), 3), 'mm/N'), wert('Rms', fmt(t.w('rms'), 1), 'kg/s'), wert('Fs', fmt(x.fs, 0), 'Hz'), //
              wert('Qms', fmt(x.qms, 1)), wert('Qes', fmt(x.qes, 2)), wert('Qts', fmt(x.qts, 2)), wert('Vas', fmt(x.vas, x.vas < 10 ? 1 : 0), 'L'),
            ], spalten: 2, abstand: 6, zeilen: 6),
            if (!t.eigen) ...[
              const SizedBox(height: 14),
              Aufklapp(a, 'einbau', tr('Einbaumaße'), [
                Raster([for (final (n, v, e) in einbauzeilen(t)) wert(n, v, e)], spalten: 1, abstand: 6, zeilen: 6),
                Hinweis(tr('Vor dem Sägen am echten Treiber nachmessen.'), rand: const EdgeInsets.only(top: 6, bottom: 12)),
              ]),
              Container(height: 1, color: F.linie),
            ],
            if (!t.eigen) ...[
              titel(tr('Automatische Suche')),
              Hakenfeld(tr('Diesen Treiber mitsuchen'), a.inSuche(t), () => _schalte(a, t), name: tr('Diesen Treiber mitsuchen')),
              Hakenfeld(tr('{0} mitsuchen', [t.hersteller]), !herstellerAus, () => a.waehleFuerSuche(a.auswahl.mitHersteller(t.hersteller, herstellerAus)), name: tr('{0} mitsuchen', [t.hersteller])),
              if (!a.inSuche(t) && t.bereiche.isNotEmpty && a.auswahl.bereicheAus.containsAll(t.bereiche)) Hinweis(tr('Für die automatische Suche abgeschaltet: {0}', [t.bereiche.map(_bereichText).join(', ')]), rand: const EdgeInsets.only(top: 6)),
              Hinweis(tr('Gilt für „Passende Treiber finden“, für ohd und für KI-Assistenten. Von Hand wählen kannst du jeden Treiber.'), rand: const EdgeInsets.only(top: 6)),
            ],
            if (t.quelle.isNotEmpty) Hinweis(tr('Quelle: {0}', [t.quellentext]), rand: const EdgeInsets.only(top: 12)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(color: F.kopf, border: Border(top: BorderSide(color: F.linie))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (t.eigen) ...[
              Knopf(tr('Bearbeiten'), onTap: () => zeigeDialog(context, EigenerTreiberDialog(t, bearbeite: true))),
              const SizedBox(height: 8),
              Knopf(tr('Löschen'), art: Art.schlecht, onTap: () => zeigeDialog(context, FrageDialog(tr('„{0}“ löschen?', [t.name]), tr('Entwürfe mit diesem Treiber behalten seine Werte.'), tr('Löschen'), () => a.loescheEigenen(t)))),
            ] else
              Knopf(tr('Als eigenen kopieren'), symbol: 'copy', onTap: () => zeigeDialog(context, EigenerTreiberDialog(TreiberEintrag(tr('{0} (eigener)', [t.name]), '', t.zoll, null, t.drv)))),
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
          if (v < lo || v > hi) return tr('{0} geht von {1} bis {2}.', [name, knapp(lo), knapp(hi)]);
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
            // Das englische Wort dabei, damit man die Wahl auch in einer fremden Sprache findet
            Karte(aktiveSprache.value.kennung == 'en' ? tr('Sprache') : '${tr('Sprache')} / Language', [
              Zeile(
                tr('Sprache der App'),
                Auswahl<String>(a.sprache, [('', tr('Wie das System ({0})', [systemSprache.name])), for (final s in sprachen.values) (s.kennung, s.name)], (k, _) => a.waehleSprache(k), name: tr('Sprache der App'), breite: 230),
              ),
              text(tr('Eigene Namen und der bisherige Verlauf bleiben, wie sie sind.')),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte(tr('Updates'), [
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: UpdateSchalter(a)),
              text(tr('Die App fragt dafür bei GitHub nach der neuesten Version. Deine Entwürfe werden dabei nicht übertragen. Installiert wird nichts von selbst.')),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte(tr('Luft'), [
              Hinweis(tr('Gilt für neue Entwürfe. Jeder Entwurf hat eigene Luftwerte unter „Alle Werte“, Luft.'), rand: EdgeInsets.only(top: 12)),
              luft('c', tr('Schallgeschwindigkeit'), 'c', 'm/s', 1, 300, 400),
              luft('ρ', tr('Luftdichte'), 'rho', 'kg/m³', 3, .8, 1.6),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Knopf(tr('Wie Hornresp (344 m/s)'), onTap: () {
                  a.stelle(() => a.luft = {'c': 344, 'rho': 1.205});
                  a.sage(tr('Luftwerte wie in Hornresp gesetzt'));
                }),
                Knopf(tr('Auf alle Entwürfe anwenden'), onTap: a.luftAufAlle),
              ]),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte(tr('Über den Rechenkern'), [
              const SizedBox(height: 12),
              Text(tr('Die App rechnet mit einem 1D-Netzwerk aus Kanälen, Kammern, Port und Treiber. Alles läuft auf diesem Rechner, deine Entwürfe werden nicht verschickt.'), style: schrift()),
              text(tr('Gegen 42 gespeicherte Hornresp-Ergebnisse geprüft (beides simuliert): Hörner, geschlossene Box, Bassreflex und Passivmembran weichen höchstens 0,05 dB ab, Bandpässe und Dämmstoff im Horn höchstens 0,1 dB. Beim 6. Ordnung in Reihe und 8. Ordnung parallel sind es an einer schmalen Stelle über 490 Hz bis 0,35 dB. Sonderform A ist nicht gegen Hornresp geprüft, bei Sonderform C und Doppelkammer-Reflex nur die Impedanz.')),
              text(tr('Mehrere Ports, die vereinfachte Paraflex, Traktrix, OS-Waveguide und die Linkwitz-Transformation sind nicht gegen Hornresp geprüft. Dämmstoff in Kammern ist geschätzt, die Dämmschicht an der Rückwand kann oberhalb von 100 Hz deutlich abweichen. Abstrahlung, Klirr, Kompression und Raum sind Richtwerte. Das AKABAK-Skript ist noch nicht in AKABAK selbst geöffnet.')),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte(tr('Treiberdatenbank'), [
              const SizedBox(height: 12),
              Text(tr('{0} Treiber mit technischen Werten aus den Datenblättern der Hersteller. Die Quelle steht bei jedem Treiber.', [a.datenbank.length]), style: schrift()),
              const SizedBox(height: 14),
            ]),
            const SizedBox(height: 12),
            Karte(tr('Zurücksetzen'), [
              Hinweis(tr('Setzt alle Entwürfe und eigenen Treiber auf den Anfang zurück.'), rand: EdgeInsets.symmetric(vertical: 12)),
              Align(alignment: Alignment.centerLeft, child: Knopf(tr('Alles zurücksetzen'), art: Art.schlecht, onTap: () => zeigeDialog(context, FrageDialog(tr('Alles zurücksetzen?'), tr('Alle Entwürfe, eigenen Treiber und Messungen in der App gehen verloren.'), tr('Zurücksetzen'), a.allesZuruecksetzen)))),
              const SizedBox(height: 14),
            ]),
          ]),
        ),
      ),
    );
  }
}
