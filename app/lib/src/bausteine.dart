/// Bedienteile: Knoepfe, Karten, Zahlenfelder, Regler, Menues und Dialograhmen.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'modell.dart';
import 'zustand.dart';

BorderRadius rund(double r) => BorderRadius.circular(r);

/// Schmales Fenster: kleinere Abstaende, Seitenleiste nur mit Symbolen und kurzen Namen.
bool schmal(BuildContext c) => MediaQuery.sizeOf(c).width <= 1080;

/// Alles, was man druecken kann: Maus, Tastatur (Tab, Enter, Leertaste) und Vorlesehilfe.
class Taste extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget Function(BuildContext, bool ueber) bau;
  final String? name, tipp;
  final bool? gewaehlt;
  final double radius;
  final bool autofokus;
  const Taste({super.key, required this.onTap, required this.bau, this.name, this.tipp, this.gewaehlt, this.radius = 6, this.autofokus = false});
  @override
  State<Taste> createState() => _TasteState();
}

class _TasteState extends State<Taste> {
  bool _ueber = false, _fokus = false;
  @override
  Widget build(BuildContext context) {
    final an = widget.onTap != null;
    Widget w = Semantics(
      button: true,
      enabled: an,
      selected: widget.gewaehlt,
      label: widget.name,
      excludeSemantics: widget.name != null,
      onTap: widget.name != null ? widget.onTap : null,
      child: FocusableActionDetector(
        enabled: an,
        autofocus: widget.autofokus,
        mouseCursor: an ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (v) => setState(() => _ueber = v),
        onShowFocusHighlight: (v) => setState(() => _fokus = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            foregroundDecoration: _fokus ? BoxDecoration(borderRadius: rund(widget.radius), border: Border.all(color: F.link, width: 2)) : null,
            child: widget.bau(context, an && _ueber),
          ),
        ),
      ),
    );
    if (widget.tipp != null) w = Tooltip(message: widget.tipp!, waitDuration: const Duration(milliseconds: 600), child: w);
    return w;
  }
}

enum Art { normal, haupt, schlecht }

/// Knopf mit sichtbarem Text, dazu optional ein Symbol davor und ein Pfeil dahinter.
class Knopf extends StatelessWidget {
  final String text;
  final String? symbol, name, tipp;
  final bool klein, an, pfeil, autofokus, vollesSymbol;
  final Art art;
  final Color? symbolfarbe;
  final VoidCallback? onTap;
  const Knopf(this.text, {super.key, this.symbol, this.name, this.tipp, this.klein = false, this.an = false, this.pfeil = false, this.autofokus = false, this.vollesSymbol = false, this.art = Art.normal, this.symbolfarbe, required this.onTap});
  @override
  Widget build(BuildContext context) => Taste(
        onTap: onTap,
        name: name,
        tipp: tipp,
        gewaehlt: an ? true : null,
        autofokus: autofokus,
        bau: (_, ueber) {
          final haupt = art == Art.haupt, f = haupt ? F.aufBlau : art == Art.schlecht ? F.rot : F.t1, z = klein ? 14.0 : 16.0;
          return Opacity(
            opacity: onTap == null ? .45 : 1,
            child: Container(
              constraints: BoxConstraints(minHeight: klein ? 28 : 34),
              padding: EdgeInsets.symmetric(horizontal: klein ? 9 : schmal(context) ? 9 : 12, vertical: 3),
              decoration: BoxDecoration(
                color: haupt ? (ueber ? const Color(0xFF78A8E8) : F.blau) : an ? Color.alphaBlend(F.ton, F.karte) : ueber ? F.feldHell : F.feld,
                border: Border.all(color: haupt || an ? F.blau : ueber ? F.stark : F.kante),
                borderRadius: rund(6),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                if (symbol != null) ...[Zeichen(symbol!, groesse: z, farbe: symbolfarbe ?? f, voll: vollesSymbol), SizedBox(width: klein ? 5 : 7)],
                Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: schrift(klein ? 12.5 : 14, f, haupt ? fett : mittel, 1.3))),
                if (pfeil) ...[const SizedBox(width: 4), Zeichen('down', groesse: z, farbe: F.t2)],
              ]),
            ),
          );
        },
      );
}

