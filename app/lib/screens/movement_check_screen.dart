import 'package:flutter/material.dart';

import '../api/models.dart';
import '../movement/movement.dart';
import '../theme.dart';

/// Bewegungsrückmeldung (Screen 14, specs/08-bewegungsfeedback.md). Ergebnis wird nicht gespeichert.
class MovementCheckScreen extends StatefulWidget {
  final Exercise exercise;
  const MovementCheckScreen({super.key, required this.exercise});
  @override
  State<MovementCheckScreen> createState() => _MovementCheckScreenState();
}

class _MovementCheckScreenState extends State<MovementCheckScreen> {
  bool _busy = false;
  String? _message;
  List<KriteriumErgebnis>? _results;

  Future<void> _start() async {
    final source = Movement.source;
    if (!source.available) {
      setState(() => _message = 'Die Kamera-Auswertung ist auf diesem Gerät noch nicht verfügbar.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    var frames = await source.record(Movement.aufnahme);
    final results = evaluate(widget.exercise.kriterien, frames);
    frames = const []; // Körperpunkte verwerfen (06-privacy.md, Abschnitt 6)
    if (!mounted) return;
    setState(() {
      _busy = false;
      _results = results;
    });
  }

  Widget _result(KriteriumErgebnis r) {
    final (icon, color, text) = switch (r.ergebnis) {
      Ergebnis.erfuellt => (Icons.check_circle, MW.primary, r.kriterium.textErfuellt),
      Ergebnis.nichtErfuellt => (Icons.error_outline, MW.danger, r.kriterium.textNichtErfuellt),
      Ergebnis.nichtErkennbar => (Icons.visibility_off_outlined, MW.muted,
          'Nicht erkennbar. Stelle das Gerät weiter weg und achte auf gutes Licht.'),
      Ergebnis.nichtGeprueft => (Icons.remove_circle_outline, MW.muted, 'Für dieses Kriterium gibt es noch keine Grenzwerte.'),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: MW.gap),
      child: MwCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: MW.body)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ausführung prüfen')),
        body: ListView(padding: MW.pad, children: [
          Text(widget.exercise.name, style: MW.h2),
          const SizedBox(height: MW.gap),
          if (_results == null) ...[
            const MwCard.primary(child: Text(movementHinweis, style: TextStyle(fontSize: 14, color: MW.ink))),
            const SizedBox(height: MW.gap),
            if (_message != null) ...[
              MwCard.danger(child: Text(_message!, style: const TextStyle(fontSize: 14, color: MW.danger))),
              const SizedBox(height: MW.gap),
            ],
            MwButton(_busy ? 'Aufnahme läuft …' : 'Kamera starten', key: const Key('movement_start'), onPressed: _busy ? null : _start),
          ] else ...[
            for (final r in _results!) _result(r),
            const MwCard.danger(
                child: Text(movementZusatz, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.danger))),
            const SizedBox(height: MW.gap),
            MwButton('Zurück zur Übung', key: const Key('movement_back'), kind: MwButtonKind.secondary, onPressed: () => Navigator.pop(context)),
          ],
          const SizedBox(height: MW.gap),
          const Text('Automatische Prüfung, nicht fachlich geprüft.', style: MW.tiny),
        ]),
      );
}
