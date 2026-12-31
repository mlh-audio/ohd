/// Entwuerfe fuer die Oberflaeche: anlegen, Regler, Kennzahlen, Hinweise, Dateien. Gerechnet wird alles in horn_kern.
library;

import 'dart:convert';
import 'dart:math' as m;

import 'package:horn_kern/horn_kern.dart';

import 'sprache.dart';

export 'sprache.dart';


// ---- Zahlen und Texte
String fmt(num? v, [int d = 1]) {
  if (v == null || !v.isFinite) return '–';
  final x = v.abs() < .5 * m.pow(10, -d) ? 0.0 : v.toDouble();
  return x.toStringAsFixed(d).replaceFirst('.', aktiveSprache.value.dezimal).replaceFirst('-', '−');
}

/// Eingetippte Zahl mit Komma oder Punkt, null wenn unlesbar.
double? lies(String s) {
  final v = double.tryParse(s.trim().replaceAll(RegExp(r'\s'), '').replaceAll('−', '-').replaceFirst(',', '.'));
  return v != null && v.isFinite ? v : null;
}

/// Wie viele Nachkommastellen (hoechstens [d]) die Zahl wirklich hat.
int stellen(num v, int d) {
  var n = 0;
  while (n < d && (v * m.pow(10, n) - (v * m.pow(10, n)).round()).abs() > 1e-6) n++;
  return n;
}

String knapp(num v, [int d = 1]) => fmt(v, stellen(v, d));

/// Wort oder Name aus dem Kern, dort ohne Umlaute geschrieben, in der aktiven Sprache.
String kernwort(String s) => tr(deutscheMeldung(s));

/// Die Meldungen des Kerns kommen schon uebersetzt an, siehe [uebersetzer].
String fehlertext(Object e) => e is Fehler ? e.text : e is FormatException ? tr('Die Datei ist beschädigt.') : tr('Das hat nicht geklappt: {0}', [e]);

/// Ganze Zahlen ohne ".0" ablegen, damit gleiche Entwuerfe gleich aussehen.
num glatt(num v) => v == v.roundToDouble() && v.abs() < 1e15 ? v.round() : v;

dynamic lese(Json d, String pfad) {
  dynamic o = d;
  for (final k in pfad.split('.')) o = o is List ? o[int.parse(k)] : o[k];
  return o;
}

void setzeWert(Json d, String pfad, Object v) {
  final t = pfad.split('.'), k = t.removeLast();
  final o = t.isEmpty ? d : lese(d, t.join('.')), w = v is num ? glatt(v) : v;
  o is List ? o[int.parse(k)] = w : o[k] = w;
}

double hole(Json d, String pfad) => (lese(d, pfad) as num).toDouble();
Json block(Json d) => d[d['type']] as Json;
List<dynamic> segmente(Json d, [String liste = 'segs']) => (block(d)[liste] ?? const []) as List;

// ---- Entwurf. In der App hat er die Bloecke aller Bauformen, damit beim Wechseln nichts verloren geht.
var _nr = DateTime.now().microsecondsSinceEpoch % 1000000000;
String neueId() => 'e${_nr++}';

const herkunftNamen = {'d': 'Datenblatt', 'r': 'gerechnet', 'g': 'gemessen', 's': 'geschätzt', 'e': 'eigener Wert', 'i': 'aus Datei'};
const herkunftFolge = ['d', 'g', 's', 'e', 'r'];
Json herkunftDatenblatt() => {'drv.re': 'd', 'drv.le': 'd', 'drv.bl': 'd', 'drv.sd': 'd', 'drv.xmax': 'd', 'drv.pe': 'd', 'drv.mmd': 'r', 'drv.cms': 'r', 'drv.rms': 'r'};

