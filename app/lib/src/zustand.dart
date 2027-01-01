/// Zustand der App: Entwuerfe mit Verlauf, Auswahl und Einstellungen. Jede Aenderung laeuft ueber [App.aendere].
library;

import 'dart:async';
import 'dart:convert';

import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'ansichten.dart';
import 'beschriftung.dart';
import 'modell.dart';
import 'treibersuche.dart';
import 'update.dart';

final class Eintrag {
  String text, stand;
  final String? taste;
  DateTime zeit;
  Eintrag(this.text, this.stand, {this.taste, DateTime? zeit}) : zeit = zeit ?? DateTime.now();
}

/// Verlauf eines Entwurfs, [stelle] zeigt auf den aktuellen Stand.
final class Verlauf {
  List<Eintrag> liste;
  int stelle;
  Verlauf(this.liste, [this.stelle = 0]);
}

/// Kurze Meldung, [zurueck] macht den Schritt rueckgaengig.
typedef Meldung = ({String text, VoidCallback? zurueck});

/// Geloeschter Entwurf mit allem, was zum Zurueckholen noetig ist.
typedef Geloescht = ({Json entwurf, Verlauf verlauf, int stelle, bool imVergleich});

class App extends ChangeNotifier {
  App(this.datenbank, {this.sichere, this.sichereAuswahl, this.sichereFavoriten, this.holeRelease, this.auswahl = const Treiberauswahl()}) {
    verbindeKern();
    _anfang();
  }

  /// Rechenbare Treiber aus der mitgelieferten Datenbank.
  final List<TreiberEintrag> datenbank;
  final Future<void> Function(String)? sichere;
  final Future<void> Function(Treiberauswahl)? sichereAuswahl;

  /// Welche Treiber die automatische Suche nimmt. Liegt in einer eigenen Datei, die auch `ohd` und der MCP-Server lesen.
  Treiberauswahl auswahl;

  /// Lieblingstreiber, ebenfalls gemeinsam mit `ohd` und dem MCP-Server. Das Sichern liest die Datei neu und aendert sie dann.
  Favoriten favoriten = const Favoriten();
  final Future<Favoriten> Function(Favoriten Function(Favoriten))? sichereFavoriten;
  Future<void> _favoritenkette = Future.value();
  int _favoritenOffen = 0;

  /// Die Treiberliste zeigt nur Favoriten.
  bool nurFavoriten = false;

  /// Treiber im direkten Vergleich und das Diagramm dazu.
  List<String> treibervergleich = [];

  /// Mehr Kurven lassen sich nicht auseinanderhalten.
  static const hoechstensVergleich = 6;
  String treiberansicht = 'spl';
  List<TreiberEintrag> get vergleichstreiber {
    final da = {for (final t in treiber) if (treibervergleich.contains(t.id)) t.id: t};
    return [for (final k in treibervergleich) ?da[k]];
  }
  final rechner = Rechenspeicher();

  /// Eingaben und Ergebnis der letzten Treibersuche in dieser Sitzung.
  Suchstand? suchstand;

  List<Json> entwuerfe = [];
  Map<String, Verlauf> verlaeufe = {};
  List<Json> eigeneTreiber = [];
  String aktuell = '', seite = 'design', reiter = 'slider', ansicht = 'spl', vergleichAnsicht = 'spl', suche = '', treiberwahl = '';

  /// Zweites Diagramm unter dem ersten, leer = keins. [probeAnsicht] gehoert zur Vorschau auf der Treiberseite.
  String zweite = '', probeAnsicht = 'spl';

  /// Was die Treiberliste zeigt: HiFi, PA oder leer fuer beide.
  String treiberbereich = '';
  int bereich = 2, glaettung = 0;
  double zoll = 0;
  (String, bool) sortierung = ('zoll', true);
  Json? festgehalten;
  List<String> vergleich = [];
  Json luft = {'c': 343, 'rho': 1.205};
  Map<String, bool> offen = {};

  /// Gewaehlte Sprache, leer = wie das System.
  String sprache = '';

