/// Hinweis auf eine neue Version: Knopf in der Kopfleiste und Dialog mit den Neuerungen.
/// Die App laedt nichts selbst herunter, das macht der Browser.
library;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'aussehen.dart';
import 'bausteine.dart';
import 'sprache.dart';
import 'update.dart';
import 'zustand.dart';

class UpdateKnopf extends StatelessWidget {
  final Release release;
  const UpdateKnopf(this.release, {super.key});
  @override
  Widget build(BuildContext context) => Knopf(tr('Version {0} ist da', [release.version]), symbol: 'laden', klein: true, an: true, onTap: () => zeigeDialog(context, UpdateDialog(release)));
}

/// Schalter fuer die Abfrage, in den Einstellungen und im Dialog.
class UpdateSchalter extends StatelessWidget {
  final App a;
  const UpdateSchalter(this.a, {super.key});
  @override
  Widget build(BuildContext context) => Hakenfeld(tr('Beim Start nach einer neuen Version sehen'), a.updateHinweis, () => a.stelleUpdateHinweis(!a.updateHinweis));
}

class UpdateDialog extends StatefulWidget {
  final Release release;

  /// Fuer Tests austauschbar.
  final Future<bool> Function(Uri) oeffne;
  const UpdateDialog(this.release, {super.key, this.oeffne = _extern});
  static Future<bool> _extern(Uri u) => launchUrl(u, mode: LaunchMode.externalApplication);
  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  String? _fehler;

  Future<void> _oeffne(Uri u) async {
    final nav = Navigator.of(context);
    var offen = false;
    try {
      offen = await widget.oeffne(u);
    } catch (_) {
      // Kein Browser: Die Adresse steht dann im Dialog
    }
    if (!mounted) return;
    if (offen) return nav.pop();
    setState(() => _fehler = tr('Der Browser ließ sich nicht öffnen. Die neue Version liegt hier: {0}', ['${widget.release.seite}']));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.release;
    return Dialograhmen(tr('Version {0} ist da', [r.version]),
        text: tr('Du hast Version {0}. Der Download öffnet sich im Browser. Schließ die App, bevor du die neue Version installierst. Deine Entwürfe bleiben erhalten.', [version]),
        fehler: _fehler,
        kinder: [
          const SizedBox(height: 6),
          for (final (art, t) in r.neuerungen)
            switch (art) {
              Zeilenart.titel => Padding(padding: const EdgeInsets.only(top: 12), child: Text(t, style: schrift(14, F.t1, fett))),
              Zeilenart.punkt => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 16, child: Text('•', style: schrift(14, F.t2))), Expanded(child: Text(t, style: schrift(14, F.t2)))]),
                ),
              Zeilenart.text => Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, style: schrift(14, F.t2))),
            },
          const SizedBox(height: 14),
          UpdateSchalter(App.von(context)),
        ],
        knoepfe: [
          Knopf(tr('Später'), onTap: () => Navigator.of(context).pop()),
          Knopf(tr('Auf GitHub ansehen'), symbol: 'extern', onTap: () => _oeffne(r.seite)),
          Knopf(tr('Herunterladen'), symbol: 'laden', art: Art.haupt, onTap: () => _oeffne(r.download(defaultTargetPlatform))),
        ]);
  }
}
