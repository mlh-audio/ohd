/// Farben, Schrift und Zeichen der Oberflaeche.
library;

import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';

import 'zeichenpfade.dart';

/// Ebenen: Grund < Leisten < Karte < Kartenkopf < Bedienfeld. Eingaben liegen vertieft. Auswahl ist ueberall gleich: blauer Rand auf blauem Ton.
abstract final class F {
  static const grund = Color(0xFF18181A), basis = Color(0xFF202023), leiste = Color(0xFF26262A), karte = Color(0xFF232326), kopf = Color(0xFF2A2A2E);
  static const feld = Color(0xFF343439), feldHell = Color(0xFF404046), tief = Color(0xFF131315), trenn = Color(0xFF0C0C0E);
  static const linie = Color(0x1AFFFFFF), zart = Color(0x0FFFFFFF), kante = Color(0x26FFFFFF), stark = Color(0xFF6A6A71);
  static const t1 = Color(0xFFECECEE), t2 = Color(0xFFAEAEB5), t3 = Color(0xFF96969D), aus = Color(0xFF717178);
  static const blau = Color(0xFF5A93E0), link = Color(0xFF8AB5EE), ton = Color(0x2B5A93E0), aufBlau = Color(0xFF0D131C);
  static const gruen = Color(0xFF41B36A), gelb = Color(0xFFE2A23B), rot = Color(0xFFF0726A), waerme = Color(0xFFE5554D), grau = Color(0xFFA3A3A9);
}

/// Farben der Kurven im Vergleich.
const kurvenFarben = [F.blau, F.gelb, Color(0xFF45B5BD), Color(0xFFD77FB2), Color(0xFF8FBF5A), Color(0xFF9F92DA), Color(0xFFE5746B), Color(0xFFC9C9CF)];

const _ziffern = [FontFeature.tabularFigures()];

TextStyle schrift([double groesse = 14, Color farbe = F.t1, FontWeight staerke = FontWeight.w400, double hoehe = 1.4]) =>
    TextStyle(fontFamily: 'Inter', fontSize: groesse, color: farbe, fontWeight: staerke, height: hoehe, fontFeatures: _ziffern, decoration: TextDecoration.none, letterSpacing: 0);

const mittel = FontWeight.w500, fett = FontWeight.w600;

ThemeData erscheinung() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: F.grund,
      canvasColor: F.kopf,
      splashFactory: NoSplash.splashFactory,
      colorScheme: const ColorScheme.dark(primary: F.blau, surface: F.karte, onSurface: F.t1, error: F.rot),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: F.blau, selectionColor: Color(0x665A93E0), selectionHandleColor: F.blau),
      scrollbarTheme: ScrollbarThemeData(thickness: const WidgetStatePropertyAll(7), thumbColor: const WidgetStatePropertyAll(Color(0xFF4A4A50)), radius: const Radius.circular(4)),
    );

/// SVG-Pfad (M L H V C A Z, gross und klein) in einen Flutter-Pfad.
Path leseSvg(String d) {
  final p = Path(), teile = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(d).map((x) => x[0]!).toList();
  var i = 0, b = '', x = 0.0, y = 0.0, sx = 0.0, sy = 0.0, neu = true;
  double z() => double.parse(teile[i++]);
  while (i < teile.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(teile[i])) {
      b = teile[i++];
      neu = true;
    }
    final rel = b == b.toLowerCase(), ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (b.toUpperCase()) {
      case 'M':
        x = ox + z();
        y = oy + z();
        if (neu) {
          p.moveTo(sx = x, sy = y);
        } else {
          p.lineTo(x, y);
        }
      case 'L':
        p.lineTo(x = ox + z(), y = oy + z());
      case 'H':
        p.lineTo(x = ox + z(), y);
      case 'V':
        p.lineTo(x, y = oy + z());
      case 'C':
        final a = ox + z(), c = oy + z(), e = ox + z(), f = oy + z();
        p.cubicTo(a, c, e, f, x = ox + z(), y = oy + z());
      case 'S': // im Bestand nur nach C: gespiegelter Punkt aus dem letzten Stueck
        final e = ox + z(), f = oy + z(), a = 2 * x - _kx, c = 2 * y - _ky;
        p.cubicTo(a, c, e, f, x = ox + z(), y = oy + z());
        _kx = e;
        _ky = f;
        neu = false;
        continue;
      case 'A':
        final rx = z(), ry = z(), dreh = z(), gross = z() != 0, um = z() != 0;
        p.arcToPoint(Offset(x = ox + z(), y = oy + z()), radius: Radius.elliptical(rx, ry), rotation: dreh, largeArc: gross, clockwise: um);
      case 'Z':
        p.close();
        x = sx;
        y = sy;
    }
    neu = false;
    if (b.toUpperCase() == 'C') {
      _kx = ox + double.parse(teile[i - 4]);
      _ky = oy + double.parse(teile[i - 3]);
    }
  }
  return p;
}