/// Knopf der Kopfzeile: Symbol ueber dem Namen.
class Werkzeugknopf extends StatelessWidget {
  final String text, symbol;
  final Color? farbe;
  final VoidCallback? onTap;
  const Werkzeugknopf(this.text, this.symbol, {super.key, this.farbe, required this.onTap});
  @override
  Widget build(BuildContext context) => Taste(
        onTap: onTap,
        radius: 7,
        bau: (_, ueber) => Container(
          constraints: BoxConstraints(minHeight: 46, minWidth: schmal(context) ? 0 : 62),
          padding: EdgeInsets.symmetric(horizontal: schmal(context) ? 7 : 9, vertical: 3),
          decoration: BoxDecoration(color: ueber ? F.feld : F.karte, border: Border.all(color: F.linie), borderRadius: rund(7)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            Zeichen(symbol, farbe: onTap == null ? F.aus : farbe ?? F.t1),
            const SizedBox(height: 2),
            Text(text, style: schrift(12, onTap == null ? F.aus : F.t1, FontWeight.w400, 1.2)),
          ]),
        ),
      );
}

/// Auswahl nebeneinander, jede in ihrem eigenen Feld.
class Segment<T> extends StatelessWidget {
  final List<(T, String)> liste;
  final T wahl;
  final ValueChanged<T> onWahl;
  final bool gleichBreit;
  const Segment(this.liste, this.wahl, this.onWahl, {super.key, this.gleichBreit = false});
  Widget _teil(BuildContext c, T k, String t) => Taste(
        onTap: () => onWahl(k),
        gewaehlt: k == wahl,
        bau: (_, ueber) => Container(
          constraints: const BoxConstraints(minHeight: 34),
          alignment: gleichBreit ? Alignment.center : null,
          padding: EdgeInsets.symmetric(horizontal: gleichBreit ? 4 : schmal(c) ? 5 : 12, vertical: 6),
          decoration: BoxDecoration(color: k == wahl ? Color.alphaBlend(F.ton, F.karte) : ueber ? F.feldHell : F.feld, border: Border.all(color: k == wahl ? F.blau : F.linie), borderRadius: rund(6)),
          child: Text(t, textAlign: TextAlign.center, style: schrift(schmal(c) ? 13 : 14, k == wahl || ueber ? F.t1 : F.t2, mittel, 1.3)),
        ),
      );
  @override
  Widget build(BuildContext context) => gleichBreit
      ? Row(children: [for (final (i, (k, t)) in liste.indexed) ...[if (i > 0) const SizedBox(width: 6), Expanded(flex: liste.length > 3 ? t.length + 4 : 1, child: _teil(context, k, t))]])
      : Wrap(spacing: schmal(context) ? 4 : 6, runSpacing: 6, children: [for (final (k, t) in liste) _teil(context, k, t)]);
}

/// Eigenes Feld fuer eine Funktion, mit Kopfzeile.
class Karte extends StatelessWidget {
  final String titel;
  final String? summe;
  final Widget? aktion;
  final List<Widget> kinder;
  final EdgeInsets? rand;
  const Karte(this.titel, this.kinder, {super.key, this.aktion, this.summe, this.rand});
  @override
  Widget build(BuildContext context) => Kasten(
        kopf: Row(children: [
          Expanded(
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [
              Semantics(header: true, child: Text(titel, style: schrift(14, F.t1, fett))),
              if (summe != null) Text(summe!, style: schrift(12.5, F.t3)),
            ]),
          ),
          if (aktion != null) ...[const SizedBox(width: 8), aktion!],
        ]),
        kinder: [Padding(padding: rand ?? EdgeInsets.symmetric(horizontal: schmal(context) ? 12 : 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kinder))],
      );
}

class Kasten extends StatelessWidget {
  final Widget? kopf;
  final EdgeInsets kopfRand;
  final List<Widget> kinder;
  const Kasten({super.key, this.kopf, required this.kinder, this.kopfRand = const EdgeInsets.fromLTRB(14, 7, 8, 7)});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: F.karte, borderRadius: rund(8)),
        foregroundDecoration: BoxDecoration(border: Border.all(color: F.linie), borderRadius: rund(8)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (kopf != null)
            Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.centerLeft,
              padding: kopfRand,
              decoration: const BoxDecoration(color: F.kopf, border: Border(bottom: BorderSide(color: F.linie))),
              child: kopf,
            ),
          ...kinder,
        ]),
      );
}

