/// Dialoge fuer Entwuerfe, Dateien und eigene Treiber.
library;

import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'beschriftung.dart';
import 'modell.dart';
import 'zustand.dart';

/// Datei waehlen und als Text lesen. Alte Dateien sind oft nicht in UTF-8 geschrieben.
Future<({String name, String text})?> waehleDatei(List<String> endungen) async {
  final f = await openFile(acceptedTypeGroups: [XTypeGroup(label: tr('Dateien'), extensions: endungen), XTypeGroup(label: tr('Alle Dateien'))]);
  if (f == null) return null;
  if (await f.length() > 4000000) throw Fehler(tr('Die Datei ist größer als 4 MB.'));
  final b = await f.readAsBytes();
  try {
    return (name: f.name, text: utf8.decode(b));
  } on FormatException {
    return (name: f.name, text: latin1.decode(b));
  }
}

Future<void> kopiere(App a, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  a.sage(tr('Kopiert'));
}

String dateiname(String s) {
  final n = s.replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}_ -]', unicode: true), '').trim();
  return n.isEmpty ? tr('Entwurf') : n;
}

/// Ja-Nein-Frage vor Schritten, die etwas loeschen.
class FrageDialog extends StatelessWidget {
  final String titel, text, ja;
  final VoidCallback tun;
  const FrageDialog(this.titel, this.text, this.ja, this.tun, {super.key});
  @override
  Widget build(BuildContext context) => Dialograhmen(titel, text: text, knoepfe: [
        abbrechen(context, tr('Behalten')),
        Knopf(ja, art: Art.schlecht, onTap: () {
          Navigator.of(context).pop();
          tun();
        }),
      ]);
}

class NeuDialog extends StatefulWidget {
  const NeuDialog({super.key});
  @override
  State<NeuDialog> createState() => _NeuDialogState();
}

class _NeuDialogState extends State<NeuDialog> {
  String _t = 'closed';
  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Neuer Entwurf'), text: tr('Womit willst du anfangen? Den Typ kannst du später jederzeit wechseln.'), kinder: [
        for (final e in bauformen.entries) Padding(padding: const EdgeInsets.only(top: 6), child: Wahlfeld(tr(e.value), tr(erklaerung[e.key]!), bauform: e.key, gewaehlt: e.key == _t, autofokus: e.key == _t, onTap: () => setState(() => _t = e.key))),
      ], knoepfe: [
        abbrechen(context),
        Knopf(tr('Anlegen'), art: Art.haupt, onTap: () {
          Navigator.of(context).pop();
          App.lese(context).neu(_t);
        }),
      ]);
}

/// Alle Bauformen, die nicht in der Leiste stehen.
class BauformDialog extends StatelessWidget {
  const BauformDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.von(context), t = a.entwurf['type'];
    return Dialograhmen(tr('Weitere Bauformen'), breit: true, kinder: [
      for (final (g, l) in gruppen) ...[
        Padding(padding: const EdgeInsets.only(top: 14, bottom: 8), child: Text(tr(g), style: schrift(13, F.t2, fett))),
        Raster([
          for (final k in l)
            Wahlfeld(formName(k), tr(erklaerung[k]!), bauform: k, gewaehlt: k == t, autofokus: k == t, onTap: () {
              Navigator.of(context).pop();
              a.wechsleTyp(k);
            }),
        ], mindestens: 300, abstand: 6, zeilen: 6),
      ],
      Hinweis(tr('Noch nicht dabei: {0}.', [tr(geplant)]), rand: EdgeInsets.only(top: 14)),
    ]);
  }
}

class UmbenennenDialog extends StatefulWidget {
  const UmbenennenDialog({super.key});
  @override
  State<UmbenennenDialog> createState() => _UmbenennenDialogState();
}

class _UmbenennenDialogState extends State<UmbenennenDialog> {
  late final _t = () {
    final n = '${App.lese(context).entwurf['name']}';
    return TextEditingController.fromValue(TextEditingValue(text: n, selection: TextSelection(baseOffset: 0, extentOffset: n.length)));
  }();
  String? _fehler;
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _ok() {
    final n = _t.text.trim();
    if (n.isEmpty) return setState(() => _fehler = tr('Der Name darf nicht leer sein.'));
    App.lese(context).versuche(App.umbenannt(n), (d) => d['name'] = n);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Umbenennen'),
      fehler: _fehler,
      kinder: [const SizedBox(height: 10), Textzeile(_t, name: tr('Name'), autofokus: true, laenge: 60, onFertig: _ok)],
      knoepfe: [abbrechen(context), Knopf(tr('Übernehmen'), art: Art.haupt, onTap: _ok)]);
}