/// Fehlende Bloecke und Felder mit Standardwerten auffuellen.
Json auffuellen(Json d) {
  void dazu(Json o, Map<String, Feld> f) {
    for (final e in f.entries) if (o[e.key] == null && e.value.standard != null) o[e.key] = e.value.standard;
  }

  for (final e in typen.entries) {
    final b = d.putIfAbsent(e.key, () => <String, dynamic>{}) as Json;
    dazu(b, e.value.felder);
    dazu(b, typZusatz[e.key] ?? const {});
    if (e.value.segs != null && b['segs'] == null) b['segs'] = standardSegs(e.value.segs!);
    if (e.value.segs2 != null && b['segs2'] == null) b['segs2'] = standardSegs(e.value.segs2!);
  }
  final env = d.putIfAbsent('env', () => <String, dynamic>{}) as Json, drv = d['drv'] as Json;
  dazu(env, envFelder);
  dazu(env, envZusatz);
  dazu(drv, drvFelder);
  dazu(drv, drvZusatz);
  drv.putIfAbsent('wiring', () => 'parallel');
  drv.putIfAbsent('label', () => tr('Treiber aus Datei'));
  final f = neuerFilter(), alt = env['filter'];
  if (alt is Map) for (final k in alt.keys) f[k as String] = f[k] is Map && alt[k] is Map ? <String, dynamic>{...f[k] as Map, ...alt[k] as Map} : alt[k];
  env['filter'] = f;
  env['passiv'] ??= <dynamic>[];
  d['src'] ??= <String, dynamic>{};
  d['id'] ??= neueId();
  return d;
}

Json neuerEntwurf(String name, String typ, Json drv, {Json? masse, Json? luft}) {
  final d = auffuellen({'name': name, 'type': typ, 'drv': kopie(drv), 'src': herkunftDatenblatt()});
  if (masse != null) block(d).addAll(masse);
  if (luft != null) (d['env'] as Json).addAll(luft);
  return d;
}

/// Gepruefter Entwurf, nur mit dem Block seiner Bauform. Damit rechnet der Kern.
Json rein(Json d) => pruefe({'name': d['name'], 'type': d['type'], 'drv': d['drv'], 'env': d['env'], d['type'] as String: d[d['type']]});

/// Alles, was die Kurven beeinflusst, als Schluessel.
String rechenschluessel(Json d) => jsonEncode([d['type'], d[d['type']], d['drv'], d['env']]);

double summeLaenge(Json d, [String liste = 'segs']) => segmente(d, liste).fold(0.0, (a, s) => a + (s['l'] as num));

// ---- Regler
final class Regler {
  final String vorlage, id, einheit;
  final List<Object?> _werte;
  final double min, max, schritt;
  final double Function(Json) wert;
  final void Function(Json, double) setze;
  const Regler(this.vorlage, this.id, this.min, this.max, this.schritt, this.einheit, this.wert, this.setze, [this._werte = const []]);
  String get name => tr(vorlage, _werte);
  double raste(double v) => double.parse(((v / schritt).round() * schritt).toStringAsFixed(3));
}

Regler _p(String name, String pfad, double min, double max, double schritt, String einheit, [List<Object?> werte = const []]) =>
    Regler(name, pfad, min, max, schritt, einheit, (d) => hole(d, pfad), (d, v) => setzeWert(d, pfad, v), werte);

/// Muendung setzen: alle Abschnitte wachsen im gleichen Verhaeltnis mit.
void _setzeMund(Json x, double v) {
  final l = x['segs'] as List, a0 = (x['a0'] as num).toDouble(), e = (l.last['s'] as num).toDouble();
  for (var i = 0; i < l.length; i++) {
    final s = l[i]['s'] as num, w = i == l.length - 1 || e == a0 ? v : (a0 * m.pow(s / a0, m.log(v / a0) / m.log(e / a0))).roundToDouble();
    l[i]['s'] = glatt(w.isFinite ? w : v);
  }
}

void _setzeLaenge(Json x, double v) {
  final l = x['segs'] as List;
  double r(num y) => (y * 10).round() / 10;
  final q = v / l.fold<num>(0, (a, s) => a + (s['l'] as num));
  for (final s in l) s['l'] = glatt(r((s['l'] as num) * q));
  final rest = v - l.fold<num>(0, (a, s) => a + (s['l'] as num));
  l.last['l'] = glatt(r((l.last['l'] as num) + rest));
}

List<Regler> _horn(String t, double mn, double mx, double l0, double l1, [String mund = 'Mündung']) => [
      Regler(mund, '$t.mund', mn, mx, 50, 'cm²', (d) => ((d[t]['segs'] as List).last['s'] as num).toDouble(), (d, v) => _setzeMund(d[t], v)),
      Regler('Länge', '$t.laenge', l0, l1, 2, 'cm', (d) => (d[t]['segs'] as List).fold(0.0, (a, s) => a + (s['l'] as num)), (d, v) => _setzeLaenge(d[t], v)),
    ];

