/// Ablage des App-Zustands: Datei auf dem Rechner, Browserspeicher im Web.
library;

export 'speicher_web.dart' if (dart.library.io) 'speicher_datei.dart';
