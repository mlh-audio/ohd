import 'dart:async';
import 'dart:convert';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:horn_kern/horn_kern.dart';
import 'package:material_ui/material_ui.dart';

import 'src/aussehen.dart';
import 'src/bausteine.dart';
import 'src/modell.dart';
import 'src/seiten.dart';
import 'src/speicher.dart';
import 'src/update.dart';
import 'src/update_netz.dart';
import 'src/zustand.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter'], await rootBundle.loadString('assets/schrift/Inter-LIZENZ.txt'));
  });
  final db = ausDatenbank(Treiberdb(jsonDecode(await rootBundle.loadString('assets/daten/treiberdatenbank.json')) as Map));
  String? alt;
  try {
    alt = await ladeZustand();
  } catch (_) {
    // Ohne lesbaren Speicher beginnt die App mit den Beispielen
  }
  // Beispiele und Meldungen entstehen in der Systemsprache, danach gilt die gespeicherte Wahl
  await ladeSprachen(rootBundle);
  setzeSprache('');
  final app = App(db, sichere: schreibeZustand, sichereAuswahl: schreibeAuswahl, sichereFavoriten: schreibeFavoriten, holeRelease: () => holeText(neuestesRelease));
  Future<void> leseAuswahl() async {
    try {
      app.auswahlGelesen(await ladeAuswahl());
    } catch (_) {
      // Nicht lesbar: Es bleibt bei dem, was gerade gilt
    }
    try {
      app.favoritenGelesen(await leseFavoriten());
    } catch (_) {
      // Ebenso
    }
  }

  await leseAuswahl();
  if (alt != null && !app.lade(alt)) app.sage(tr('Die gespeicherten Entwürfe waren nicht lesbar. Die App beginnt neu.'));
  setzeSprache(app.sprache);
  // Beim Schliessen den letzten Stand noch schreiben
  AppLifecycleListener(onExitRequested: () async {
    await app.sichereJetzt();
    return AppExitResponse.exit;
  }, onInactive: () => unawaited(app.sichereJetzt()), onResume: () => unawaited(leseAuswahl()));
  runApp(OpenHornDesigner(app));
  unawaited(app.sucheUpdate());
}

class OpenHornDesigner extends StatelessWidget {
  final App app;
  const OpenHornDesigner(this.app, {super.key});
  @override
  Widget build(BuildContext context) => AppUmgebung(
        app: app,
        child: ValueListenableBuilder(
          valueListenable: aktiveSprache,
          // Der Schluessel baut beim Wechsel alles neu auf, auch unveraenderliche Teile
          builder: (_, s, _) => MaterialApp(
            key: ValueKey(s.kennung),
            locale: _systemteile(s.kennung),
            supportedLocales: [_systemteile(s.kennung)],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            title: 'Open Horn Designer',
            debugShowCheckedModeBanner: false,
            theme: erscheinung(),
            home: const _Tasten(child: Fenster()),
            builder: (_, kind) => Stack(children: [kind!, _Meldung(app)]),
          ),
        ),
      );

  /// Texte, die Flutter selbst mitbringt (Kopieren, Einfügen). Kennt es die Sprache nicht, sind sie englisch.
  static Locale _systemteile(String kennung) {
    final t = kennung.split('-'), l = Locale.fromSubtags(languageCode: t.first, countryCode: t.length > 1 && t.last.length == 2 ? t.last : null);
    return GlobalMaterialLocalizations.delegate.isSupported(l) ? l : const Locale('en');
  }
}

/// Rueckgaengig und Wiederholen ueber die Tastatur. In einem Textfeld gehoeren die Tasten dem Feld.
class _Tasten extends StatelessWidget {
  final Widget child;
  const _Tasten({required this.child});
  @override
  Widget build(BuildContext context) {
    final a = App.lese(context), mac = defaultTargetPlatform == TargetPlatform.macOS;
    SingleActivator t(LogicalKeyboardKey k, {bool shift = false}) => SingleActivator(k, meta: mac, control: !mac, shift: shift);
    return CallbackShortcuts(
      bindings: {t(LogicalKeyboardKey.keyZ): a.zurueck, t(LogicalKeyboardKey.keyZ, shift: true): a.vor, if (!mac) t(LogicalKeyboardKey.keyY): a.vor},
      child: FocusScope(autofocus: true, child: child),
    );
  }
}

/// Kurze Meldung unten in der Mitte.
class _Meldung extends StatelessWidget {
  final App app;
  const _Meldung(this.app);
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.meldung,
        builder: (_, x, _) => x == null
            ? const SizedBox()
            : Positioned(
                left: 12,
                right: 12,
                bottom: 44,
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 640),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: const Color(0xFF3A3A40), border: Border.all(color: F.kante), borderRadius: rund(8), boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 28, offset: Offset(0, 8))]),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: Text(x.text, style: schrift())),
                        if (x.zurueck case final z?) ...[
                          const SizedBox(width: 14),
                          GestureDetector(onTap: z, child: MouseRegion(cursor: SystemMouseCursors.click, child: Text(tr('Rückgängig'), style: schrift(14, F.link, mittel)))),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
      );
}