String _kammername(String t, int k) => k == familie[t]!.$1.$1 ? 'Kammer {0} (vor der Membran)' : k == familie[t]!.$1.$2 ? 'Kammer {0} (hinter der Membran)' : 'Kammer {0}';

final regler = <String, List<Regler>>{
  'closed': [_p('Volumen', 'closed.vb', 10, 300, 1, 'L')],
  'br': [_p('Volumen', 'br.vb', 20, 400, 1, 'L'), _p('Port-Durchmesser', 'br.d', 5, 25, .5, 'cm'), _p('Portlänge', 'br.lp', 1, 60, .5, 'cm')],
  'bp': [_p('Kammer hinten', 'bp.vr', 10, 250, 1, 'L'), _p('Kammer vorn', 'bp.vf', 10, 250, 1, 'L'), _p('Port-Durchmesser', 'bp.d', 5, 25, .5, 'cm'), _p('Portlänge', 'bp.lp', 1, 60, .5, 'cm')],
  'tl': [_p('Fläche am Treiber', 'tl.a0', 200, 3000, 25, 'cm²'), ..._horn('tl', 150, 3000, 80, 400, 'Öffnung')],
  'horn': [..._horn('horn', 800, 8000, 80, 450), _p('Hals', 'horn.a0', 100, 1200, 10, 'cm²'), _p('Rückkammer', 'horn.vrc', 5, 250, 1, 'L')],
  'th': [..._horn('th', 800, 6000, 120, 450), _p('Anfang', 'th.a0', 100, 1500, 10, 'cm²')],
  'pm': [_p('Volumen', 'pm.vb', 10, 300, 1, 'L'), _p('Fläche Passivmembran', 'pm.sp', 50, 2000, 10, 'cm²'), _p('Masse Passivmembran', 'pm.mmp', 10, 1500, 5, 'g')],
  'od': [..._horn('od', 800, 8000, 80, 450), _p('Anfang', 'od.a0', 100, 1500, 10, 'cm²'), _p('Rückkammer', 'od.vrc', 5, 250, 1, 'L')],
  'ch': [..._horn('ch', 500, 6000, 60, 450, 'Mündung vorn'), _p('Rückkammer', 'ch.vrc', 0, 150, 1, 'L'), _p('Anfang Horn hinten', 'ch.a5', 100, 1500, 10, 'cm²')],
  'ph': [..._horn('ph', 500, 5000, 80, 450), _p('Anfang', 'ph.a0', 100, 1500, 10, 'cm²'), _p('Kammerlänge hinten', 'ph.l5', 5, 120, 1, 'cm'), _p('Weg hinten', 'ph.l6', 10, 300, 1, 'cm')],
  'pf': [_p('Kurzer Weg (vorn)', 'pf.ls', 20, 160, 1, 'cm'), _p('Langer Weg (hinten)', 'pf.ll', 120, 400, 2, 'cm'), _p('Kammer', 'pf.vc', 5, 100, 1, 'L'), _p('Mündung', 'pf.sm', 800, 5000, 50, 'cm²')],
  for (final t in familie.keys)
    t: [
      for (final k in kammern(t)) _p(_kammername(t, k), '$t.v$k', 5, 300, 1, 'L', [k]),
      for (final i in familie[t]!.$2.keys.toList()..sort()) ...[_p('Kanal {0} Fläche', '$t.a$i', 20, 1200, 5, 'cm²', [i]), _p('Kanal {0} Länge', '$t.l$i', 1, 100, 1, 'cm', [i])],
    ],
};

// ---- Kennzahlen
final _raster = logRaster(15, 400, 170);

final class Ergebnis {
  final Kurven kurven;
  final Kennzahlen z;

  /// Maximalpegel bei 50 Hz und groesster Hub der Passivmembran (mm).
  final double max50;
  final double? hubPassiv;
  const Ergebnis(this.kurven, this.z, this.max50, this.hubPassiv);
}

double _bei(Kurven k, List<double> y, double f) {
  final x = k.f;
  if (f <= x.first) return y.first;
  for (var i = 1; i < x.length; i++) if (x[i] >= f) return y[i - 1] + m.log(f / x[i - 1]) / m.log(x[i] / x[i - 1]) * (y[i] - y[i - 1]);
  return y.last;
}