/// Kleiner Erklaersatz.
class Hinweis extends StatelessWidget {
  final String text;
  final EdgeInsets rand;
  const Hinweis(this.text, {super.key, this.rand = const EdgeInsets.symmetric(vertical: 10)});
  @override
  Widget build(BuildContext context) => Padding(padding: rand, child: Text(text, style: schrift(12.5, F.t3, FontWeight.w400, 1.45)));
}

// ---- Zahlen
/// Rahmen und Textfeld mit Einheit. [regler] gehoert dem Aufrufer.
class Zahlkasten extends StatelessWidget {
  final TextEditingController regler;
  final FocusNode? fokus;
  final String einheit, name;
  final double? breite;
  final bool an, eng;
  final Color? rand;
  final Color? textfarbe;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFertig;
  const Zahlkasten(this.regler, this.einheit, {super.key, required this.name, this.fokus, this.breite, this.an = true, this.eng = false, this.rand, this.textfarbe, this.onChanged, this.onFertig});
  @override
  Widget build(BuildContext context) => _Rahmen(
        breite: breite,
        rand: rand,
        fokus: fokus,
        kind: (f) => Row(children: [
          Expanded(
            child: Semantics(
              label: name,
              child: TextField(
                controller: regler,
                focusNode: f,
                enabled: an,
                textAlign: TextAlign.right,
                maxLines: 1,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                style: schrift(eng ? 13 : 14, an ? textfarbe ?? F.t1 : F.aus, textfarbe == null ? fett : FontWeight.w400, 1.3),
                cursorHeight: 16,
                decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, contentPadding: EdgeInsets.fromLTRB(6, 6, eng ? 6 : 8, 6)),
                onChanged: onChanged,
                onEditingComplete: onFertig,
              ),
            ),
          ),
          if (einheit.isNotEmpty)
            GestureDetector(
              onTap: an ? f.requestFocus : null,
              child: Container(
              height: 30,
              constraints: BoxConstraints(minWidth: schmal(context) ? 34 : 38),
              padding: EdgeInsets.symmetric(horizontal: schmal(context) ? 5 : 7),
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: F.kopf, border: Border(left: BorderSide(color: F.linie))),
              child: Text(einheit, style: schrift(12, F.t2, FontWeight.w400, 1.2)),
            ),),
        ]),
      );
}

class _Rahmen extends StatefulWidget {
  final double? breite;
  final Color? rand;
  final FocusNode? fokus;
  final Widget Function(FocusNode) kind;
  const _Rahmen({this.breite, this.rand, this.fokus, required this.kind});
  @override
  State<_Rahmen> createState() => _RahmenState();
}

class _RahmenState extends State<_Rahmen> {
  late final _eigen = FocusNode();
  FocusNode get _f => widget.fokus ?? _eigen;
  bool _ueber = false;
  @override
  void dispose() {
    _eigen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _ueber = true),
        onExit: (_) => setState(() => _ueber = false),
        child: ListenableBuilder(
          listenable: _f,
          builder: (_, kind) => Container(
            width: widget.breite,
            height: 32,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: F.tief, borderRadius: rund(6)),
            foregroundDecoration: BoxDecoration(borderRadius: rund(6), border: Border.all(color: _f.hasFocus ? F.blau : _ueber ? F.stark : widget.rand ?? F.kante, width: _f.hasFocus ? 2 : 1)),
            child: kind,
          ),
          child: widget.kind(_f),
        ),
      );
}

/// Zahl, die man direkt eintippen kann. Uebernommen wird mit Enter oder beim Verlassen, Pfeiltasten aendern die letzte Stelle.
class Zahlenfeld extends StatefulWidget {
  final double wert;
  final String einheit, name;
  final int nachkomma;

  /// Uebernimmt den Wert. Ein Text ist der Grund, warum es nicht geht.
  final String? Function(double) onWert;