  /// Beim Start auf GitHub nach einer neuen Version sehen. [holeRelease] liefert die Antwort, null ohne Internet oder ohne Release.
  bool updateHinweis = true;
  final Future<String?> Function()? holeRelease;

  /// Die neue Version, sobald eine gefunden ist.
  Release? update;

  /// Geloeschte Entwuerfe dieser Sitzung, der letzte zuerst zurueck.
  final papierkorb = <Geloescht>[];

  /// Loeschen war der letzte Schritt, "Rueckgaengig" holt dann den Entwurf zurueck.
  bool _geradeGeloescht = false;

  final meldung = ValueNotifier<Meldung?>(null);
  final speicherFehler = ValueNotifier<bool>(false);
  Timer? _meldungsUhr, _sicherUhr;

  static App von(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppUmgebung>()!.notifier!;
  static App lese(BuildContext c) => c.getInheritedWidgetOfExactType<AppUmgebung>()!.notifier!;

  // ---- Anfang, Laden, Sichern
  List<TreiberEintrag> get treiber => [for (final j in eigeneTreiber) TreiberEintrag.eigen(j), ...datenbank];
  TreiberEintrag treiberNach(String modell) => datenbank.firstWhere((t) => t.name == modell, orElse: () => datenbank.first);

  void _anfang() {
    final a = neuerEntwurf(tr('Basshorn 15 Zoll'), 'horn', treiberNach('15LEX1600ND').drv),
        b = neuerEntwurf(tr('Reflexbox 12 Zoll'), 'br', treiberNach('12NDL88ND').drv, masse: {'vb': 60, 'np': 2, 'd': 10, 'lp': 12}),
        // ausgelegt auf 37 Hz, im Bass auf 2 dB glatt (PH1)
        c = neuerEntwurf(tr('Paraflex 18 Zoll'), 'ph', treiberNach('18SW115ND').drv, masse: {
          'a0': 392, 'art': 1, 's6': 617, 'l5': 37, 's8': 561, 'l6': 119, 's9': 1091, 'l7': 56, //
          'segs': [for (final (s, l) in const [(894, 21), (1105, 26), (1441, 38), (2339, 51)]) <String, dynamic>{'s': s, 'l': l, 'form': 'par'}],
        });
    entwuerfe = [a, b, c];
    verlaeufe = {for (final d in entwuerfe) d['id']: Verlauf([Eintrag(tr('Anfang'), jsonEncode(d))])};
    eigeneTreiber = [];
    aktuell = a['id'];
    seite = 'design';
    reiter = 'slider';
    ansicht = vergleichAnsicht = probeAnsicht = 'spl';
    zweite = '';
    suche = treiberbereich = '';
    nurFavoriten = false;
    treibervergleich = [];
    treiberansicht = 'spl';
    treiberwahl = treiberNach('12NDL88ND').id;
    bereich = 0;
    glaettung = 0;
    zoll = 0;
    sortierung = ('zoll', true);
    festgehalten = null;
    vergleich = [for (final d in entwuerfe) d['id']];
    luft = {'c': 343, 'rho': 1.205};
    offen = {};
    papierkorb.clear();
    suchstand = null;
    _geradeGeloescht = false;
  }

  String alsText() => jsonEncode({
        'v': 1, 'entwuerfe': entwuerfe, 'aktuell': aktuell, 'seite': seite, 'reiter': reiter, 'ansicht': ansicht, 'zweite': zweite, 'vergleichAnsicht': vergleichAnsicht, 'bereich': bereich, //
        'glaettung': glaettung, 'zoll': zoll, 'treiberbereich': treiberbereich, 'nurFavoriten': nurFavoriten, 'treibervergleich': treibervergleich, 'treiberansicht': treiberansicht, 'sortierung': [sortierung.$1, sortierung.$2], 'treiberwahl': treiberwahl, 'festgehalten': festgehalten, 'vergleich': vergleich,
        'luft': luft, 'offen': offen, 'eigeneTreiber': eigeneTreiber, 'sprache': sprache, 'updateHinweis': updateHinweis,
        'verlaeufe': {
          for (final e in verlaeufe.entries)
            e.key: {'stelle': e.value.stelle, 'liste': [for (final x in e.value.liste) {'t': x.text, 's': x.stand}]},
        },
      });

  /// Gesicherten Zustand uebernehmen. false, wenn er nicht lesbar ist, dann bleibt der Anfang.
  bool lade(String text) {
    try {
      final o = jsonDecode(text) as Json, es = [for (final d in o['entwuerfe'] as List) auffuellen(d as Json)];
      if (o['v'] != 1) return false;
      for (final d in es) rein(d);
      final vs = <String, Verlauf>{};
      for (final d in es) {
        final v = (o['verlaeufe'] as Map)[d['id']], l = [for (final x in (v?['liste'] ?? const []) as List) Eintrag(x['t'], x['s'])];
        vs[d['id']] = l.isEmpty ? Verlauf([Eintrag(tr('Anfang'), jsonEncode(d))]) : Verlauf(l, (v['stelle'] as int).clamp(0, l.length - 1));
      }
      final eigene = [for (final t in o['eigeneTreiber'] as List) t as Json];
      for (final t in eigene) TreiberEintrag.eigen(t);
      T wahl<T>(Object? x, Iterable<T> gibt, T sonst) => gibt.contains(x) ? x as T : sonst;
      entwuerfe = es;
      verlaeufe = vs;
      eigeneTreiber = eigene;
      aktuell = wahl(o['aktuell'], es.map((d) => d['id'] as String), es.firstOrNull?['id'] as String? ?? '');
      seite = wahl(o['seite'], const ['design', 'cmp', 'drv', 'set'], 'design');
      reiter = wahl(o['reiter'], const ['slider', 'all', 'filter', 'verlauf'], 'slider');
      ansicht = wahl(o['ansicht'], ansichten.keys, 'spl');
      zweite = wahl(o['zweite'], ansichten.keys, '');
      vergleichAnsicht = wahl(o['vergleichAnsicht'], ansichten.keys.where((k) => !bilder.contains(k) && !mehrlinig.contains(k)), 'spl');
      bereich = wahl(o['bereich'], [for (var i = 0; i < bereiche.length; i++) i], 2);
      glaettung = wahl(o['glaettung'], const [0, 6, 12], 0);
      zoll = (o['zoll'] as num).toDouble();
      treiberbereich = wahl(o['treiberbereich'], const ['', ...bereichsnamen], '');
      nurFavoriten = o['nurFavoriten'] == true;
      treibervergleich = [for (final x in (o['treibervergleich'] ?? const []) as List) if (x is String) x];
      treiberansicht = wahl(o['treiberansicht'], hauptansichten, 'spl');
      sortierung = (o['sortierung'][0], o['sortierung'][1]);
      treiberwahl = o['treiberwahl'];
      festgehalten = o['festgehalten'] == null ? null : auffuellen(o['festgehalten']);
      vergleich = [for (final x in o['vergleich'] as List) if (verlaeufe.containsKey(x)) x as String];
      luft = o['luft'];
      sprache = wahl(o['sprache'], sprachen.keys, '');
      updateHinweis = o['updateHinweis'] != false;
      offen = {for (final e in (o['offen'] as Map).entries) e.key as String: e.value as bool};
      papierkorb.clear();
      _geradeGeloescht = false;
      for (final d in entwuerfe) {
        if (!_passeNamenAn(d)) continue;
        final v = verlaeufe[d['id']]!;
        v.liste[v.stelle].stand = jsonEncode(d);
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _melde([bool sichern = true]) {
    notifyListeners();
    if (!sichern || sichere == null) return;
    _sicherUhr?.cancel();
    _sicherUhr = Timer(const Duration(milliseconds: 400), sichereJetzt);
  }

  Future<void> sichereJetzt() async {
    _sicherUhr?.cancel();
    try {
      await sichere?.call(alsText());
      speicherFehler.value = false;
    } catch (_) {
      speicherFehler.value = true;
    }
  }

  void sage(String text, {bool rueckgaengig = false, VoidCallback? zurueck}) {
    meldung.value = (text: text, zurueck: zurueck ?? (rueckgaengig ? this.zurueck : null));
    _meldungsUhr?.cancel();
    _meldungsUhr = Timer(Duration(milliseconds: zurueck == null ? 4500 : 10000), () => meldung.value = null);
  }

  void meldungWeg() {
    _meldungsUhr?.cancel();
    meldung.value = null;
  }

  @override
  void dispose() {
    _meldungsUhr?.cancel();
    _sicherUhr?.cancel();
    super.dispose();
  }

  // ---- Entwuerfe
  /// Ohne Entwurf gibt es [entwurf], [verlauf] und [ergebnis] nicht.
  bool get leer => entwuerfe.isEmpty;
  Json get entwurf => entwuerfe.firstWhere((d) => d['id'] == aktuell, orElse: () => entwuerfe.first);
  Verlauf get verlauf => verlaeufe[entwurf['id']]!;
  Ergebnis get ergebnis => rechner.kennzahlen(entwurf);

  /// Womit sich die Kennzahlen vergleichen: der festgehaltene Entwurf, sonst der letzte Stand, der anders rechnet.
  Json? get vergleichsstand {
    if (festgehalten != null) return festgehalten;
    final v = verlauf, k = rechenschluessel(entwurf);
    for (var i = v.stelle - 1; i >= 0; i--) {
      final d = auffuellen(jsonDecode(v.liste[i].stand));
      if (rechenschluessel(d) != k) return d;
    }
    return null;
  }

  Json? mitId(String id) => entwuerfe.where((d) => d['id'] == id).firstOrNull;
  Color? farbeVon(String id, List<Color> farben) => farben[entwuerfe.indexWhere((d) => d['id'] == id) % farben.length];

  void _ersetze(Json neu) => entwuerfe[entwuerfe.indexWhere((d) => d['id'] == aktuell)] = neu;

  void _trageEin(Json d, String text, String? taste) {
    _geradeGeloescht = false;
    final v = verlaeufe[d['id']]!, s = jsonEncode(d);
    if (v.liste[v.stelle].stand == s) return;
    final o = v.liste[v.stelle], jetzt = DateTime.now();
    // Gleicher Regler hintereinander ergibt einen Eintrag
    if (taste != null && o.taste == taste && v.stelle == v.liste.length - 1 && jetzt.difference(o.zeit).inSeconds < 4) {
      o
        ..text = text
        ..stand = s
        ..zeit = jetzt;
    } else {
      v.liste = [...v.liste.take(v.stelle + 1), Eintrag(text, s, taste: taste)];
      if (v.liste.length > 40) v.liste.removeAt(1);
      v.stelle = v.liste.length - 1;
    }
  }

  /// Aktuellen Entwurf aendern. Laesst er sich danach nicht rechnen, bleibt der alte Stand und der Grund kommt zurueck.
  String? aendere(String text, void Function(Json) tun, {String? taste}) {
    if (leer) return tr('Leg zuerst einen Entwurf an.');
    final neu = kopie(entwurf) as Json;
    try {
      tun(neu);
      rechner.kennzahlen(neu);
    } catch (e) {
      return fehlertext(e);
    }
    _ersetze(neu);
    _trageEin(neu, text, taste);
    _melde();
    return null;
  }

  /// Wie [aendere], ein Fehler erscheint als Meldung.
  bool versuche(String text, void Function(Json) tun, {String? taste, bool rueckgaengig = false, String? fertig}) {
    final f = aendere(text, tun, taste: taste);
    if (f != null) {
      sage(f);
    } else if (fertig != null) {
      sage(fertig, rueckgaengig: rueckgaengig);
    }
    return f == null;
  }

  void holeStand(int i) {
    final v = verlauf;
    if (i < 0 || i >= v.liste.length) return;
    _geradeGeloescht = false;
    v.stelle = i;
    final d = auffuellen(jsonDecode(v.liste[i].stand))..['id'] = aktuell;
    _passeNamenAn(d);
    _ersetze(d);
    _melde();
  }

  bool get kannZurueck => _geradeGeloescht || !leer && verlauf.stelle > 0;
  bool get kannVor => !leer && verlauf.stelle < verlauf.liste.length - 1;
  void zurueck() {
    if (_geradeGeloescht) return holeGeloeschten();
    if (seite != 'design' || !kannZurueck) return;
    meldungWeg();
    holeStand(verlauf.stelle - 1);
  }

  void vor() {
    if (seite == 'design' && kannVor) holeStand(verlauf.stelle + 1);
  }

  void waehle(String id) {
    aktuell = id;
    seite = 'design';
    _melde();
  }

  void nimmAuf(Json d) {
    _geradeGeloescht = false;
    entwuerfe.add(d);
    verlaeufe[d['id']] = Verlauf([Eintrag(tr('Anfang'), jsonEncode(d))]);
    aktuell = d['id'];
    if (seite == 'cmp') {
      vergleich.add(d['id']);
    } else {
      seite = 'design';
      if (vergleich.length < 6) vergleich.add(d['id']);
    }
    _melde();
  }

  void neu(String typ) {
    final name = _freierName(typ);
    final Json d;
    if (leer) {
      final t = treiber.firstWhere((t) => t.id == treiberwahl, orElse: () => treiberNach('12NDL88ND'));
      d = neuerEntwurf(name, typ, t.drv, luft: luft)..['src'] = _herkunft(t);
    } else {
      d = neuerEntwurf(name, typ, entwurf['drv'], luft: luft)..['src'] = kopie(entwurf['src']);
    }
    nimmAuf(d);
    sage(tr('„{0}“ angelegt', [name]));
  }

  /// Name der Bauform, bei Bedarf mit Nummer. [ausser] zaehlt nicht als vergeben.
  String _freierName(String typ, [Object? ausser]) => _freierText(formName(typ), ausser);
  String _freierText(String n, [Object? ausser]) {
    var name = n, i = 2;
    while (entwuerfe.any((d) => d['id'] != ausser && d['name'] == name)) name = '$n ${i++}';
    return name;
  }

  /// Bauform, deren automatischen Namen [name] traegt, gleich in welcher Sprache er entstanden ist.
  static String? _formAusName(String name) {
    final kopie = trAlle(kopieVorlage, ['']);
    for (var weiter = true; weiter;) {
      weiter = false;
      for (final k in kopie) if (name.endsWith(k)) (name, weiter) = (name.substring(0, name.length - k.length), true);
    }
    name = name.replaceFirst(RegExp(r' \d+$'), '');
    return bauformen.keys.where((k) => trAlle(bauformen[k]!).contains(name)).firstOrNull;
  }

  /// Traegt ein Entwurf noch den automatischen Namen einer anderen Bauform, bekommt er den passenden. Selbst vergebene Namen bleiben.
  bool _passeNamenAn(Json d) {
    final name = '${d['name']}', form = _formAusName(name);
    if (form == null || form == d['type'] || verlaeufe[d['id']]!.liste.any((e) => trAlle(umbenanntVorlage, [name]).contains(e.text))) return false;
    d['name'] = _freierName(d['type'], d['id']);
    return true;
  }

  static const umbenanntVorlage = 'Umbenannt in „{0}“', kopieVorlage = '{0} (Kopie)';
  static String umbenannt(String name) => tr(umbenanntVorlage, [name]);

  void dupliziere() {
    if (leer) return;
    final d = kopie(entwurf) as Json;
    d['id'] = neueId();
    d['name'] = tr(kopieVorlage, [d['name']]);
    nimmAuf(d);
    sage(tr('Kopie angelegt'));
  }

  /// Loescht den Entwurf [id], ohne Angabe den aktuellen. Es darf auch der letzte sein.
  void loesche([String? id]) {
    id ??= aktuell;
    final i = entwuerfe.indexWhere((d) => d['id'] == id);
    if (i < 0) return;
    final weg = (entwurf: entwuerfe.removeAt(i), verlauf: verlaeufe.remove(id)!, stelle: i, imVergleich: vergleich.remove(id));
    papierkorb.add(weg);
    _geradeGeloescht = true;
    if (aktuell == id) aktuell = leer ? '' : entwuerfe[i.clamp(0, entwuerfe.length - 1)]['id'];
    _melde();
    sage(tr('„{0}“ gelöscht', [weg.entwurf['name']]), zurueck: () => holeGeloeschten(weg));
  }

  /// Holt einen geloeschten Entwurf samt Verlauf an seine alte Stelle zurueck, ohne Angabe den letzten.
  void holeGeloeschten([Geloescht? welcher]) {
    final g = welcher ?? papierkorb.lastOrNull;
    if (g == null || !papierkorb.remove(g)) return;
    final id = g.entwurf['id'] as String;
    entwuerfe.insert(g.stelle.clamp(0, entwuerfe.length), g.entwurf);
    verlaeufe[id] = g.verlauf;
    if (g.imVergleich) vergleich.add(id);
    aktuell = id;
    if (papierkorb.isEmpty) _geradeGeloescht = false;
    meldungWeg();
    _melde();
  }

  void wechsleTyp(String t) {
    if (leer || entwurf['type'] == t) return;
    versuche(tr('Typ: {0}', [formName(t)]), (d) {
      d['type'] = t;
      _passeNamenAn(d);
    });
  }

  static Json _herkunft(TreiberEintrag t) => herkunftDatenblatt()..updateAll((_, v) => t.eigen ? 'e' : v);

  static void _setzeTreiber(Json d, TreiberEintrag t) {
    final o = d['drv'] as Json;
    d['drv'] = {...kopie(t.drv) as Json, 'n': o['n'], 'wiring': o['wiring']};
    d['src'] = _herkunft(t);
    auffuellen(d);
  }

  /// Der aktuelle Entwurf mit dem Treiber [t], nur zum Ansehen. null, wenn er sich so nicht rechnen laesst.
  Json? probeMit(TreiberEintrag t) => probe((d) => _setzeTreiber(d, t));

  /// Der aktuelle Entwurf nach [tun], ohne ihn zu aendern.
  Json? probe(void Function(Json) tun) {
    final d = kopie(entwurf) as Json;
    try {
      tun(d);
      rechner.kennzahlen(d);
      return d;
    } catch (_) {
      return null;
    }
  }

  void setzeTreiber(TreiberEintrag t) {
    final ok = versuche(tr('Treiber: {0}', [t.name]), (d) => _setzeTreiber(d, t), fertig: tr('{0} eingesetzt', [t.name]), rueckgaengig: true);
    if (ok) stelle(() => seite = 'design');
  }

  /// Fund der Treibersuche als neuer Entwurf, mit den Datenblattwerten des Treibers.
  void nimmTreffer(TreiberEintrag t, Json fund) {
    final d = auffuellen(kopie(fund) as Json), name = _freierText('${formName(d['type'])} ${t.name}');
    d
      ..['name'] = name
      ..['drv'] = {...kopie(t.drv) as Json, 'n': fund['drv']['n'], 'wiring': fund['drv']['wiring']}
      ..['src'] = _herkunft(t);
    auffuellen(d);
    seite = 'design';
    nimmAuf(d);
    sage(tr('„{0}“ angelegt', [name]));
  }

  void luftAufAlle() {
    for (final d in entwuerfe) {
      (d['env'] as Json).addAll(luft);
      _trageEin(d, tr('Luftwerte geändert'), null);
    }
    _melde();
    sage(tr('Für alle Entwürfe übernommen'));
  }

  bool inSuche(TreiberEintrag t) => !t.eigen && auswahl.nimmt(t.id, t.hersteller, t.bereiche);

  Future<void> waehleFuerSuche(Treiberauswahl neu) async {
    auswahl = neu;
    notifyListeners();
    try {
      await sichereAuswahl?.call(neu);
    } catch (_) {
      sage(tr('Die Auswahl für die automatische Suche ließ sich nicht speichern.'));
    }
  }

  /// Uebernimmt, was `ohd` oder ein KI-Assistent inzwischen geaendert hat.
  void auswahlGelesen(Treiberauswahl neu) {
    auswahl = neu;
    notifyListeners();
  }

  void zumVergleich(List<TreiberEintrag> l) => stelle(() => treibervergleich = {for (final t in vergleichstreiber) t.id, for (final t in l) t.id}.take(hoechstensVergleich).toList());
  void ausVergleich(TreiberEintrag t) => stelle(() => treibervergleich = [for (final k in treibervergleich) if (k != t.id) k]);

  bool istFavorit(TreiberEintrag t) => favoriten.hat(t.id);

  /// Favoriten, die es in der App gibt, in der Reihenfolge, in der sie dazukamen.
  List<TreiberEintrag> get favoritenliste {
    final da = {for (final t in treiber) if (istFavorit(t)) t.id: t};
    return [for (final k in favoriten.liste.keys) ?da[k]];
  }

  void schalteFavorit(TreiberEintrag t) {
    final an = !istFavorit(t);
    aendereFavoriten((f) => an ? f.mit(t.id, t.eigen ? t.alsEigener(t.name) : null) : f.ohne(t.id));
  }

  /// Gilt sofort, gespeichert wird der Reihe nach.
  void aendereFavoriten(Favoriten Function(Favoriten) tun) {
    favoriten = tun(favoriten);
    notifyListeners();
    final sichern = sichereFavoriten;
    if (sichern == null) return;
    _favoritenOffen++;
    _favoritenkette = _favoritenkette.then((_) async {
      try {
        final neu = await sichern(tun);
        if (_favoritenOffen == 1) favoriten = neu;
      } catch (_) {
        sage(tr('Die Favoriten ließen sich nicht speichern.'));
      }
      _favoritenOffen--;
      notifyListeners();
    });
  }

  void favoritenGelesen(Favoriten neu) {
    if (_favoritenOffen > 0) return;
    favoriten = neu;
    notifyListeners();
  }

  void loescheEigenen(TreiberEintrag t) {
    if (istFavorit(t)) aendereFavoriten((f) => f.ohne(t.id));
    stelle(() {
      eigeneTreiber.removeWhere((j) => j['name'] == t.name);
      treibervergleich = [for (final k in treibervergleich) if (k != t.id) k];
      treiberwahl = treiber.first.id;
    });
    sage(tr('Eigener Treiber gelöscht'));
  }

  void allesZuruecksetzen() {
    final eigene = [for (final t in favoritenliste) if (t.eigen) t.id];
    if (eigene.isNotEmpty) aendereFavoriten((f) => eigene.fold(f, (f, k) => f.ohne(k)));
    _anfang();
    rechner.leere();
    _melde();
    sage(tr('Zurückgesetzt'));
  }

  /// Sprache wechseln, leer = wie das System. Namen und Verlauf bleiben, wie sie sind.
  void waehleSprache(String kennung) {
    meldungWeg();
    sprache = kennung;
    setzeSprache(kennung);
    _melde();
  }

  Future<void> sucheUpdate() async {
    if (!updateHinweis) return;
    final r = neueresRelease(await holeRelease?.call(), version);
    if (r == null || !updateHinweis) return;
    update = r;
    _melde(false);
  }

  void stelleUpdateHinweis(bool an) {
    updateHinweis = an;
    if (!an) update = null;
    _melde();
    if (an) unawaited(sucheUpdate());
  }

  /// Einstellung der Oberflaeche aendern.
  void stelle(void Function() tun) {
    tun();
    _melde();
  }
}

class AppUmgebung extends InheritedNotifier<App> {
  const AppUmgebung({super.key, required App app, required super.child}) : super(notifier: app);
}