// ---- Oeffnen
const _beispiel = '''Comment = Beispielhorn
|RADIATION, SOURCE AND MOUTH PARAMETER VALUES:
Ang = 2.0 x Pi
Eg = 2.83
Rg = 0.00
|HORN PARAMETER VALUES:
S1 = 350.00
S2 = 900.00
Con = 90.00
F12 = 0.00
S2 = 900.00
S3 = 3200.00
Exp = 140.00
F23 = 0.00
|TRADITIONAL DRIVER PARAMETER VALUES:
Sd = 530.00
Bl = 21.00
Cms = 1.50E-04
Rms = 4.50
Mmd = 80.00
Le = 1.20
Re = 5.30
Nd = 1
|CHAMBER PARAMETER VALUES:
Vrc = 35.00
Lrc = 0.00
Vtc = 1200.00
|MAXIMUM SPL PARAMETER VALUES:
Vamp = 60
Pmax = 700
Xmax = 8.0''';

/// Gemeinsames fuer Dialoge, die Text aus einer Datei oder der Zwischenablage nehmen.
mixin _Textquelle<W extends StatefulWidget> on State<W> {
  final text = TextEditingController();
  String? fehler;
  String name = '';
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> hole(List<String> endungen) async {
    try {
      final f = await waehleDatei(endungen);
      if (f == null || !mounted) return;
      setState(() {
        text.text = f.text;
        name = f.name;
        fehler = null;
      });
    } catch (e) {
      if (mounted) setState(() => fehler = fehlertext(e));
    }
  }

  Widget dateiknopf(List<String> endungen) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          Knopf(tr('Datei wählen'), symbol: 'open', autofokus: true, onTap: () => hole(endungen)),
          const SizedBox(width: 12),
          Expanded(child: Text(name.isEmpty ? tr('Oder den Inhalt unten einfügen') : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: schrift(13, name.isEmpty ? F.t3 : F.t1))),
        ]),
      );
}

class OeffnenDialog extends StatefulWidget {
  const OeffnenDialog({super.key});
  @override
  State<OeffnenDialog> createState() => _OeffnenDialogState();
}

class _OeffnenDialogState extends State<OeffnenDialog> with _Textquelle {
  void _ok() {
    final a = App.lese(context);
    try {
      final (entwurf: d, :hinweise) = oeffne(text.text);
      Navigator.of(context).pop();
      a.nimmAuf(d);
      a.sage(tr('„{0}“ geöffnet. {1}', [d['name'], hinweise.join(' ')]).trim());
    } catch (e) {
      setState(() => fehler = fehlertext(e));
    }
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Datei öffnen'),
      text: tr('Hornresp-Exportdatei (.txt) oder ein Entwurf aus dieser App (.json). Gelesen werden alle Bauformen dieser App, auch Dämmstoff, die genauere Schwingspule, Filter und Weiche.'),
      fehler: fehler,
      kinder: [dateiknopf(const ['txt', 'json']), Textblock(text, name: tr('Dateiinhalt'), leertext: tr('Inhalt der Datei'))],
      knoepfe: [Knopf(tr('Beispiel einsetzen'), onTap: () => setState(() => text.text = _beispiel.replaceFirst('Beispielhorn', tr('Beispielhorn')))), abbrechen(context), Knopf(tr('Öffnen'), art: Art.haupt, onTap: _ok)]);
}

class MessungDialog extends StatefulWidget {
  /// Beim Oeffnen eine Impedanz vorschlagen statt eines Pegels?
  final bool impedanz;
  const MessungDialog({super.key, this.impedanz = false});
  @override
  State<MessungDialog> createState() => _MessungDialogState();
}

class _MessungDialogState extends State<MessungDialog> with _Textquelle {
  late bool _z = widget.impedanz;
  @override
  Future<void> hole(List<String> endungen) async {
    await super.hole(endungen);
    // Bei diesen Endungen ist klar, was drinsteht
    final e = name.toLowerCase();
    if (mounted && (e.endsWith('.zma') || e.endsWith('.frd'))) setState(() => _z = e.endsWith('.zma'));
  }