  /// Wert fuer ein geleertes Feld.
  final double? leer;
  final double? breite;
  final bool an, eng;
  final Color? rand, textfarbe;
  const Zahlenfeld(this.wert, this.einheit, {super.key, required this.name, required this.nachkomma, required this.onWert, this.leer, this.breite, this.an = true, this.eng = false, this.rand, this.textfarbe});
  @override
  State<Zahlenfeld> createState() => _ZahlenfeldState();
}

class _ZahlenfeldState extends State<Zahlenfeld> {
  late final _t = TextEditingController(text: _text);
  final _f = FocusNode();
  String get _text => knapp(widget.wert, widget.nachkomma);

  @override
  void initState() {
    super.initState();
    _f.onKeyEvent = _taste;
    _f.addListener(() {
      _f.hasFocus ? _markiere() : _uebernimm();
    });
  }

  @override
  void didUpdateWidget(Zahlenfeld alt) {
    super.didUpdateWidget(alt);
    if (alt.wert != widget.wert || alt.nachkomma != widget.nachkomma) _zeige();
  }

  @override
  void dispose() {
    _t.dispose();
    _f.dispose();
    super.dispose();
  }

  void _zeige() {
    if (_t.text == _text) return;
    _t.value = TextEditingValue(text: _text, selection: TextSelection.collapsed(offset: _text.length));
    if (_f.hasFocus) _markiere();
  }

  /// Alles markieren: Die naechste Zahl ersetzt die alte. Nach dem Klick, der sonst nur den Strich setzt.
  void _markiere() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _f.hasFocus) _t.selection = TextSelection(baseOffset: 0, extentOffset: _t.text.length);
      });

  void _fertig() {
    _uebernimm();
    _markiere();
  }

  void _uebernimm() {
    if (!mounted || _t.text == _text) return;
    final v = _t.text.trim().isEmpty && widget.leer != null ? widget.leer : lies(_t.text);
    final f = v == null ? tr('Bitte eine Zahl eingeben.') : widget.onWert(v);
    if (f != null) App.lese(context).sage(f);
    _zeige(); // der neue Wert kommt mit dem naechsten Aufbau
  }

  KeyEventResult _taste(FocusNode n, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape && _t.text != _text) {
      _zeige();
      return KeyEventResult.handled;
    }
    final tasten = HardwareKeyboard.instance;
    if ((k == LogicalKeyboardKey.keyZ || k == LogicalKeyboardKey.keyY) && (tasten.isControlPressed || tasten.isMetaPressed) && _t.text == _text) {
      // Nichts Offenes im Feld: Rueckgaengig gilt dem Entwurf
      final a = App.lese(context);
      k == LogicalKeyboardKey.keyY || tasten.isShiftPressed ? a.vor() : a.zurueck();
      return KeyEventResult.handled;
    }
    if (k != LogicalKeyboardKey.arrowUp && k != LogicalKeyboardKey.arrowDown) return KeyEventResult.ignored;
    final v = lies(_t.text);
    if (v == null) return KeyEventResult.handled;
    final n = stellen(v, 4), s = [1.0, .1, .01, .001, .0001][n] * (HardwareKeyboard.instance.isShiftPressed ? 10 : 1);
    _t.text = fmt(v + (k == LogicalKeyboardKey.arrowUp ? s : -s), n);
    _uebernimm();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Zahlkasten(_t, widget.einheit,
      name: widget.name, fokus: _f, breite: widget.breite, an: widget.an, eng: widget.eng, rand: widget.rand, textfarbe: widget.textfarbe, onFertig: _fertig);
}

/// Schieberegler. Liegt der Wert ausserhalb, waechst der Bereich mit.
class Schieber extends StatefulWidget {
  final double wert, min, max, schritt;
  final String name, einheit;
  final ValueChanged<double> onWert;
  const Schieber(this.wert, {super.key, required this.min, required this.max, required this.schritt, required this.name, required this.einheit, required this.onWert});
  @override
  State<Schieber> createState() => _SchieberState();
}