Ergebnis kennwerte(Json r, [List<double>? raster]) {
  final k = kurven(r, raster ?? _raster), z = kennzahlen(r, k);
  if (!z.bezug.isFinite || !z.zMin.isFinite) throw Fehler(tr('Mit diesen Werten kommt keine Kurve heraus.'));
  return Ergebnis(k, z, _bei(k, k.splMax, 50), r['type'] == 'pm' ? k.hubPm.reduce(m.max) : null);
}

/// Auffaelligkeiten als (Titel, Erklaerung).
List<(String, String)> auffaelligkeiten(Json r, Ergebnis e) {
  final h = <(String, String)>[], z = e.z, k = e.kurven, typ = r['type'] as String, b = r[typ] as Map;
  for (final (_, i, cm) in zuKurzeTraktrix(r)) h.add((tr('Traktrix in Abschnitt {0} ist zu kurz', [i]), tr('Zwischen diesen Flächen braucht sie mindestens {0} cm. Gerechnet wird eine gestauchte Form.', [fmt(cm, 0)])));
  if (z.zMin < 3) h.add((tr('Impedanz fällt auf {0} Ω', [fmt(z.zMin)]), tr('Bei {0} Hz. Prüfe, ob deine Endstufe das aushält.', [fmt(z.zMinF, 0)])));
  final i = k.f.indexWhere((f) => f >= (z.f3 ?? 40));
  if (i >= 0 && k.grenze[i] == 0) h.add((tr('Der Hub begrenzt schon bei {0} Hz', [fmt(k.f[i], 0)]), tr('Dort sind höchstens {0} V möglich, dann ist Xmax erreicht. Ein Hochpass knapp darunter hilft.', [fmt(k.uMax[i], 0)])));
  if ((typ == 'br' || typ == 'bp' || familie.containsKey(typ)) && z.vMax > 17) {
    h.add((tr('Luft im Port wird {0} m/s schnell', [fmt(z.vMax, 0)]), tr('Bei vollem Pegel um {0} Hz. Ab etwa 17 m/s wird es hörbar, ein größerer Port hilft.', [fmt(z.vMaxF, 0)])));
  }
  if (z.f3 == null) h.add((tr('Keine untere Grenze gefunden'), tr('Der Pegel fällt im berechneten Bereich nicht um 3 dB ab.')));
  if (e.hubPassiv != null) h.add((tr('Passivmembran bewegt sich bis {0} mm', [fmt(e.hubPassiv, 0)]), tr('In eine Richtung, bei vollem Pegel. Vergleiche das mit dem erlaubten Hub im Datenblatt.')));
  if (zahl(b, 'zu') > 0 && zahl(b, 'vrc') > 0 && !(zahl(b, 'pa') > 0)) {
    h.add((tr('Die Rückkammer ist außer Betrieb'), tr('Bei geschlossener Mündung strahlt die Rückseite frei, sonst käme kein Schall heraus. Mit einem Port in der Rückkammer rechnet die App sie mit.')));
  }
  if (zahl(b, 'fr') > 0 && !(zahl(b, 'lrc') > 0)) h.add((tr('Dämmstoff in der Kammer ist geschätzt'), tr('Die Kammer ist als Würfel angenommen. Im Kanal ist der Dämmstoff gegen Hornresp geprüft.')));
  return h;
}

// ---- Abschnitte: Grenzfrequenz und Laenge
double? grenzF(num a, Map s, double c) => grenzfrequenz(a / 1e4, (s['s'] as num) / 1e4, (s['l'] as num).toDouble(), s['form'], t: zahl(s, 't', .6), c: c);

/// Laenge (cm), bei der der Abschnitt die Grenzfrequenz [f] hat. Sie ist umgekehrt proportional zur Laenge.
double? grenzL(num a, Map s, double f, double c) {
  final jetzt = grenzF(a, s, c);
  return jetzt == null || f <= 0 ? null : jetzt * (s['l'] as num) / f;
}