  void _ok() {
    final a = App.lese(context);
    try {
      final p = leseKurve(text.text, impedanz: _z), n = name.isEmpty ? tr('Messung') : name.replaceFirst(RegExp(r'\.\w+$'), '');
      Navigator.of(context).pop();
      // Steht das passende Diagramm schon da, bleibt die Ansicht
      if (a.ansicht != (_z ? 'z' : 'spl') && a.zweite != (_z ? 'z' : 'spl')) a.ansicht = _z ? 'z' : 'spl';
      a.versuche(_z ? tr('Impedanzmessung geladen') : tr('Messung geladen'), (d) => d[_z ? 'measz' : 'meas'] = <String, dynamic>{'name': n, 'pts': p, if (!_z) 'off': 0}, fertig: tr('{0} Messpunkte geladen', [p.length]));
    } catch (e) {
      setState(() => fehler = fehlertext(e));
    }
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Messung laden'),
      text: _z
          ? tr('Eine Textdatei mit Frequenz und Ohm je Zeile, auf Wunsch mit Phase, zum Beispiel ein ZMA-Export aus REW oder DATS.')
          : tr('Eine Textdatei mit Frequenz und Pegel je Zeile, zum Beispiel ein FRD-Export aus REW.'),
      fehler: fehler,
      kinder: [
        const SizedBox(height: 12),
        Segment([(false, tr('Pegel')), (true, tr('Impedanz'))], _z, (v) => setState(() => _z = v), gleichBreit: true),
        dateiknopf(const ['frd', 'zma', 'txt', 'csv', 'dat']),
        Textblock(text, name: tr('Messdaten'), leertext: _z ? tr('Zum Beispiel\n20  8,5  35\n25  14,2  41\n31,5  38,0  12') : tr('Zum Beispiel\n20  78,5\n25  83,1\n31,5  88,0')),
      ],
      knoepfe: [abbrechen(context), Knopf(tr('Laden'), art: Art.haupt, onTap: _ok)]);
}

// ---- Exportieren
List<(String, String, String, String)> get exportArten => [
  ('frd', tr('Pegelkurve (FRD)'), tr('Für VituixCAD und REW'), '.frd'),
  ('zma', tr('Impedanzkurve (ZMA)'), tr('Für VituixCAD'), '.zma'),
  ('csv', tr('Alle Kurven (.csv)'), tr('Für Tabellen, Semikolon und Dezimalkomma'), '.csv'),
  ('hr', tr('Hornresp-Datei (.txt)'), tr('Zum Einlesen in Hornresp'), '_hornresp.txt'),
  ('aks', tr('AKABAK-Skript (.aks)'), tr('Für AKABAK 2'), '.aks'),
  ('json', tr('Entwurf (.json)'), tr('Lässt sich hier wieder öffnen'), '.json'),
];

({String text, String hinweis}) exportText(Json d, String art) {
  if (art == 'json') return (text: alsDatei(d), hinweis: '');
  if (art != 'hr' && art != 'aks') return (text: kurvenDatei(d, art), hinweis: '');
  final r = art == 'hr' ? schreibeHornresp(rein(d)) : schreibeAkabak(rein(d));
  return (text: r.text, hinweis: r.hinweise.join(' '));
}

