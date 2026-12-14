import 'package:flutter/material.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'body_map.dart';
import 'mw_text_field.dart';

/// Zeigt eine Pflichtfrage im Stil der Skizzen 02 und 03.
/// Die Auswertung macht ausschließlich das Backend.
class QuestionCard extends StatefulWidget {
  final Question question;
  final ValueChanged<Object> onAnswer;
  final bool busy;

  /// Chat (02-dialog.md, Abschnitt 2e): Fragetext, Hinweis und Liste stehen in der Sprechblase des Assistenten;
  /// Einfachauswahl beantwortet die Frage sofort (Schnellantwort).
  final bool chat;
  const QuestionCard({super.key, required this.question, required this.onAnswer, this.busy = false, this.chat = false});

  /// Einfachauswahl ohne Zusatzfeld: im Chat per Antippen beantwortet.
  static bool isQuickReply(Question q) =>
      !const {'text', 'multi', 'equipment', 'bodymap', 'yesno_text', 'number'}.contains(q.type) && q.id != 'F3' && q.id != 'R11_SCHMERZ';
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

  bool get _quick => widget.chat && QuestionCard.isQuickReply(widget.question);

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

  String? _yesNoLabel(String value) {
    final l = context.l10n;
    return switch (value) { 'ja' => l.yes, 'nein' => l.no, 'unsicher' => l.unsureLong, _ => null };
  }

  List<Widget> _options(List<AnswerOption> opts) => [
        for (final o in opts) ...[
          OptionTile(
            key: Key('opt_${o.value}'),
            label: widget.question.type == 'yesno' ? (_yesNoLabel(o.value) ?? o.label) : o.label,
            selected: _selected == o.value,
            onTap: widget.busy
                ? null
                : () {
                    setState(() {
                      _selected = o.value;
                      _text.clear();
                    });
                    if (_quick) widget.onAnswer(o.value);
                  },
          ),
          const SizedBox(height: MW.gap),
        ],
      ];

  Widget _painScale() {
    final l = context.l10n;
    final unsure = widget.question.options.any((o) => o.value == 'unsicher');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, c) {
        final size = ((c.maxWidth - 10 * 4) / 11).clamp(20.0, 40.0);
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
      Row(children: [
        Expanded(child: Text(l.painNone, style: MW.tiny)),
        const SizedBox(width: 8),
        Expanded(child: Text(l.painWorst, style: MW.tiny, textAlign: TextAlign.right)),
      ]),
      const SizedBox(height: MW.gap),
      if (unsure) ...[
        OptionTile(
          key: const Key('opt_unsicher'),
          label: l.dontKnow,
          selected: _selected == 'unsicher',
          onTap: () => setState(() => _selected = 'unsicher'),
        ),
        const SizedBox(height: MW.gap),
      ] else if (widget.question.type == 'number') ...[
        MwTextField(
          fieldKey: 'number_input',
          controller: _text,
          onChanged: (_) => setState(() => _selected = null),
          hintText: l.numberHint,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: MW.gap),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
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
          hintText: l.textHint,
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
          hintText: l.yesNoTextHint,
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
        MwCard.primary(child: Text(q.hinweis ?? l.chooseAnswer, style: const TextStyle(fontSize: 13, color: MW.ink))),
        const SizedBox(height: MW.gap),
      ],
      if (!widget.chat) ...[
        Text(q.text, style: MW.question),
        if (!q.rueckfrage && q.hinweis != null && q.hinweis!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(q.hinweis!, style: MW.small),
        ],
        const SizedBox(height: MW.gap),
        if (q.items.isNotEmpty) ...[
          MwCard(key: const Key('question_items'), child: QuestionItems(q.items)),
          const SizedBox(height: MW.gap),
        ],
      ],
      ...body,
      if (hasUnsure) ...[
        Text(l.unsureNote, style: MW.small),
        const SizedBox(height: MW.gap),
      ],
      if (!_quick)
        MwButton(_isText && _text.text.trim().isEmpty ? l.skip : l.next, key: const Key('submit'), onPressed: widget.busy || _value == null ? null : _submit),
    ]);
  }
}

/// Liste wie die Warnzeichen bei V1.
class QuestionItems extends StatelessWidget {
  final List<String> items;
  const QuestionItems(this.items, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.warning_amber_rounded, size: 16, color: MW.danger)),
              const SizedBox(width: 8),
              Expanded(child: Text(it, style: const TextStyle(fontSize: 14, color: MW.ink))),
            ]),
          ),
      ]);
}