class _SchieberState extends State<Schieber> {
  (double, double)? _fest; // waehrend des Ziehens bleibt der Bereich stehen
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final (a, b) = _fest ?? (w.wert < w.min ? w.wert : w.min, w.wert > w.max ? w.wert : w.max);
    return Column(children: [
      SizedBox(
        height: 28,
        child: SliderTheme(
          data: const SliderThemeData(
            trackHeight: 6, activeTrackColor: F.blau, inactiveTrackColor: Color(0xFF0F0F11), thumbColor: Color(0xFFF2F2F4), overlayColor: Color(0x405A93E0), //
            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9, elevation: 2), overlayShape: RoundSliderOverlayShape(overlayRadius: 14), trackShape: _Bahn(), padding: EdgeInsets.zero,
          ),
          child: Semantics(
            label: w.name,
            child: Slider(
              value: w.wert.clamp(a, b),
              min: a,
              max: b,
              semanticFormatterCallback: (v) => '${knapp(v)} ${w.einheit}',
              onChangeStart: (_) => _fest = (a, b),
              onChangeEnd: (_) => setState(() => _fest = null),
              onChanged: (v) {
                final x = (((v / w.schritt).round() * w.schritt)).clamp(a, b).toDouble();
                if (x != w.wert) w.onWert(double.parse(x.toStringAsFixed(3)));
              },
            ),
          ),
        ),
      ),
      ExcludeSemantics(
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(knapp(a), style: schrift(11.5, F.t3, FontWeight.w400, 1)), Text('${knapp(b)} ${w.einheit}', style: schrift(11.5, F.t3, FontWeight.w400, 1))]),
      ),
    ]);
  }
}

/// Bahn ueber die volle Breite.
class _Bahn extends RoundedRectSliderTrackShape {
  const _Bahn();
  @override
  Rect getPreferredRect({required RenderBox parentBox, Offset offset = Offset.zero, required SliderThemeData sliderTheme, bool isEnabled = false, bool isDiscrete = false}) =>
      Rect.fromLTWH(offset.dx + 9, offset.dy + (parentBox.size.height - 6) / 2, parentBox.size.width - 18, 6);
}

// ---- Auswahlfeld und Menue
/// Aufklappfeld: zeigt den gewaehlten Namen, oeffnet eine Liste.
class Auswahl<T> extends StatelessWidget {
  final T wahl;
  final List<(T, String)> liste;
  final void Function(T, String) onWahl;
  final String name;
  final double? breite;
  final bool eng;
  const Auswahl(this.wahl, this.liste, this.onWahl, {super.key, required this.name, this.breite, this.eng = false});
  @override
  Widget build(BuildContext context) {
    final text = liste.where((x) => x.$1 == wahl).firstOrNull?.$2 ?? (wahl is num ? fmt(wahl as num, 2) : '$wahl');
    return Builder(
      builder: (c) => Taste(
        name: '$name: $text',
        onTap: () => zeigeMenue(c, (zu) => [
              for (final (k, t) in liste)
                Menuepunkt(t, gewaehlt: k == wahl, autofokus: k == wahl, onTap: () {
                  zu();
                  if (k != wahl) onWahl(k, t);
                }),
            ]),
        bau: (_, ueber) => Container(
          width: breite,
          height: 32,
          padding: EdgeInsets.only(left: eng ? 6 : 9, right: eng ? 2 : 6),
          decoration: BoxDecoration(color: F.tief, border: Border.all(color: ueber ? F.stark : F.kante), borderRadius: rund(6)),
          child: Row(children: [
            Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(eng ? 13 : 14, F.t1, FontWeight.w400, 1.3))),
            const Zeichen('down', groesse: 15, farbe: F.t2),
          ]),
        ),
      ),
    );
  }
}

class Menuepunkt extends StatelessWidget {
  final String text;
  final String? symbol;
  final bool gewaehlt, autofokus;
  final Color farbe;

