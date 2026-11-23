import 'package:flutter/material.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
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
    final l = context.l10n;
    final e = widget.exercise;
    final steps = e.schritte.isEmpty ? [ExerciseStep(1, '')] : e.schritte;
    final s = steps[_step];
    final last = _step == steps.length - 1;
    final stopRules = e.abbruchregeln.where((r) => !isTodo(r)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(l.exerciseProgress(widget.current ?? 1, widget.total ?? 1, e.id), style: MW.meta)),
        Text(l.stepProgress(_step + 1, steps.length), style: MW.meta.copyWith(color: MW.primary)),
      ]),
      const SizedBox(height: MW.gap),
      Text(e.name, style: MW.h2),
      ...[const SizedBox(height: 8), const Align(alignment: Alignment.centerLeft, child: DraftBadge())],
      if (_step == 0) ...[
        const SizedBox(height: MW.gap),
        _videoAndTargets(e),
        if (e.geraete.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(l.youNeed(e.geraete.map(widget.catalog.geraet).join(', ')), key: const Key('exercise_geraete'), style: MW.small),
        ],
        const SizedBox(height: MW.gap),
        _movementCheck(e),
      ],
      // Keine Schrittbilder, nur das Video oben (02-dialog.md, Abschnitt 3). „TODO Team“ wird ausgeblendet.
      if (!isTodo(s.text)) ...[
        const SizedBox(height: MW.gap),
        Text(s.text, key: const Key('step_text'), style: MW.body),
      ],
      if (!isTodo(e.dosierung)) ...[
        const SizedBox(height: MW.gap),
        MwCard(child: Text(e.dosierung, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.ink))),
      ],
      if (stopRules.isNotEmpty) ...[
        const SizedBox(height: MW.gap),
        MwCard.danger(
          child: Text(l.stopAt(stopRules.join(', ')),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.danger)),
        ),
      ],
      if (!isTodo(e.quelle)) ...[
        const SizedBox(height: MW.gap),
        Text(l.source(e.quelle), style: MW.tiny),
      ],
      const SizedBox(height: MW.gap),
      MwButton(
        last ? l.finishExercise : l.nextStep,
        key: const Key('next_step'),
        onPressed: () => setState(() => last ? _feedback = true : _step++),
      ),
      const SizedBox(height: 8),
      MwButton(l.abortExercise, key: const Key('abort'), kind: MwButtonKind.secondary, onPressed: () => setState(() => _feedback = true)),
    ]);
  }

  /// Video links, daneben klein das Körpermodell mit den Zielmuskeln (Wunsch 6), darunter die Muskeln als Text.
  Widget _videoAndTargets(Exercise e) {
    final video = VideoPlaceholder(status: e.videoStatus, url: e.videoUrl);
    if (e.muskeln.isEmpty) return video;
    final map = FutureBuilder(
      future: BodyModel.load(),
      builder: (context, snap) => snap.hasData
          ? BodyMap(models: snap.data!, selected: targetSelection(e.muskeln), compact: true)
          : BodyMapLoading(error: snap.error, height: 100),
    );
    return Column(key: const Key('exercise_targets'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(flex: 3, child: video),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: map),
      ]),
      const SizedBox(height: 8),
      Text(context.l10n.targetsTitle, style: MW.label),
      const SizedBox(height: 2),
      Text(e.muskeln.map(widget.catalog.muskel).join(' · '), style: MW.small),
    ]);
  }

  /// Einstieg in die Bewegungsrückmeldung (Wunsch 7), bei jeder Übung (08-bewegungsfeedback.md, Abschnitt 2).
  Widget _movementCheck(Exercise e) {
    final l = context.l10n;
    return MwButton(
      l.movementCheck,
      key: const Key('movement_check'),
      kind: MwButtonKind.secondary,
      icon: Icons.videocam_outlined,
      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MovementCheckScreen(exercise: e))),
    );
  }

  Widget _feedbackView() {
    final l = context.l10n;
    final options = [
      ('angenehm', l.feedbackPleasant),
      ('unangenehm', l.feedbackUnpleasant),
      ('schmerz', l.feedbackPain),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${widget.exercise.name} · ${widget.exercise.id}', style: MW.meta),
      const SizedBox(height: 8),
      Text(l.feedbackQuestion, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: MW.ink)),
      const SizedBox(height: MW.gap),
      for (final (v, l) in options) ...[
        OptionTile(key: Key('fb_$v'), label: l, selected: _rating == v, onTap: widget.busy ? null : () => setState(() => _rating = v)),
        const SizedBox(height: MW.gap),
      ],
      MwCard.primary(child: Text(l.feedbackPainNote, style: const TextStyle(fontSize: 13, color: MW.ink))),
      const SizedBox(height: MW.gap),
      MwButton(
        l.next,
        key: const Key('fb_submit'),
        onPressed: widget.busy || _rating == null ? null : () => widget.onFeedback(_rating!, _rating == 'schmerz'),
      ),
    ]);
  }
}

/// Inhalte, die das Team noch liefern muss („TODO Team“), werden nicht angezeigt (03-exercise-schema.md, Abschnitt 2a).
bool isTodo(String text) => text.trim().isEmpty || text.trim().startsWith('TODO');
