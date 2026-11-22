import 'package:flutter/material.dart';

import '../api/models.dart';
import '../theme.dart';
import '../screens/movement_check_screen.dart';
import 'body_map.dart';
import 'common.dart';
import 'video_placeholder.dart';

/// Übung Schritt für Schritt (Skizze 05), danach Feedback (Skizze 06, R-11 bis R-13).
class ExerciseCard extends StatefulWidget {
  final Exercise exercise;
  final int? current;
  final int? total;
  final bool busy;
  final void Function(String rating, bool newSymptoms) onFeedback;
  final Catalog catalog;
  const ExerciseCard(
      {super.key, required this.exercise, this.current, this.total, this.busy = false, required this.onFeedback, this.catalog = Catalog.empty});
  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  int _step = 0;
  bool _feedback = false;
  String? _rating;

  @override
  void didUpdateWidget(covariant ExerciseCard old) {
    super.didUpdateWidget(old);
    if (old.exercise.id != widget.exercise.id) {
      _step = 0;
      _feedback = false;
      _rating = null;
    }
  }

  @override
  Widget build(BuildContext context) => _feedback ? _feedbackView() : _stepView();

  Widget _stepView() {
    final e = widget.exercise;
    final steps = e.schritte.isEmpty ? [ExerciseStep(1, 'TODO Team')] : e.schritte;
    final s = steps[_step];
    final last = _step == steps.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Übung ${widget.current ?? 1} von ${widget.total ?? 1} · ${e.id}', style: MW.meta)),
        Text('Schritt ${_step + 1} von ${steps.length}', style: MW.meta.copyWith(color: MW.primary)),
      ]),
      const SizedBox(height: MW.gap),
      Text(e.name, style: MW.h2),
      ...[const SizedBox(height: 8), const Align(alignment: Alignment.centerLeft, child: DraftBadge())],
      if (_step == 0) ...[
        const SizedBox(height: MW.gap),
        VideoPlaceholder(status: e.videoStatus, url: e.videoUrl),
        const SizedBox(height: MW.gap),
        _targets(e),
        if (e.geraete.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Du brauchst: ${e.geraete.map(widget.catalog.geraet).join(', ')}', key: const Key('exercise_geraete'), style: MW.small),
        ],
        const SizedBox(height: MW.gap),
        _movementCheck(e),
      ],
      const SizedBox(height: MW.gap),
      Container(
        height: 210,
        decoration: BoxDecoration(color: MW.placeholder, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 34, height: 34, decoration: const BoxDecoration(color: MW.muted, shape: BoxShape.circle)),
          const SizedBox(height: 4),
          Container(width: 56, height: 84, decoration: BoxDecoration(color: MW.muted, borderRadius: BorderRadius.circular(18))),
          const SizedBox(height: 4),
          Text('Illustration Schritt ${_step + 1}/${steps.length} (freigegebene Bilder)', style: MW.tiny),
        ]),
      ),
      const SizedBox(height: MW.gap),
      Text(s.text, style: MW.body),
      const SizedBox(height: MW.gap),
      MwCard(child: Text(e.dosierung, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.ink))),
      const SizedBox(height: MW.gap),
      MwCard.danger(
        child: Text('Sofort abbrechen bei: ${e.abbruchregeln.join(', ')}.',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.danger)),
      ),
      const SizedBox(height: MW.gap),
      Text('Quelle: ${e.quelle}', style: MW.tiny),
      const SizedBox(height: MW.gap),
      MwButton(
        last ? 'Übung abschließen' : 'Nächster Schritt',
        key: const Key('next_step'),
        onPressed: () => setState(() => last ? _feedback = true : _step++),
      ),
      const SizedBox(height: 8),
      MwButton('Übung abbrechen', key: const Key('abort'), kind: MwButtonKind.secondary, onPressed: () => setState(() => _feedback = true)),
      const SizedBox(height: MW.gap),
      const Align(alignment: Alignment.centerLeft, child: RuleAnnotation('Regel R-07 · nur zulässige Übungen, eigene Auswahl, max. 3')),
    ]);
  }

  /// Zielmuskeln am Körpermodell (nur Anzeige) und als Liste (Wunsch 6).
  Widget _targets(Exercise e) {
    if (e.muskeln.isEmpty) return const SizedBox.shrink();
    return Column(key: const Key('exercise_targets'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Diese Muskeln werden angesprochen', style: MW.label),
      const SizedBox(height: 4),
      Text(e.muskeln.map(widget.catalog.muskel).join(' · '), style: MW.small),
      const SizedBox(height: 8),
      FutureBuilder(
        future: BodyModel.load(),
        builder: (context, snap) => snap.hasData
            ? BodyMap(models: snap.data!, selected: targetSelection(e.muskeln))
            : BodyMapLoading(error: snap.error),
      ),
    ]);
  }

  /// Einstieg in die Bewegungsrückmeldung (Wunsch 7). Nur aktiv, wenn die Übung Kriterien hat.
  Widget _movementCheck(Exercise e) {
    if (e.kriterien.isEmpty) {
      return const Text('Für diese Übung gibt es noch keine automatische Rückmeldung zur Ausführung.',
          key: Key('movement_none'), style: MW.small);
    }
    return MwButton(
      'Ausführung mit Kamera prüfen',
      key: const Key('movement_check'),
      kind: MwButtonKind.secondary,
      icon: Icons.videocam_outlined,
      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MovementCheckScreen(exercise: e))),
    );
  }

  Widget _feedbackView() {
    const options = [
      ('angenehm', 'Angenehm'),
      ('unangenehm', 'Unangenehm'),
      ('schmerz', 'Schmerz oder neue Symptome (Kribbeln, Schwindel)'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${widget.exercise.name} · ${widget.exercise.id}', style: MW.meta),
      const SizedBox(height: 8),
      const Text('Wie hat sich die Übung angefühlt?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: MW.ink)),
      const SizedBox(height: MW.gap),
      for (final (v, l) in options) ...[
        OptionTile(key: Key('fb_$v'), label: l, selected: _rating == v, onTap: widget.busy ? null : () => setState(() => _rating = v)),
        const SizedBox(height: MW.gap),
      ],
      const MwCard.primary(
        child: Text('Bei „Schmerz“ breche ich die Sitzung ab, sperre die Übung und empfehle eine ärztliche Abklärung.',
            style: TextStyle(fontSize: 13, color: MW.ink)),
      ),
      const SizedBox(height: MW.gap),
      MwButton(
        'Weiter',
        key: const Key('fb_submit'),
        onPressed: widget.busy || _rating == null ? null : () => widget.onFeedback(_rating!, _rating == 'schmerz'),
      ),
      const SizedBox(height: MW.gap),
      const Align(alignment: Alignment.centerLeft, child: RuleAnnotation('Regeln R-11, R-12, R-13 · negatives Feedback')),
    ]);
  }
}