// ---- Treiber
/// Thiele-Small-Werte zurueck in Grundwerte, mit derselben Luftlast wie im Kern.
({double bl, double mmd, double cms, double rms}) ausThieleSmall({required double re, required double fs, required double qms, required double qes, required double vas, required double sd, double c = 343, double rho = 1.205}) {
  final a = sd / 1e4, w = 2 * m.pi * fs, cms = vas / 1000 / (rho * c * c * a * a), mms = 1 / (w * w * cms), luft = 8 / 3 * rho * m.pow(m.sqrt(a / m.pi), 3);
  double r(double x) => double.parse(x.toStringAsPrecision(5));
  return (bl: r(m.sqrt(w * mms * re / qes)), mmd: r((mms - luft) * 1000), cms: r(cms * 1000), rms: r(w * mms / qms));
}

/// Eintrag der Treiberseite, aus der Datenbank oder selbst angelegt.
final class TreiberEintrag {
  final String name, hersteller, quelle;
  final double zoll;
  final num? ohm;
  final Json drv;
  final bool eigen;
  final Datenblatt? _blatt;
  TreiberEintrag(this.name, this.hersteller, this.zoll, this.ohm, this.drv, {this.eigen = false, this._blatt, this.quelle = ''});

  /// Was am Datenblatt auffaellt, in der aktiven Sprache.
  List<String> get hinweise => [if (_blatt case final b?) for (final h in b.drv()['quelle']['hinweise'] as List) '$h'.replaceFirst('${b.id}: ', '')];

  /// Die Quelle, wie sie in der Datenbank steht, nur mit uebersetzten Seitenangaben.
  String get quellentext => {'gedruckte Seite': tr('gedruckte Seite'), 'PDF-Seite': tr('PDF-Seite'), 'Katalog': tr('Katalog'), 'Übersicht': tr('Übersicht')}.entries.fold(quelle, (q, e) => q.replaceAll(e.key, e.value));

  factory TreiberEintrag.eigen(Json j) => TreiberEintrag(j['name'], '', (j['zoll'] as num).toDouble(), null, {
        'label': j['name'], for (final k in const ['re', 'le', 'bl', 'mmd', 'cms', 'rms', 'sd', 'xmax', 'pe']) k: j[k], 'n': 1, 'wiring': 'parallel', //
      }, eigen: true);
  String get id => eigen ? 'eigen:$name' : '$hersteller $name';

  /// HiFi, PA, Car-HiFi, Instrumente. Leer bei eigenen Treibern.
  List<String> get bereiche => _blatt?.bereiche ?? const [];
  Json alsEigener(String neu) => {'name': neu, 'zoll': zoll, for (final k in const ['re', 'le', 'bl', 'mmd', 'cms', 'rms', 'sd', 'xmax', 'pe']) k: drv[k]};
  double w(String k) => zahl(drv, k);
}

List<TreiberEintrag> ausDatenbank(Treiberdb db) => [
      for (final t in db.alle)
        if (t.rechenbar && t.d['Größe (Zoll)'] is num)
          () {
            final drv = t.drv(), q = drv['quelle'] as Json;
            return TreiberEintrag('${t.d['Modell']}', '${t.d['Hersteller']}', (t.d['Größe (Zoll)'] as num).toDouble(), t.d['Nennimpedanz (Ohm)'] as num?, drv,
                quelle: q['text'], blatt: t);
          }(),
    ];

// ---- Dateien
/// Entwurfsdatei, auch fuer `ohd` und den MCP-Server.
String alsDatei(Json d) => const JsonEncoder.withIndent(' ').convert({...rein(d), 'src': d['src'], if (d['meas'] != null) 'meas': d['meas']});

/// Entwurfsdatei (JSON) oder Hornresp-Export oeffnen.
({Json entwurf, List<String> hinweise}) oeffne(String text) {
  final t = text.replaceFirst('\uFEFF', '').trim();
  if (t.isEmpty) throw Fehler(tr('Wähle eine Datei oder füge den Inhalt ein.'));
  if (!t.startsWith('{')) {
    final r = leseHornresp(t, rohr: false, endstufe: true), d = auffuellen(kopie(r.entwurf));
    d['src'] = <String, dynamic>{for (final k in herkunftDatenblatt().keys) k: 'i'};
    kennwerte(rein(d));
    return (entwurf: d, hinweise: r.hinweise);
  }
  final o = jsonDecode(t) as Map, q = (o['design'] is Map ? o['design'] : o) as Map;
  if (!typen.containsKey(q['type'])) throw Fehler(tr('Das ist kein Entwurf aus dieser App.'));
  final r = pruefe(q);
  kennwerte(r);
  final d = auffuellen(r..remove('format')), src = q['src'], me = q['meas'];
  if (src is Map) d['src'] = <String, dynamic>{for (final e in src.entries) if (herkunftNamen.containsKey(e.value)) '${e.key}': e.value};
  if (me is Map && me['pts'] is List && (me['pts'] as List).every((p) => p is List && p.length == 2 && p.every((x) => x is num))) {
    d['meas'] = <String, dynamic>{'name': '${me['name'] ?? tr('Messung')}', 'pts': kopie(me['pts']), 'off': me['off'] is num ? me['off'] : 0};
  }
  d['name'] = kurz('${d['name']}', 60);
  return (entwurf: d, hinweise: const []);
}

