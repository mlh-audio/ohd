/// Alle Gehaeusetypen, Felder, Einheiten, Grenzen und Standardwerte.
library;

final class Feld {
  final String name, einheit;
  final num min, max;
  final num? standard;
  const Feld(this.name, this.einheit, this.min, this.max, this.standard);
}

final class Typ {
  final String name;
  final Map<String, Feld> felder;

  /// Abschnitte ab Werk (Endflaeche cm², Laenge cm, Form), null = ohne Abschnitte.
  final List<(num, num, String)>? segs, segs2;
  const Typ(this.name, this.felder, [this.segs, this.segs2]);
}

const typen = <String, Typ>{
  'closed': Typ('Geschlossen', {
    'vb': Feld('Volumen', 'L', 1, 3000, 90),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'fr': Feld('Daemmstoff in der ganzen Kammer: laengenspezifischer Stroemungswiderstand, 0 = nach Feld fill', 'Pa s/m²', 0, 200000, 0),
  }),
  'br': Typ('Bassreflex', {
    'vb': Feld('Volumen', 'L', 1, 3000, 130),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'np': Feld('Anzahl Ports', '', 1, 12, 2),
    'd': Feld('Port-Durchmesser, gilt nur ohne pb und ph', 'cm', 1, 80, 12),
    'lp': Feld('Portlaenge', 'cm', 0.5, 300, 14),
    'ek': Feld('Endkorrektur innen in Portradien: 0,85 buendig in der Wand, 0,61 frei ins Gehaeuse ragend', '', 0, 2, 0.85),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 0),
  }),
  'bp': Typ('Bandpass 4. Ordnung', {
    'vr': Feld('Kammer hinten', 'L', 1, 3000, 70),
    'vf': Feld('Kammer vorn', 'L', 1, 3000, 60),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'fr': Feld('Daemmstoff in der ganzen Kammer: laengenspezifischer Stroemungswiderstand, 0 = nach Feld fill', 'Pa s/m²', 0, 200000, 0),
    'np': Feld('Anzahl Ports', '', 1, 12, 2),
    'd': Feld('Port-Durchmesser, gilt nur ohne pb und ph', 'cm', 1, 80, 14),
    'lp': Feld('Portlaenge', 'cm', 0.5, 300, 12),
    'ek': Feld('Endkorrektur innen in Portradien: 0,85 buendig in der Wand, 0,61 frei ins Gehaeuse ragend', '', 0, 2, 0.85),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 0),
  }),
  'tl': Typ('Transmission Line', {
    'a0': Feld('Flaeche am Treiber', 'cm²', 1, 50000, 1100),
  }, [(850, 230, 'con')]),
  'horn': Typ('Basshorn, Treiber am Hals', {
    'a0': Feld('Flaeche am Anfang', 'cm²', 1, 50000, 450),
    'vrc': Feld('Rueckkammer, 0 = Membranrueckseite strahlt frei ab', 'L', 0, 3000, 60),
    'lrc': Feld('Tiefe der Rueckkammer, 0 = reines Volumen', 'cm', 0, 300, 0),
    'fr': Feld('Daemmstoff in der ganzen Kammer: laengenspezifischer Stroemungswiderstand, 0 = nach Feld fill', 'Pa s/m²', 0, 200000, 0),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'vtc': Feld('Vorkammer', 'L', 0, 200, 1.5),
  }, [(900, 80, 'exp'), (1800, 80, 'exp'), (3600, 80, 'exp')]),
  'od': Typ('Horn mit Offset-Treiber', {
    'a0': Feld('Flaeche am Anfang', 'cm²', 1, 50000, 450),
    'vrc': Feld('Rueckkammer, 0 = Membranrueckseite strahlt frei ab', 'L', 0, 3000, 60),
    'lrc': Feld('Tiefe der Rueckkammer, 0 = reines Volumen', 'cm', 0, 300, 0),
    'fr': Feld('Daemmstoff in der ganzen Kammer: laengenspezifischer Stroemungswiderstand, 0 = nach Feld fill', 'Pa s/m²', 0, 200000, 0),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'tap': Feld('Treiber sitzt nach Abschnitt', '', 1, 3, 1),
  }, [(540, 20, 'con'), (3600, 220, 'con')]),
  'th': Typ('Tapped Horn', {
    'a0': Feld('Flaeche am Anfang', 'cm²', 1, 50000, 450),
    'tap1': Feld('Treiber vorn nach Abschnitt', '', 1, 3, 1),
    'tap2': Feld('Treiber hinten nach Abschnitt', '', 2, 4, 2),
  }, [(540, 20, 'con'), (2000, 210, 'con'), (2400, 30, 'con')]),
  'pf': Typ('Paraflex, vereinfacht', {
    'ls': Feld('Kurzer Weg, Laenge', 'cm', 1, 600, 80),
    'ss': Feld('Kurzer Weg, Anfang', 'cm²', 10, 10000, 700),
    'vc': Feld('Kammer vor der Membran', 'L', 0.1, 1000, 25),
    'll': Feld('Langer Weg, Laenge', 'cm', 1, 1000, 260),
    'sl': Feld('Langer Weg, Flaeche', 'cm²', 10, 10000, 750),
    'sm': Feld('Muendung', 'cm²', 10, 20000, 2400),
    'le': Feld('Gemeinsames Stueck', 'cm', 0.5, 200, 15),
  }),
  'ph': Typ('Paraflex wie Hornresp PH1 bis PH4', {
    'a0': Feld('S1', 'cm²', 1, 50000, 300),
    'art': Feld('1 = PH1 bis 4 = PH4', '', 1, 4, 1),
    's6': Feld('S6, geschlossenes Ende', 'cm²', 1, 50000, 1000),
    'l5': Feld('L5', 'cm', 0.1, 1000, 30),
    's8': Feld('S8', 'cm²', 1, 50000, 600),
    'l6': Feld('L6', 'cm', 0.1, 1000, 40),
    's9': Feld('S9', 'cm²', 1, 50000, 600),
    'l7': Feld('L7', 'cm', 0.1, 1000, 20),
  }, [(380, 40, 'par'), (500, 60, 'par'), (700, 40, 'par'), (1000, 60, 'par')]),
  'pm': Typ('Passivmembran', {
    'vb': Feld('Volumen', 'L', 1, 3000, 50),
    'fill': Feld('Daemmung 0 keine, 1 Waende, 2 locker, 3 dicht (Wirkung geschaetzt)', '', 0, 3, 0),
    'np': Feld('Anzahl Passivmembranen', '', 1, 9, 1),
    'sp': Feld('Flaeche je Passivmembran', 'cm²', 5, 10000, 500),
    'mmp': Feld('Masse je Passivmembran mit Zusatzgewicht, ohne Luftlast', 'g', 0.1, 10000, 100),
    'cmp': Feld('Nachgiebigkeit je Passivmembran', 'mm/N', 0.001, 50, 0.4),
    'rmp': Feld('Verluste je Passivmembran', 'kg/s', 0, 200, 2),
  }),
  'ch': Typ('Compound Horn, vorn und hinten ein Horn', {
    'a0': Feld('Flaeche am Anfang', 'cm²', 1, 50000, 450),
    'tap': Feld('0 = Treiber am Hals von Horn 1, sonst sitzt er nach diesem Abschnitt', '', 0, 3, 0),
    'vtc': Feld('Vorkammer', 'L', 0, 200, 0),
    'ap': Feld('Kanal Vorkammer zum Horn, Flaeche, 0 = keiner', 'cm²', 0, 20000, 0),
    'lp': Feld('Kanal Vorkammer zum Horn, Laenge', 'cm', 0.1, 300, 5),
    'vrc': Feld('Kammer hinten', 'L', 0, 3000, 40),
    'a5': Feld('Horn 2 hinten, Flaeche am Anfang', 'cm²', 1, 50000, 400),
  }, [(500, 60, 'con'), (900, 70, 'con'), (1800, 80, 'con')], [(1500, 120, 'con')]),
  'bp6s': Typ('Bandpass 6. Ordnung, in Reihe', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'a1': Feld('Kanal 1 von Kammer 1 nach aussen, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach aussen, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach Kammer 1, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach Kammer 1, Laenge', 'cm', 0.5, 500, 25),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bp6p': Typ('Bandpass 6. Ordnung, parallel', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'a1': Feld('Kanal 1 von Kammer 1 nach aussen, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach aussen, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach aussen, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach aussen, Laenge', 'cm', 0.5, 500, 25),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bp8s': Typ('Bandpass 8. Ordnung, in Reihe', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'v3': Feld('Kammer 3', 'L', 0.5, 3000, 40),
    'a1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach Kammer 1, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach Kammer 1, Laenge', 'cm', 0.5, 500, 25),
    'a3': Feld('Kanal 3 von Kammer 3 nach aussen, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 3 nach aussen, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bp8p': Typ('Bandpass 8. Ordnung, parallel', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'v3': Feld('Kammer 3', 'L', 0.5, 3000, 40),
    'a1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach Kammer 3, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach Kammer 3, Laenge', 'cm', 0.5, 500, 25),
    'a3': Feld('Kanal 3 von Kammer 3 nach aussen, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 3 nach aussen, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bpa': Typ('Bandpass Sonderform A: beide Kammern mit Kanal nach aussen und verbunden', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'a1': Feld('Kanal 1 von Kammer 1 nach aussen, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach aussen, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach aussen, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach aussen, Laenge', 'cm', 0.5, 500, 25),
    'a3': Feld('Kanal 3 von Kammer 1 nach Kammer 2, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 1 nach Kammer 2, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bpb': Typ('Bandpass Sonderform B: zwei Kammern vorn, hinten geschlossen', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'v3': Feld('Kammer 3', 'L', 0.5, 3000, 40),
    'a1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Laenge', 'cm', 0.5, 500, 20),
    'a3': Feld('Kanal 3 von Kammer 3 nach aussen, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 3 nach aussen, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'bpc': Typ('Bandpass Sonderform C: zwei Kammern vorn, hinten Kanal nach aussen', {
    'v1': Feld('Kammer 1 (vor der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2 (hinter der Membran)', 'L', 0.5, 3000, 70),
    'v3': Feld('Kammer 3', 'L', 0.5, 3000, 40),
    'a1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach Kammer 3, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach aussen, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach aussen, Laenge', 'cm', 0.5, 500, 25),
    'a3': Feld('Kanal 3 von Kammer 3 nach aussen, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 3 nach aussen, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'dbr': Typ('Doppel-Bassreflex', {
    'v1': Feld('Kammer 1 (hinter der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2', 'L', 0.5, 3000, 70),
    'a1': Feld('Kanal 1 von Kammer 1 nach Kammer 2, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach Kammer 2, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach aussen, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach aussen, Laenge', 'cm', 0.5, 500, 25),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
  'abc': Typ('Doppelkammer-Bassreflex: beide Kammern mit Kanal nach aussen und verbunden', {
    'v1': Feld('Kammer 1 (hinter der Membran)', 'L', 0.5, 3000, 60),
    'v2': Feld('Kammer 2', 'L', 0.5, 3000, 70),
    'a1': Feld('Kanal 1 von Kammer 1 nach aussen, Flaeche', 'cm²', 1, 20000, 300),
    'l1': Feld('Kanal 1 von Kammer 1 nach aussen, Laenge', 'cm', 0.5, 500, 20),
    'a2': Feld('Kanal 2 von Kammer 2 nach aussen, Flaeche', 'cm²', 1, 20000, 150),
    'l2': Feld('Kanal 2 von Kammer 2 nach aussen, Laenge', 'cm', 0.5, 500, 25),
    'a3': Feld('Kanal 3 von Kammer 1 nach Kammer 2, Flaeche', 'cm²', 1, 20000, 200),
    'l3': Feld('Kanal 3 von Kammer 1 nach Kammer 2, Laenge', 'cm', 0.5, 500, 15),
    'ql': Feld('Guete der Undichtigkeit, 0 = dicht. Hornresp nimmt 7', '', 0, 100, 7),
  }),
};

const drvFelder = <String, Feld>{
  're': Feld('Gleichstromwiderstand', 'Ohm', 0.1, 100, null),
  'le': Feld('Induktivitaet', 'mH', 0, 50, 0),
  'bl': Feld('Antriebskraft', 'Tm', 0.1, 100, null),
  'mmd': Feld('Bewegte Masse ohne Luftlast', 'g', 0.1, 2000, null),
  'cms': Feld('Nachgiebigkeit', 'mm/N', 0.001, 20, null),
  'rms': Feld('Mechanische Verluste', 'kg/s', 0.01, 200, null),
  'sd': Feld('Membranflaeche', 'cm²', 1, 5000, null),
  'leb': Feld('Genauere Spule (Semi-Induktivitaet nach Thorborg/Futtrup): Leb, Reihenanteil', 'mH', 0, 50, 0),
  'ke': Feld('Genauere Spule: Semi-Induktivitaet Ke, 0 = aus', 'sH', 0, 10, 0),
  'rss': Feld('Genauere Spule: Wirbelstromwiderstand Rss, 0 = aus', 'Ohm', 0, 10000, 0),
  'ams': Feld('Frequenzabhaengige Daempfung der Einspannung Ams, 0 = aus', 'mm/N', 0, 20, 0),
  'xmax': Feld('Hub, eine Richtung', 'mm', 0.1, 100, null),
  'pe': Feld('Belastbarkeit', 'W', 1, 20000, null),
  'n': Feld('Anzahl Treiber', '', 1, 16, 1),
};

const envFelder = <String, Feld>{
  'ang': Feld('Raumwinkel in Vielfachen von Pi (2 = Halbraum, 4 = frei)', '', 0.25, 4, 2),
  'u': Feld('Spannung fuer die Kurven', 'V', 0.01, 400, 2.83),
  'rg': Feld('Widerstand Kabel + Endstufe', 'Ohm', 0, 50, 0),
  'umax': Feld('Endstufe hoechstens (effektiv)', 'V', 1, 400, 60),
  'c': Feld('Schallgeschwindigkeit', 'm/s', 300, 400, 343),
  'rho': Feld('Luftdichte', 'kg/m³', 0.8, 1.5, 1.205),
};

const segFelder = <String, Feld>{
  't': Feld('Formwert der Hyperbel', '', 0, 100, 0.6),
  'fr': Feld('Daemmstoff im Abschnitt: laengenspezifischer Stroemungswiderstand, 0 = leer', 'Pa s/m²', 0, 200000, 0),
  'fa': Feld('Gefuellter Anteil des Abschnitts, negativ = vom Ende her gefuellt', '%', -100, 100, 100),
  's': Feld('Endflaeche', 'cm²', 1, 100000, null),
  'l': Feld('Laenge', 'cm', 0.005, 2000, null),
};

/// Abkuerzungen, die mehrere Felder setzen.
const virtuell = <String, String>{
  'br.fb': 'Abstimmung in Hz, setzt br.lp',
  'bp.fb': 'Abstimmung der vorderen Kammer in Hz, setzt bp.lp',
  'horn.length': 'Gesamtlaenge in cm, skaliert alle Abschnitte',
  'horn.mouth': 'Mundflaeche in cm², skaliert alle Abschnitte',
  'tl.length': 'wie horn.length',
  'tl.mouth': 'wie horn.mouth',
  'th.length': 'wie horn.length',
  'th.mouth': 'wie horn.mouth',
  'od.length': 'wie horn.length',
  'od.mouth': 'wie horn.mouth',
};

/// Bandpassfamilie und Doppelreflex: Kammer vor und hinter der Membran, Kanaele {Nummer: (von, nach, Endkorrektur innenliegender Kanaele in Radien)}, 0 = aussen.
const familie = <String, ((int, int), Map<int, (int, int, double)>)>{
  'bp6s': ((1, 2), {1: (1, 0, 0.0), 2: (2, 1, 1.4625)}),
  'bp6p': ((1, 2), {1: (1, 0, 0.0), 2: (2, 0, 0.0)}),
  'bp8s': ((1, 2), {3: (3, 0, 0.0), 1: (1, 3, 1.4625), 2: (2, 1, 1.4625)}),
  'bp8p': ((1, 2), {3: (3, 0, 0.0), 1: (1, 3, 1.4625), 2: (2, 3, 1.4625)}),
  'bpa': ((1, 2), {1: (1, 0, 0.0), 2: (2, 0, 0.0), 3: (1, 2, 1.2266)}),
  'bpb': ((1, 2), {3: (3, 0, 0.0), 1: (1, 3, 1.4625)}),
  'bpc': ((1, 2), {3: (3, 0, 0.0), 1: (1, 3, 1.4625), 2: (2, 0, 0.0)}),
  'dbr': ((0, 1), {1: (1, 2, 1.2266), 2: (2, 0, 0.0)}),
  'abc': ((0, 1), {1: (1, 0, 0.0), 2: (2, 0, 0.0), 3: (1, 2, 1.2266)}),
};

/// Freiwillige Zusaetze, die das Python-hornlab nicht kennt. In die Datei kommen sie nur, wenn sie etwas bewirken:
/// hornlab lehnt den Entwurf dann ab, statt still anders zu rechnen.
const drvZusatz = <String, Feld>{
  'iso': Feld('Zwei Treiber hintereinander (isobarisch): 0 = nein, 1 = elektrisch parallel, 2 = in Reihe', '', 0, 2, 0),
  'vl': Feld('Spule mit Verlusten aus Le und Re (Naeherung), nur ohne leb, ke, rss: 0 = nein, 1 = ja', '', 0, 1, 0),
  'dt': Feld('Erwaermung der Schwingspule bei Pe, 0 = 200 K annehmen', 'K', 0, 400, 0),
};
const envZusatz = <String, Feld>{
  'pamp': Feld('Endstufe hoechstens Leistung, 0 = egal', 'W', 0, 100000, 0),
  'iamp': Feld('Endstufe hoechstens Strom, 0 = egal', 'A', 0, 1000, 0),
  'wirk': Feld('Waermegrenze: 0 = Spannung Wurzel(Pe Re), 1 = echte Wirkleistung wie Hornresp', '', 0, 1, 0),
  'boxen': Feld('Gleiche Boxen dicht beieinander', '', 1, 64, 1),
  'weg': Feld('Mehrweg der Oeffnungen zum Hoerer gegenueber der Membran', 'cm', -1000, 1000, 0),
  'abst': Feld('Abstand der Oeffnungen voneinander (Leistung im Raum, 0 = alle an einem Ort)', 'cm', 0, 1000, 0),
  'raumf': Feld('Raum hebt den Pegel an unter dieser Frequenz (geschaetzt), 0 = aus', 'Hz', 0, 200, 0),
  'raumd': Feld('Raum: Anstieg je Oktave', 'dB', 0, 12, 6),
};
const _tal = Feld('Daemmstoff fr nur so dick an der Rueckwand, 0 = ganz gefuellt', 'cm', 0, 300, 0);
const _zu = Feld('Muendung geschlossen: 0 = nein, 1 = ja', '', 0, 1, 0);
const _eckig = {
  'pb': Feld('Eckiger Port: Breite innen je Port, 0 = rund mit Durchmesser d', 'cm', 0, 200, 0),
  'ph': Feld('Eckiger Port: Hoehe innen je Port, 0 = rund mit Durchmesser d', 'cm', 0, 200, 0),
};
const typZusatz = <String, Map<String, Feld>>{
  'br': _eckig,
  'bp': _eckig,
  'closed': {'lrc': Feld('Tiefe der Box, 0 = reines Volumen', 'cm', 0, 300, 0), 'tal': _tal},
  'pm': {'mz': Feld('Zusatzmasse der Passivmembran je Stueck', 'g', 0, 10000, 0)},
  'horn': {
    'atc': Feld('Querschnitt der Vorkammer, 0 = reines Volumen', 'cm²', 0, 20000, 0),
    'tal': _tal,
    'zu': _zu,
    'pa': Feld('Port der Rueckkammer, 0 = keiner', 'cm²', 0, 5000, 0),
    'pl': Feld('Laenge dieses Ports', 'cm', .5, 300, 20),
    'pq': Feld('Undichtigkeit QL der Rueckkammer mit Port, 0 = dicht', '', 0, 100, 0),
  },
  'od': {'tal': _tal, 'zu': _zu},
  'ch': {'atc': Feld('Querschnitt der Vorkammer, 0 = reines Volumen', 'cm²', 0, 20000, 0)},
  'ph': {
    'f6': Feld('Form der Abschnitte 5 und 6: 0 = konisch, 1 = exponentiell, 2 = parabolisch', '', 0, 2, 0),
    'f7': Feld('Form von Abschnitt 7: 0 = konisch, 1 = exponentiell, 2 = parabolisch', '', 0, 2, 0),
    'fr5': Feld('Daemmstoff in Abschnitt 5: laengenspezifischer Stroemungswiderstand, 0 = leer', 'Pa s/m²', 0, 200000, 0),
    'fr6': Feld('Daemmstoff in Abschnitt 6: laengenspezifischer Stroemungswiderstand, 0 = leer', 'Pa s/m²', 0, 200000, 0),
    'fr7': Feld('Daemmstoff in Abschnitt 7: laengenspezifischer Stroemungswiderstand, 0 = leer', 'Pa s/m²', 0, 200000, 0),
  },
};

/// Formen der hinteren Paraflex-Abschnitte (Felder f6 und f7), wie sie Hornresp kennt.
const phFormen = ['con', 'exp', 'par'];
const segZusatz = <String, Feld>{'von': Feld('Anfangsflaeche nach einem Flaechensprung, 0 = wie das Ende davor', 'cm²', 0, 100000, 0)};

/// Filterarten: Name und moegliche Ordnungen.
const filterArten = <String, (String, List<int>)>{
  'bu': ('Butterworth', [1, 2, 3, 4, 5, 6, 7, 8]),
  'lr': ('Linkwitz-Riley', [2, 4, 6, 8]),
  'be': ('Bessel', [1, 2, 3, 4, 5, 6, 7, 8]),
  'q': ('Eigene Guete', [2, 4]),
};
const passFelder = <String, Feld>{
  'f': Feld('Grenzfrequenz, 0 = aus', 'Hz', 0, 20000, 0),
  'n': Feld('Ordnung (6 dB je Oktave und Ordnung)', '', 1, 8, 4),
  'q': Feld('Guete, nur bei Art q', '', .1, 20, .71),
};
const eqFelder = <String, Feld>{'f': Feld('Frequenz', 'Hz', 5, 20000, 80), 'g': Feld('Anhebung', 'dB', -30, 30, 0), 'q': Feld('Guete', '', .01, 30, 1)};
const ltFelder = <String, Feld>{
  'an': Feld('Linkwitz-Transformation an', '', 0, 1, 0),
  'f0': Feld('Box jetzt, Frequenz', 'Hz', 5, 500, 50),
  'q0': Feld('Box jetzt, Guete', '', .1, 5, .9),
  'fp': Feld('Ziel, Frequenz', 'Hz', 5, 500, 30),
  'qp': Feld('Ziel, Guete', '', .1, 5, .71),
};
const weichenFelder = <String, Feld>{
  'r': Feld('Widerstand, 0 = keiner', 'Ohm', 0, 100000, 0),
  'l': Feld('Spule, 0 = keine', 'mH', 0, 1000, 0),
  'c': Feld('Kondensator, 0 = keiner', 'µF', 0, 100000, 0),
};