  /// Farbe fuer ein ausgefuelltes Symbol.
  final Color? voll;
  final VoidCallback? onTap;
  const Menuepunkt(this.text, {super.key, this.symbol, this.gewaehlt = false, this.autofokus = false, this.farbe = F.t1, this.voll, required this.onTap});
  @override
  Widget build(BuildContext context) => Taste(
        onTap: onTap,
        gewaehlt: gewaehlt,
        autofokus: autofokus,
        radius: 5,
        bau: (_, ueber) => Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: gewaehlt ? F.ton : ueber ? F.feldHell : null, borderRadius: rund(5), border: gewaehlt ? Border.all(color: F.blau) : null),
          child: Row(children: [
            if (symbol != null) ...[Zeichen(symbol!, farbe: voll ?? farbe, voll: voll != null), const SizedBox(width: 10)],
            Expanded(child: Text(text, style: schrift(14, onTap == null ? F.aus : farbe, FontWeight.w400, 1.3))),
          ]),
        ),
      );
}

/// Textabschnitt in einem Menue.
class Menuetext extends StatelessWidget {
  final String? titel;
  final String text;
  const Menuetext(this.text, {super.key, this.titel});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (titel != null) Text(titel!, style: schrift(14, F.t1, fett)), Text(text, style: schrift(13, F.t2))]),
      );
}

/// Menue unter dem Bedienteil von [c], beim Rechtsklick an der Stelle [bei] (Bildschirmpunkt). Escape oder ein Klick daneben schliesst es.
Future<void> zeigeMenue(BuildContext c, List<Widget> Function(VoidCallback zu) inhalt, {double? breite, double mindestens = 210, Offset? bei}) {
  final nav = Navigator.of(c, rootNavigator: true), k = c.findRenderObject()! as RenderBox, o = nav.overlay!.context.findRenderObject()! as RenderBox;
  final r = bei == null ? k.localToGlobal(Offset.zero, ancestor: o) & k.size : o.globalToLocal(bei) & Size.zero;
  return nav.push(_Menue(r, inhalt, breite, mindestens));
}

class _Menue extends PopupRoute<void> {
  final Rect anker;
  final List<Widget> Function(VoidCallback) inhalt;
  final double? breite;
  final double mindestens;
  _Menue(this.anker, this.inhalt, this.breite, this.mindestens);
  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String get barrierLabel => tr('Menü schließen');
  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Widget buildPage(BuildContext context, Animation<double> a, Animation<double> b) {
    final g = MediaQuery.sizeOf(context), kinder = inhalt(() => Navigator.of(context).pop());
    final feld = Container(
      constraints: BoxConstraints(minWidth: anker.width > mindestens ? anker.width : mindestens, maxWidth: breite ?? 340, maxHeight: g.height * (breite == null ? .7 : .94)),
      decoration: BoxDecoration(color: F.kopf, border: Border.all(color: F.kante), borderRadius: rund(8), boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 36, offset: Offset(0, 12))]),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(5),
        child: Material(type: MaterialType.transparency, child: breite == null ? IntrinsicWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kinder)) : SizedBox(width: breite, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kinder))),
      ),
    );
    return CustomSingleChildLayout(delegate: _Lage(anker), child: FocusScope(autofocus: true, child: feld));
  }
}

class _Lage extends SingleChildLayoutDelegate {
  final Rect r;
  const _Lage(this.r);
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => BoxConstraints.loose(Size(c.maxWidth - 16, c.maxHeight - 16));
  @override
  Offset getPositionForChild(Size g, Size k) => Offset(r.left.clamp(8, (g.width - k.width - 8).clamp(8, double.infinity)), (r.bottom + 4).clamp(8, (g.height - k.height - 8).clamp(8, double.infinity)));
  @override
  bool shouldRelayout(_Lage a) => a.r != r;
}

