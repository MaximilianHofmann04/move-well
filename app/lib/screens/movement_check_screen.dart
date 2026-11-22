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

enum _Phase { bereit, vorbereiten, countdown, aufnahme, ergebnis }

class _MovementCheckScreenState extends State<MovementCheckScreen> {
  _Phase _phase = _Phase.bereit;
  int _count = 0;
  String? _message;
  List<KriteriumErgebnis>? _results;
  final PoseSource _source = Movement.source;

  @override
  void dispose() {
    _source.dispose(); // Kamera immer freigeben (08 Abschnitt 3)
    super.dispose();
  }

  Future<void> _start() async {
    if (!_source.available) {
      setState(() => _message = movementNichtVerfuegbar);
      return;
    }
    setState(() {
      _phase = _Phase.vorbereiten;
      _message = null;
    });
    List<PoseFrame> frames;
    try {
      await _source.prepare();
      for (var i = Movement.countdown; i > 0; i--) {
        if (!mounted) return;
        setState(() {
          _phase = _Phase.countdown;
          _count = i;
        });
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      setState(() => _phase = _Phase.aufnahme);
      frames = await _source.record(Movement.aufnahme);
    } catch (_) {
      // Kamera, Modell oder Erkennung fehlgeschlagen: feste Meldung, kein Ergebnis (08 Abschnitt 3)
      _source.dispose();
      if (mounted) {
        setState(() {
          _phase = _Phase.bereit;
          _message = movementStartFehler;
        });
      }
      return;
    }
    _source.dispose();
    final results = evaluate(widget.exercise.kriterien, frames);
    frames = const []; // Körperpunkte verwerfen (06-privacy.md, Abschnitt 6)
    if (!mounted) return;
    setState(() {
      _phase = _Phase.ergebnis;
      _results = results;
    });
  }

  Widget _camera() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(fit: StackFit.expand, children: [
              ColoredBox(color: MW.ink, child: _phase == _Phase.vorbereiten ? null : _source.preview()),
              if (_phase == _Phase.vorbereiten) const Center(child: CircularProgressIndicator()),
              if (_phase == _Phase.countdown)
                Center(child: Text('$_count', style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w700, color: Colors.white))),
            ]),
          ),
        ),
        const SizedBox(height: MW.gap),
        Text(
            switch (_phase) {
              _Phase.vorbereiten => 'Kamera wird gestartet …',
              _Phase.countdown => 'Geh in Position.',
              _ => 'Aufnahme läuft. Führe die Übung aus.',
            },
            style: MW.body),
        if (_phase == _Phase.aufnahme) ...[
          const SizedBox(height: MW.gap),
          MwButton('Fertig', key: const Key('movement_finish'), onPressed: _source.finish),
        ],
      ]);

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
          if (_phase == _Phase.bereit) ...[
            const MwCard.primary(child: Text(movementHinweis, style: TextStyle(fontSize: 14, color: MW.ink))),
            const SizedBox(height: MW.gap),
            if (_message != null) ...[
              MwCard.danger(child: Text(_message!, style: const TextStyle(fontSize: 14, color: MW.danger))),
              const SizedBox(height: MW.gap),
            ],
            MwButton('Kamera starten', key: const Key('movement_start'), onPressed: _start),
          ] else if (_phase != _Phase.ergebnis) ...[
            _camera(),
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