class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key});
  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  String _art = 'frd', _hinweis = '';
  String? _fehler, _inhalt;
  final _vorschau = TextEditingController();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inhalt == null && _fehler == null) _waehle('frd');
  }

  @override
  void dispose() {
    _vorschau.dispose();
    super.dispose();
  }

  void _waehle(String art) {
    _art = art;
    _fehler = _inhalt = null;
    _hinweis = '';
    try {
      final r = exportText(App.lese(context).entwurf, art);
      _inhalt = r.text;
      _hinweis = r.hinweis;
    } catch (e) {
      _fehler = fehlertext(e);
    }
    final zeilen = (_inhalt ?? '').split('\n');
    _vorschau.text = zeilen.length > 60 ? tr('{0}\n… {1} weitere Zeilen', [zeilen.take(60).join('\n'), zeilen.length - 60]) : zeilen.join('\n');
  }

  Future<void> _speichere() async {
    final a = App.lese(context), nav = Navigator.of(context), name = '${dateiname('${a.entwurf['name']}')}${exportArten.firstWhere((x) => x.$1 == _art).$4}';
    try {
      final ort = await getSaveLocation(suggestedName: name);
      if (ort == null) return;
      // Hornresp und AKABAK lesen keine UTF-8-Zeichen
      final b = _art == 'hr' || _art == 'aks' ? latin1.encode(_inhalt!.replaceAll(RegExp(r'[^\x00-\xFF]'), '?')) : utf8.encode(_inhalt!);
      await XFile.fromData(Uint8List.fromList(b), name: name).saveTo(ort.path);
      nav.pop();
      a.sage(tr('Gespeichert'));
    } catch (_) {
      a.sage(tr('Nicht gespeichert. „Kopieren“ geht immer.'));
    }
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Exportieren'), fehler: _fehler, kinder: [
        const SizedBox(height: 6),
        Raster([for (final (k, n, t, _) in exportArten) Wahlfeld(n, t, gewaehlt: k == _art, autofokus: k == _art, onTap: () => setState(() => _waehle(k)))], mindestens: 240, abstand: 6, zeilen: 6),
        Textblock(_vorschau, name: tr('Vorschau'), nurLesen: true),
        if (_hinweis.isNotEmpty) Hinweis(_hinweis, rand: const EdgeInsets.only(top: 10)),
      ], knoepfe: [
        abbrechen(context),
        Knopf(tr('Kopieren'), symbol: 'copy', onTap: _inhalt == null ? null : () => kopiere(App.lese(context), _inhalt!)),
        Knopf(tr('Speichern'), art: Art.haupt, onTap: _inhalt == null ? null : _speichere),
      ]);
}

// ---- Eigener Treiber
typedef _Feld = (String, String, String, int);
List<_Feld> get _grund => [('zoll', tr('Größe'), tr('Zoll'), 1), ('re', 'Re', 'Ω', 2), ('le', 'Le', 'mH', 2), ('bl', 'Bl', 'Tm', 2), ('mmd', 'Mmd', 'g', 1), ('cms', 'Cms', 'mm/N', 4), ('rms', 'Rms', 'kg/s', 2), ('sd', 'Sd', 'cm²', 0), ('xmax', 'Xmax', 'mm', 1), ('pe', tr('Belastbarkeit'), 'W', 0)];
List<_Feld> get _ts => [('zoll', tr('Größe'), tr('Zoll'), 1), ('re', 'Re', 'Ω', 2), ('le', 'Le', 'mH', 2), ('fs', 'Fs', 'Hz', 1), ('qms', 'Qms', '', 2), ('qes', 'Qes', '', 3), ('vas', 'Vas', 'L', 1), ('sd', 'Sd', 'cm²', 0), ('xmax', 'Xmax', 'mm', 1), ('pe', tr('Belastbarkeit'), 'W', 0)];

class EigenerTreiberDialog extends StatefulWidget {
  final TreiberEintrag start;
  final bool bearbeite;
  const EigenerTreiberDialog(this.start, {super.key, this.bearbeite = false});
  @override
  State<EigenerTreiberDialog> createState() => _EigenerTreiberDialogState();
}

class _EigenerTreiberDialogState extends State<EigenerTreiberDialog> {
  bool _tsArt = false;
  String? _fehler;
  late final _name = TextEditingController(text: widget.start.name);