// ---- Dialog
/// Dialograhmen mit Titel, Schliessen-Knopf, Inhalt zum Rollen und fester Knopfleiste.
class Dialograhmen extends StatelessWidget {
  final String titel;
  final String? text, fehler;
  final List<Widget> kinder, knoepfe;
  final bool breit;
  const Dialograhmen(this.titel, {super.key, this.text, this.fehler, this.kinder = const [], this.knoepfe = const [], this.breit = false});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            label: titel,
            explicitChildNodes: true,
            child: Container(
              constraints: BoxConstraints(maxWidth: breit ? 780 : 560),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: F.karte, borderRadius: rund(10), boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 60, offset: Offset(0, 20))]),
              foregroundDecoration: BoxDecoration(border: Border.all(color: F.kante), borderRadius: rund(10)),
              child: Material(
                type: MaterialType.transparency,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
                    child: Row(children: [
                      Expanded(child: Text(titel, style: schrift(17, F.t1, fett, 1.35))),
                      const SizedBox(width: 12),
                      Knopf(tr('Schließen'), symbol: 'x', klein: true, onTap: () => Navigator.of(context).pop()),
                    ]),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (text != null) Text(text!, style: schrift(12.5, F.t3, FontWeight.w400, 1.45)),
                        ...kinder,
                        if (fehler != null) Padding(padding: const EdgeInsets.only(top: 10), child: Semantics(liveRegion: true, child: Text(fehler!, style: schrift(14, F.rot)))),
                      ]),
                    ),
                  ),
                  if (knoepfe.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: const BoxDecoration(color: F.kopf, border: Border(top: BorderSide(color: F.linie))),
                      child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: knoepfe),
                    ),
                ]),
              ),
            ),
          ),
        ),
      );
}

Future<void> zeigeDialog(BuildContext c, Widget dialog) => showDialog<void>(context: c, barrierColor: const Color(0x9E000000), barrierLabel: tr('Dialog schließen'), builder: (_) => dialog);

Knopf abbrechen(BuildContext c, [String? text]) => Knopf(text ?? tr('Abbrechen'), onTap: () => Navigator.of(c).pop());

/// Feld mit Beschriftung darueber, fuer Dialoge.
class Beschriftet extends StatelessWidget {
  final String name;
  final Widget feld;
  const Beschriftet(this.name, this.feld, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [Text(name, style: schrift(13, F.t2)), const SizedBox(height: 4), feld]);
}

/// Gleich breite Spalten, so viele wie passen.
class Raster extends StatelessWidget {
  final List<Widget> kinder;
  final double mindestens, abstand, zeilen;
  final int? spalten;
  const Raster(this.kinder, {super.key, this.mindestens = 150, this.abstand = 14, this.zeilen = 10, this.spalten});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, g) {
        final n = spalten ?? ((g.maxWidth + abstand) / (mindestens + abstand)).floor().clamp(1, kinder.isEmpty ? 1 : kinder.length);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < kinder.length; i += n) ...[
            if (i > 0) SizedBox(height: zeilen),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var j = i; j < i + n; j++) ...[if (j > i) SizedBox(width: abstand), Expanded(child: j < kinder.length ? kinder[j] : const SizedBox())],
              ]),
            ),
          ],
        ]);
      });
}

/// Mehrzeiliges Textfeld oder Vorschau.
class Textblock extends StatelessWidget {
  final TextEditingController regler;
  final String name;
  final String? leertext;
  final bool nurLesen;
  final double hoehe;
  const Textblock(this.regler, {super.key, required this.name, this.leertext, this.nurLesen = false, this.hoehe = 170});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: SizedBox(
          height: hoehe,
          child: Semantics(
            label: name,
            child: TextField(
              controller: regler,
              readOnly: nurLesen,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              style: schrift(13),
              decoration: InputDecoration(
                filled: true, fillColor: F.tief, hintText: leertext, hintMaxLines: 6, hintStyle: schrift(13, F.t3), contentPadding: const EdgeInsets.all(9), //
                enabledBorder: OutlineInputBorder(borderRadius: rund(6), borderSide: const BorderSide(color: F.kante)), focusedBorder: OutlineInputBorder(borderRadius: rund(6), borderSide: const BorderSide(color: F.blau, width: 2)),
              ),
            ),
          ),
        ),
      );
}

/// Einzeiliges Textfeld.
class Textzeile extends StatelessWidget {
  final TextEditingController regler;
  final String name;
  final String? leertext;
  final bool autofokus;
  final int? laenge;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFertig;
  const Textzeile(this.regler, {super.key, required this.name, this.leertext, this.autofokus = false, this.laenge, this.onChanged, this.onFertig});
  @override
  Widget build(BuildContext context) => _Rahmen(
        kind: (f) => Center(
            child: Semantics(
          label: name,
          child: TextField(
            controller: regler,
            focusNode: f,
            autofocus: autofokus,
            maxLines: 1,
            inputFormatters: [if (laenge != null) LengthLimitingTextInputFormatter(laenge)],
            style: schrift(14, F.t1, FontWeight.w400, 1.3),
            cursorHeight: 16,
            decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: leertext, hintStyle: schrift(14, F.t3, FontWeight.w400, 1.3), contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6)),
            onChanged: onChanged,
            onEditingComplete: onFertig,
          ),
        )),
      );
}

