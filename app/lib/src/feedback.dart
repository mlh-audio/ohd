/// Rueckmeldung an das Projekt: ueber ein vorausgefuelltes GitHub-Formular oder das eigene Mailprogramm.
/// Die App verschickt selbst nichts, abgesendet wird immer von Hand.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'bausteine.dart';
import 'dialoge.dart';
import 'speicher.dart' show systemname;
import 'sprache.dart';
import 'zustand.dart';

/// Muss zu `version` in pubspec.yaml passen, ein Test vergleicht beides.
const version = '0.1.0';

/// Oeffentliche Adresse des Projekts.
const feedbackMail = 'openspeakertools@gmail.com';

const _issues = 'https://github.com/mlh-audio/open-horn-designer/issues/new';

/// Windows und manche Mailprogramme nehmen keine laengeren Adressen an.
const laengsteAdresse = 2000;

enum Anliegen { fehler, idee }

/// Was mitgeht, damit sich ein Fehler nachstellen laesst.
String systemzeile(String system) => 'Open Horn Designer $version, $system';

/// Erste Zeile als Betreff, gekuerzt.
String betreff(String text) {
  final z = text.trim().split('\n').first.trim();
  return z.runes.length <= 70 ? z : '${String.fromCharCodes(z.runes.take(69))}…';
}

// Leerzeichen als %20: Ein + bliebe in Mailprogrammen als Plus stehen.
String _felder(Map<String, String> f) => [for (final e in f.entries) if (e.value.isNotEmpty) '${e.key}=${Uri.encodeComponent(e.value)}'].join('&');

/// Die Namen der Felder sind die Kennungen in .github/ISSUE_TEMPLATE.
Uri githubAdresse(Anliegen was, String text, String system) => Uri.parse('$_issues?${_felder({
      'template': was == Anliegen.fehler ? 'bug.yml' : 'idea.yml',
      'title': betreff(text),
      was == Anliegen.fehler ? 'what' : 'idea': text.trim(),
      'system': systemzeile(system),
    })}');

Uri mailAdresse(String an, Anliegen was, String text, String system) => Uri.parse('mailto:$an?${_felder({
      'subject': 'Open Horn Designer: ${artName(was)}',
      'body': bericht(text, system).replaceAll('\n', '\r\n'),
    })}');

String artName(Anliegen was) => was == Anliegen.fehler ? tr('Fehler|Meldung') : tr('Idee');
String bericht(String text, String system) => '${text.trim()}\n\n${systemzeile(system)}\n';

class FeedbackDialog extends StatefulWidget {
  /// Fuer Tests austauschbar.
  final Future<bool> Function(Uri) oeffne;
  const FeedbackDialog({super.key, this.oeffne = _extern});
  static Future<bool> _extern(Uri u) => launchUrl(u, mode: LaunchMode.externalApplication);
  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  Anliegen _was = Anliegen.fehler;
  final _text = TextEditingController(), _system = systemname();
  String? _fehler;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _sende(Uri Function(String text) adresse, String misslungen) async {
    final a = App.lese(context), nav = Navigator.of(context);
    var ziel = adresse(_text.text);
    final zuLang = '$ziel'.length > laengsteAdresse;
    var offen = false;
    try {
      if (zuLang) {
        await Clipboard.setData(ClipboardData(text: _text.text.trim()));
        ziel = adresse(tr('(Der Text liegt in der Zwischenablage. Bitte hier einfügen.)'));
      }
      offen = await widget.oeffne(ziel);
    } catch (_) {
      // Kein Browser oder Mailprogramm: Der Dialog bleibt mit dem Text offen
    }
    if (!mounted) return;
    if (!offen) return setState(() => _fehler = misslungen);
    nav.pop();
    if (zuLang) a.sage(tr('Der Text ist lang und liegt in der Zwischenablage. Bitte dort einfügen.'));
  }

  @override
  Widget build(BuildContext context) => Dialograhmen(tr('Feedback senden'),
      text: tr('Die App verschickt nichts von selbst. Du siehst die Nachricht noch einmal und sendest sie dann selbst ab.'),
      fehler: _fehler,
      kinder: [
        const SizedBox(height: 12),
        Raster([
          Wahlfeld(tr('Fehler|Meldung'), tr('Etwas geht nicht oder sieht falsch aus'), gewaehlt: _was == Anliegen.fehler, onTap: () => setState(() => _was = Anliegen.fehler)),
          Wahlfeld(tr('Idee'), tr('Etwas fehlt oder ginge besser'), gewaehlt: _was == Anliegen.idee, onTap: () => setState(() => _was = Anliegen.idee)),
        ], mindestens: 220, abstand: 6, zeilen: 6),
        Textblock(_text, name: tr('Deine Nachricht'), leertext: _was == Anliegen.fehler ? tr('Was hast du gemacht, was hast du erwartet, was kam stattdessen?') : tr('Was möchtest du tun können?'), hoehe: 150),
        Hinweis(tr('Geht mit: {0}', [systemzeile(_system)]), rand: const EdgeInsets.only(top: 10)),
        if (_was == Anliegen.fehler) Hinweis(tr('Sieht ein Ergebnis falsch aus, hilft der Entwurf: vorher über „Exportieren“ als .json speichern und dann anhängen.'), rand: const EdgeInsets.only(top: 6)),
        Hinweis(tr('GitHub ist öffentlich und braucht ein kostenloses Konto. Eine E-Mail sieht nur das Projekt.'), rand: const EdgeInsets.only(top: 6)),
      ],
      knoepfe: [
        Knopf(tr('Kopieren'), symbol: 'copy', onTap: () => kopiere(App.lese(context), bericht(_text.text, _system))),
        Knopf(tr('Per E-Mail'), symbol: 'mail', onTap: () => _sende((t) => mailAdresse(feedbackMail, _was, t, _system), tr('Es ließ sich kein Mailprogramm öffnen. Mit „Kopieren“ kannst du den Text selbst an {0} schicken.', [feedbackMail]))),
        Knopf(tr('Auf GitHub'), symbol: 'extern', art: Art.haupt, onTap: () => _sende((t) => githubAdresse(_was, t, _system), tr('Der Browser ließ sich nicht öffnen. Mit „Kopieren“ geht der Text nicht verloren.'))),
      ]);
}
