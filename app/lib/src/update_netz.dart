/// Abruf aus dem Internet. Im Browser gibt es keinen, dort laeuft immer die neueste Fassung.
library;

export 'update_netz_web.dart' if (dart.library.io) 'update_netz_datei.dart';