/// Wahlliste in Dialogen: Punkt oder Bild, Name, Erklaerung.
class Wahlfeld extends StatelessWidget {
  final String name, text;
  final String? bauform;
  final bool gewaehlt, autofokus;
  final VoidCallback onTap;
  const Wahlfeld(this.name, this.text, {super.key, this.bauform, required this.gewaehlt, this.autofokus = false, required this.onTap});
  @override
  Widget build(BuildContext context) => Taste(
        onTap: onTap,
        gewaehlt: gewaehlt,
        autofokus: autofokus,
        radius: 7,
        bau: (_, ueber) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: gewaehlt ? Color.alphaBlend(F.ton, F.karte) : ueber ? F.feld : F.kopf, border: Border.all(color: gewaehlt ? F.blau : ueber ? F.kante : F.linie), borderRadius: rund(7)),
          child: Row(children: [
            if (bauform != null)
              FormBild(bauform!)
            else
              Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gewaehlt ? F.blau : F.stark, width: gewaehlt ? 5 : 1.5))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(name, style: schrift(14, F.t1, mittel)), Text(text, style: schrift(12.5, F.t2, FontWeight.w400, 1.35))]),
            ),
          ]),
        ),
      );
}

/// Kleines Feld mit Name, Wert und Einheit.
class Wertfeld extends StatelessWidget {
  final String name, wert, einheit;
  final bool gross;
  const Wertfeld(this.name, this.wert, this.einheit, {super.key, this.gross = false});
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$name: $wert $einheit',
        excludeSemantics: true,
        child: Container(
          padding: gross ? EdgeInsets.symmetric(horizontal: schmal(context) ? 8 : 12, vertical: 10) : EdgeInsets.symmetric(horizontal: schmal(context) ? 7 : 9, vertical: 7),
          decoration: BoxDecoration(color: gross ? F.karte : F.tief, border: Border.all(color: F.linie), borderRadius: rund(gross ? 8 : 6)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: schrift(gross && schmal(context) ? 11.5 : 12, F.t2, FontWeight.w400, 1.35)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(TextSpan(text: wert, children: [if (einheit.isNotEmpty) TextSpan(text: ' $einheit', style: schrift(gross ? 13 : 12, F.t2))]), maxLines: 1, style: schrift(gross ? 20 : 15, F.t1, fett, 1.25)),
            ),
          ]),
        ),
      );
}

/// Kaestchen mit Text zum An- und Abschalten.
class Hakenfeld extends StatelessWidget {
  final String text;
  final String? name;
  final bool an;
  final VoidCallback onTap;
  const Hakenfeld(this.text, this.an, this.onTap, {super.key, this.name});
  @override
  Widget build(BuildContext context) => Taste(
        name: name ?? text,
        gewaehlt: an,
        onTap: onTap,
        bau: (_, ueber) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Kaestchen(an), const SizedBox(width: 8), Flexible(child: Text(text, style: schrift(14, ueber ? F.t1 : F.t2)))]),
        ),
      );
}

class Kaestchen extends StatelessWidget {
  final bool an;
  const Kaestchen(this.an, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(color: an ? F.blau : F.tief, border: Border.all(color: an ? F.blau : F.stark, width: 1.5), borderRadius: rund(4)),
        child: an ? const CustomPaint(painter: _Haken()) : null,
      );
}

class _Haken extends CustomPainter {
  const _Haken();
  @override
  void paint(Canvas c, Size s) => c.drawPath(
      Path()
        ..moveTo(s.width * .2, s.height * .52)
        ..lineTo(s.width * .42, s.height * .74)
        ..lineTo(s.width * .8, s.height * .28),
      Paint()
        ..color = F.aufBlau
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
  @override
  bool shouldRepaint(_Haken a) => false;
}