  /// Genaue Werte. Im Feld steht die gerundete Zahl; nur wenn sie sich aendert, gilt die eingetippte.
  late final _wert = <String, double>{'zoll': widget.start.zoll, for (final k in const ['re', 'le', 'bl', 'mmd', 'cms', 'rms', 'sd', 'xmax', 'pe']) k: widget.start.w(k)};
  final _feld = <String, TextEditingController>{};
  final _gezeigt = <String, String>{};
  List<_Feld> get _liste => _tsArt ? _ts : _grund;
  late final Json _luft = App.lese(context).luft;
  double get _c => (_luft['c'] as num).toDouble();
  double get _rho => (_luft['rho'] as num).toDouble();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_feld.isEmpty) _fuelle();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final f in _feld.values) f.dispose();
    super.dispose();
  }

  void _fuelle() {
    for (final (k, _, _, n) in _liste) {
      final s = _wert[k] == null ? '' : knapp(_wert[k]!, n);
      _gezeigt[k] = s;
      (_feld[k] ??= TextEditingController()).text = s;
    }
  }

  /// Felder lesen. Bei Thiele-Small-Werten rechnet der Kern-Umkehrweg Bl, Masse, Nachgiebigkeit und Verluste aus.
  void _lies() {
    var neu = false;
    for (final (k, n, _, _) in _liste) {
      if (_feld[k]!.text == _gezeigt[k]) continue;
      final v = lies(_feld[k]!.text);
      if (v == null || !(v > 0 || k == 'le' && v == 0)) throw Fehler(tr('{0} muss eine Zahl größer als null sein.', [n]));
      _wert[k] = v;
      neu |= const {'re', 'fs', 'qms', 'qes', 'vas', 'sd'}.contains(k);
    }
    if (_tsArt && neu) {
      final t = ausThieleSmall(re: _wert['re']!, fs: _wert['fs']!, qms: _wert['qms']!, qes: _wert['qes']!, vas: _wert['vas']!, sd: _wert['sd']!, c: _c, rho: _rho);
      if (!(t.mmd > 0)) throw Fehler(tr('Mit diesen Werten bliebe keine Membranmasse übrig. Prüfe Fs, Vas und Sd.'));
      _wert.addAll({'bl': t.bl, 'mmd': t.mmd, 'cms': t.cms, 'rms': t.rms});
    }
  }

  void _wechsle(bool ts) => setState(() {
        try {
          _lies();
          _fehler = null;
          _tsArt = ts;
          if (ts) {
            final t = thieleSmall(_wert, c: _c, rho: _rho);
            _wert.addAll({'fs': t.fs, 'qms': t.qms, 'qes': t.qes, 'vas': t.vas});
          }
          _fuelle();
        } catch (e) {
          _fehler = fehlertext(e);
        }
      });

  void _ok() {
    final a = App.lese(context), n = kurz(_name.text.trim(), 40), alt = widget.bearbeite ? widget.start.name : null;
    try {
      if (n.isEmpty) throw Fehler(tr('Der Treiber braucht einen Namen.'));
      if (n != alt && a.eigeneTreiber.any((j) => j['name'] == n)) throw Fehler(tr('Diesen Namen gibt es schon.'));
      _lies();
      final t = TreiberEintrag(n, '', _wert['zoll']!, null, {..._wert});
      // Der Kern prueft die Grenzen
      final p = neuerEntwurf(n, 'closed', {...t.drv, 'label': n}..removeWhere((k, _) => const {'zoll', 'fs', 'qms', 'qes', 'vas'}.contains(k)));
      rein(p);
      Navigator.of(context).pop();
      a.stelle(() {
        a.eigeneTreiber.removeWhere((j) => j['name'] == alt);
        a.eigeneTreiber.insert(0, t.alsEigener(n));
        a.treiberwahl = 'eigen:$n';
        if (alt != null) a.treibervergleich = [for (final k in a.treibervergleich) k == 'eigen:$alt' ? 'eigen:$n' : k];
        a.suche = '';
        a.zoll = 0;
        a.nurFavoriten = false;
      });
      if (alt != null && a.favoriten.hat('eigen:$alt')) a.aendereFavoriten((f) => f.ersetzt('eigen:$alt', 'eigen:$n', t.alsEigener(n)));
      a.sage(tr('„{0}“ gespeichert', [n]));
    } catch (e) {
      setState(() => _fehler = fehlertext(e));
    }
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(widget.bearbeite ? tr('Treiber bearbeiten') : tr('Eigener Treiber'), fehler: _fehler, kinder: [
        const SizedBox(height: 4),
        Segment([(false, tr('Grundwerte')), (true, 'Thiele-Small')], _tsArt, _wechsle),
        Hinweis(_tsArt ? tr('Die Werte aus dem Datenblatt. Bl, Masse und Nachgiebigkeit rechnet die App daraus aus.') : tr('Mmd ist die bewegte Masse ohne Luft. Steht im Datenblatt nur Mms, nimm „Thiele-Small“.')),
        Beschriftet(tr('Name'), Textzeile(_name, name: tr('Name'), laenge: 40)),
        const SizedBox(height: 10),
        Raster([for (final (k, n, e, _) in _liste) Beschriftet(n, Zahlkasten(_feld[k]!, e, name: n))]),
      ], knoepfe: [
        abbrechen(context),
        Knopf(tr('Speichern'), art: Art.haupt, onTap: _ok),
      ]);
}