String kurz(String s, int n) => String.fromCharCodes(s.runes.take(n));

/// Messkurve: Zeilen mit Frequenz und Pegel, zum Beispiel FRD.
List<List<double>> leseKurve(String text) {
  final p = <List<double>>[];
  for (final l in text.split(RegExp(r'\r?\n'))) {
    if (RegExp(r'^\s*[*#;"A-Za-z]').hasMatch(l)) continue;
    final z = l.trim(), a = RegExp(r'[\t; ]').hasMatch(z) ? z.replaceAllMapped(RegExp(r',(?=\d)'), (_) => '.').split(RegExp(r'[\t; ]+')) : z.split(',');
    if (a.length < 2) continue;
    final f = double.tryParse(a[0]), v = double.tryParse(a[1]);
    if (f != null && v != null && f > 0 && f.isFinite && v.isFinite) p.add([f, v]);
  }
  if (p.length < 3) throw Fehler(tr('Keine Kurve gefunden. Erwartet werden Zeilen mit Frequenz und Pegel.'));
  return p..sort((a, b) => a[0].compareTo(b[0]));
}

String kurvenDatei(Json d, String art) {
  final r = rein(d), k = feineKurven(r, logRaster(10, 20000, 1371), alles: true), q = k.mehr!;
  String n(double v) => v.toStringAsFixed(4);
  if (art == 'csv') {
    final sp = <(String, List<double>)>[
      (tr('Frequenz Hz'), k.f), (tr('Pegel dB'), k.spl), (tr('Impedanz Ohm'), k.z), (tr('Impedanzphase Grad'), k.zPhase), (tr('Auslenkung mm'), k.hub), (tr('Maximalpegel dB'), k.splMax), //
      (tr('Gruppenlaufzeit ms'), k.gd), (tr('Luftgeschwindigkeit m/s'), k.v), (tr('Schallphase Grad'), k.phase), (tr('Pegel auf Achse dB'), q.achse), (tr('Wirkungsgrad %'), q.wirkungsgrad),
      (tr('Leistungsaufnahme W'), q.leistung), (tr('Strom A'), q.strom), (tr('Spannung Box V'), q.spannung), (tr('Membrangeschwindigkeit m/s'), q.schnelle), (tr('Akustische Impedanz real'), q.halsR),
      (tr('Akustische Impedanz imaginaer'), q.halsX), (tr('Druck vorn Pa'), q.druckVorn), (tr('Druck hinten Pa'), q.druckHinten),
      for (final (i, name) in q.namen.indexed) ...[(tr('{0} Pegel dB', [kernwort(name)]), q.pegel[i]), (tr('{0} Phase Grad', [kernwort(name)]), q.phasen[i])],
    ];
    // Wie Tabellenprogramme es in der Sprache erwarten: Semikolon und Dezimalkomma oder Komma und Punkt
    final punkt = aktiveSprache.value.dezimal, trenner = punkt == ',' ? ';' : ',';
    return [sp.map((x) => x.$1).join(trenner), for (var i = 0; i < k.f.length; i++) sp.map((x) => n(x.$2[i]).replaceFirst('.', punkt)).join(trenner)].join('\n');
  }
  final (a, b) = art == 'frd' ? (k.spl, k.phase) : (k.z, k.zPhase);
  return [tr('* {0}, simuliert (1D), nicht gemessen', ['${d['name']}'.replaceAll(RegExp(r'[\r\n]'), ' ')]), for (var i = 0; i < k.f.length; i++) '${n(k.f[i])} ${n(a[i])} ${n(b[i])}'].join('\n');
}
