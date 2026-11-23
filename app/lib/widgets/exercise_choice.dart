import 'package:flutter/material.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'common.dart';

/// Übungsauswahl (Screen 13, R-07): alle zulässigen Übungen, die Nutzer:in wählt 1 bis [max].
/// Die Reihenfolge des Antippens ist die Reihenfolge der Übungen. Das Backend prüft die Auswahl.
class ExerciseChoice extends StatefulWidget {
  final List<Exercise> candidates;
  final int max;
  final bool busy;
  final ValueChanged<List<String>> onChoose;
  final Catalog catalog;
  const ExerciseChoice(
      {super.key, required this.candidates, required this.max, required this.onChoose, this.busy = false, this.catalog = Catalog.empty});
  @override
  State<ExerciseChoice> createState() => _ExerciseChoiceState();
}

class _ExerciseChoiceState extends State<ExerciseChoice> {
  final List<String> _picked = [];

  void _toggle(String id) => setState(() {
        if (_picked.contains(id)) {
          _picked.remove(id);
        } else if (_picked.length < widget.max) {
          _picked.add(id);
        }
      });

  String _geraete(AppLocalizations l, Exercise e) =>
      e.geraete.isEmpty ? l.noEquipment : l.equipment(e.geraete.map(widget.catalog.geraet).join(', '));
  String _muskeln(Exercise e) => e.muskeln.map(widget.catalog.muskel).join(', ');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = widget.candidates.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l.chooseExercisesTitle, style: MW.question),
      const SizedBox(height: 6),
      Text(n == 1 ? l.choiceOne : l.choiceMany(n, widget.max), style: MW.small),
      const SizedBox(height: MW.gap),
      const Align(alignment: Alignment.centerLeft, child: DraftBadge()),
      const SizedBox(height: MW.gap),
      for (final e in widget.candidates) ...[
        _tile(e),
        const SizedBox(height: MW.gap),
      ],
      MwButton(
        _picked.isEmpty ? l.chooseExercises : l.letsGo(_picked.length),
        key: const Key('choice_submit'),
        onPressed: widget.busy || _picked.isEmpty ? null : () => widget.onChoose(List.of(_picked)),
      ),
    ]);
  }

  Widget _tile(Exercise e) {
    final idx = _picked.indexOf(e.id);
    final selected = idx >= 0;
    final full = !selected && _picked.length >= widget.max;
    return Material(
      color: selected ? MW.primarySoft : MW.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('choice_${e.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: widget.busy || full ? null : () => _toggle(e.id),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? MW.primary : MW.border, width: selected ? 2 : 1),
          ),
          child: Row(children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? MW.primary : Colors.transparent,
                border: Border.all(color: selected ? MW.primary : MW.border),
              ),
              child: selected
                  ? Text('${idx + 1}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: full ? MW.muted : MW.ink)),
                const SizedBox(height: 2),
                if (e.muskeln.isNotEmpty) Text(_muskeln(e), style: MW.small),
                Text('${e.id} · ${_geraete(context.l10n, e)}', style: MW.small),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
