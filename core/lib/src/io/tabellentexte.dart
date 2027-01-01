/// Texte, die nicht als Aufruf von meldung im Quelltext stehen, sondern aus Tabellen kommen.
library;

import '../tabellen.dart';
import 'befehlstabelle.dart';

/// Alle uebersetzbaren Texte der Tabellen, so geschrieben wie im Quelltext.
Set<String> tabellentexte() => {
      ...befehlstexte(), ...virtuell.values, //
      for (final t in typen.values) ...[t.name, for (final f in t.felder.values) f.name],
      for (final m in [drvFelder, envFelder, segFelder, drvZusatz, envZusatz, segZusatz, passFelder, eqFelder, ltFelder, weichenFelder, ...typZusatz.values]) for (final f in m.values) f.name,
      for (final (n, _) in filterArten.values) n,
      'bu Butterworth, lr Linkwitz-Riley, be Bessel, q eigene Guete', 's = in Reihe zur Box, p = parallel', 'R, L, C untereinander in Reihe oder parallel', //
      'Verlauf: konisch, exponentiell, hyperbolisch (mit t), parabolisch, Traktrix, OS-Waveguide',
      // Namen der Oeffnungen aus netzbau.dart
      'Port', 'Membran', 'Passivmembran', 'Oeffnung', 'Muendung', 'Muendung hinten', 'Port der Rueckkammer',
    };