double _kx = 0, _ky = 0;
final _pfade = <String, Path>{};
Path _pfad(String d) => _pfade[d] ??= leseSvg(d);

/// Linienzeichen aus [symbole].
class Zeichen extends StatelessWidget {
  final String name;
  final double groesse;
  final Color farbe;
  final bool voll;
  const Zeichen(this.name, {super.key, this.groesse = 18, this.farbe = F.t1, this.voll = false});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(groesse), painter: _Linien(symbole[name]!, 24, 24, farbe, 1.7, const [], voll));
}

/// Schnittbild einer Bauform. Der blaue Keil ist der Treiber.
class FormBild extends StatelessWidget {
  final String typ;
  final double breite;
  final Color farbe;
  const FormBild(this.typ, {super.key, this.breite = 44, this.farbe = F.t1});
  @override
  Widget build(BuildContext context) {
    final (d, keile) = formZeichen[typ]!;
    return CustomPaint(size: Size(breite, breite * 28 / 44), painter: _Linien(d, 44, 28, farbe, 1.6, keile));
  }
}

/// Vier Kaesten fuer "Weitere".
class WeitereBild extends StatelessWidget {
  final Color farbe;
  const WeitereBild({super.key, this.farbe = F.t1});
  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(44, 28), painter: _Linien('M12 5h8v7h-8zM24 5h8v7h-8zM12 16h8v7h-8zM24 16h8v7h-8z', 44, 28, farbe, 1.6));
}

class _Linien extends CustomPainter {
  final String d;
  final double w, h, strich;
  final Color farbe;
  final List<(double, double, double)> keile;

  /// Auch innen gefuellt.
  final bool voll;
  const _Linien(this.d, this.w, this.h, this.farbe, this.strich, [this.keile = const [], this.voll = false]);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / w, s.height / h);
    if (voll) c.drawPath(_pfad(d), Paint()..color = farbe);
    c.drawPath(
        _pfad(d),
        Paint()
          ..color = farbe
          ..style = PaintingStyle.stroke
          ..strokeWidth = strich
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    for (final (x, y, r) in keile) {
      c.save();
      c.translate(x, y);
      c.rotate(r * m.pi / 180);
      c.drawPath(_pfad('M0 -4.5L-4.6 -1.7V1.7L0 4.5z'), Paint()..color = F.blau);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Linien a) => a.d != d || a.farbe != farbe || a.voll != voll;
}

/// Logo: 'ohd' ist das Horn des Open Horn Designers.
class Logo extends StatelessWidget {
  final String name;
  final double groesse;
  const Logo(this.name, {super.key, required this.groesse});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(groesse), painter: _Flaeche(logos[name]!));
}

class _Flaeche extends CustomPainter {
  final String d;
  const _Flaeche(this.d);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 64);
    c.drawPath(_pfad(d)..fillType = PathFillType.evenOdd, Paint()..color = F.blau);
  }

  @override
  bool shouldRepaint(_Flaeche a) => a.d != d;
}
