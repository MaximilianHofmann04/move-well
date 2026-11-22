import 'package:flutter/material.dart';

import '../api/models.dart';
import '../theme.dart';
import 'body_map.dart';
import 'mw_text_field.dart';

/// Zeigt eine Pflichtfrage im Stil der Skizzen 02 und 03.
/// Die Auswertung macht ausschließlich das Backend.
class QuestionCard extends StatefulWidget {
  final Question question;
  final ValueChanged<Object> onAnswer;
  final bool busy;
  const QuestionCard({super.key, required this.question, required this.onAnswer, this.busy = false});
  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  final _text = TextEditingController();
  final Set<String> _multi = {};
  Object? _selected;

  @override
  void initState() {
    super.initState();
    _multi.addAll(widget.question.vorauswahl); // F2B: Vorschlag aus F13, muss bestätigt werden
  }

  @override
  void didUpdateWidget(covariant QuestionCard old) {
    super.didUpdateWidget(old);
    if (old.question.id != widget.question.id || old.question.rueckfrage != widget.question.rueckfrage) {
      _text.clear();
      _multi
        ..clear()
        ..addAll(widget.question.vorauswahl);
      _selected = null;
    } else if (!_sameList(old.question.vorauswahl, widget.question.vorauswahl)) {
      _multi.addAll(widget.question.vorauswahl); // A-20: neue Vorauswahl aus dem Chat ergänzt, eigene Auswahl bleibt
    }
  }

  static bool _sameList(List<String> a, List<String> b) =>
      a.length == b.length && Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

  bool get _isText => widget.question.type == 'text';

  /// F11 (multi) und F12 (equipment) sind Mehrfachauswahlen.
  bool get _isMulti => widget.question.type == 'multi' || widget.question.type == 'equipment' || widget.question.type == 'bodymap';

  bool get _isPain => widget.question.id == 'F3' || widget.question.id == 'R11_SCHMERZ';

  Object? get _value {
    final t = _text.text.trim();
    if (_isText) return t; // F13: leer heißt überspringen
    if (t.isNotEmpty) return int.tryParse(t) ?? t;
    if (_isMulti) return _multi.isEmpty ? null : _multi.toList();
    return _selected;
  }

  void _submit() {
    final v = _value;
    if (v != null) widget.onAnswer(v);
  }

  static const _labels = {'ja': 'Ja', 'nein': 'Nein', 'unsicher': 'Ich bin unsicher'};

  List<Widget> _options(List<AnswerOption> opts) => [
        for (final o in opts) ...[
          OptionTile(
            key: Key('opt_${o.value}'),
            label: widget.question.type == 'yesno' ? (_labels[o.value] ?? o.label) : o.label,
            selected: _selected == o.value,
            onTap: widget.busy
                ? null
                : () => setState(() {
                      _selected = o.value;
                      _text.clear();
                    }),
          ),
          const SizedBox(height: MW.gap),
        ],
      ];

  Widget _painScale() {
    final unsure = widget.question.options.any((o) => o.value == 'unsicher');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, c) {
        final size = ((c.maxWidth - 10 * 4) / 11).clamp(24.0, 40.0);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i <= 10; i++)
              GestureDetector(
                key: Key('pain_$i'),
                onTap: widget.busy
                    ? null
                    : () => setState(() {
                          _selected = i;
                          _text.clear();
                        }),
                child: Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _selected == i ? MW.primary : MW.surface,
                    border: Border.all(color: _selected == i ? MW.primary : MW.border),
                  ),
                  child: Text('$i',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _selected == i ? Colors.white : MW.ink)),
                ),
              ),
          ],
        );
      }),
      const SizedBox(height: MW.gap),
      const Row(children: [
        Expanded(child: Text('kein Schmerz', style: MW.tiny)),
        SizedBox(width: 8),
        Expanded(child: Text('stärkster Schmerz', style: MW.tiny, textAlign: TextAlign.right)),
      ]),
      const SizedBox(height: MW.gap),
      if (unsure) ...[
        OptionTile(
          key: const Key('opt_unsicher'),
          label: 'Weiß nicht',
          selected: _selected == 'unsicher',
          onTap: () => setState(() => _selected = 'unsicher'),
        ),
        const SizedBox(height: MW.gap),
      ] else if (widget.question.type == 'number') ...[
        MwTextField(
          fieldKey: 'number_input',
          controller: _text,
          onChanged: (_) => setState(() => _selected = null),
          hintText: 'Oder in eigenen Worten beschreiben',
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: MW.gap),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final List<Widget> body;
    if (_isPain) {
      body = [_painScale()];
    } else if (_isText) {
      body = [
        MwTextField(
          fieldKey: 'text_input',
          controller: _text,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) => setState(() {}),
          hintText: 'Zum Beispiel: Seit ein paar Tagen zieht es im Nacken, vor allem abends.',
        ),
        const SizedBox(height: MW.gap),
      ];
    } else if (q.type == 'bodymap') {
      body = [
        FutureBuilder(
          future: BodyModel.load(),
          builder: (context, snap) => snap.hasData
              ? BodyMapQuestion(
                  models: snap.data!,
                  options: q.options,
                  value: _multi,
                  busy: widget.busy,
                  onChanged: (v) => setState(() => _multi
                    ..clear()
                    ..addAll(v)),
                )
              : BodyMapLoading(error: snap.error),
        ),
      ];
    } else if (_isMulti) {
      body = [
        for (final o in q.options) ...[
          OptionTile(
            key: Key('multi_${o.value}'),
            label: o.label,
            checkbox: true,
            selected: _multi.contains(o.value),
            onTap: () => setState(() {
              final exclusive = o.value == 'nichts' || o.value == 'unsicher';
              if (_multi.contains(o.value)) {
                _multi.remove(o.value);
              } else {
                if (exclusive) _multi.clear();
                _multi.removeAll(['nichts', 'unsicher']);
                _multi.add(o.value);
              }
            }),
          ),
          const SizedBox(height: MW.gap),
        ],
      ];
    } else if (q.type == 'yesno_text') {
      body = [
        ..._options(q.options),
        MwTextField(
          fieldKey: 'yesno_text_input',
          controller: _text,
          onChanged: (_) => setState(() => _selected = null),
          hintText: 'Oder frei beschreiben',
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: MW.gap),
      ];
    } else {
      body = _options(q.options);
    }
    final hasUnsure = q.options.any((o) => o.value == 'unsicher') && q.type == 'yesno';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (q.rueckfrage) ...[
        MwCard.primary(child: Text(q.hinweis ?? 'Bitte wähle eine der Antworten.', style: const TextStyle(fontSize: 13, color: MW.ink))),
        const SizedBox(height: MW.gap),
      ],
      Text(q.text, style: MW.question),
      if (!q.rueckfrage && q.hinweis != null && q.hinweis!.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(q.hinweis!, style: MW.small),
      ],
      const SizedBox(height: MW.gap),
      if (q.items.isNotEmpty) ...[
        MwCard(
          key: const Key('question_items'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final it in q.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.warning_amber_rounded, size: 16, color: MW.danger)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(it, style: const TextStyle(fontSize: 14, color: MW.ink))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: MW.gap),
      ],
      ...body,
      if (hasUnsure) ...[
        const Text('Wenn du unsicher bist, gehe ich vorsichtig vor und empfehle eine ärztliche Abklärung.', style: MW.small),
        const SizedBox(height: MW.gap),
      ],
      MwButton(_isText && _text.text.trim().isEmpty ? 'Überspringen' : 'Weiter', key: const Key('submit'), onPressed: widget.busy || _value == null ? null : _submit),
    ]);
  }
}
