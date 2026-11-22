import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../api/profile_storage.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_choice.dart';
import '../widgets/mw_text_field.dart';
import '../widgets/question_card.dart';

/// Kurztexte für die Regel-Annotationen (specs/01-rules.md).
const ruleShort = {
  'R-01': 'Alter < 18: Dialog endet',
  'R-02': 'Warnzeichen: keine Übungen, Sitzung endet',
  'R-03': 'Schmerz ≥ 7: keine Übungen',
  'R-04': 'OP, Verletzung oder Vorerkrankung: keine Übungen',
  'R-05': 'Dauer über 6 Wochen: nur gekennzeichnete Übungen',
  'R-06': 'Ärztliche Vorgabe: keine Übungen',
  'R-07': 'nur zulässige Übungen, eigene Auswahl, max. 3',
  'R-08': 'keine passende Übung: Abklärung',
  'R-09': 'unklare Angabe: sichere Annahme',
  'R-10': 'Warnzeichen im Freitext',
  'R-11': 'unangenehm: Übung gesperrt',
  'R-12': 'Schmerz: Abbruch und Sperre',
  'R-13': 'zweimal unangenehm: Sitzung endet',
  'R-16': 'vorbeugend: keine Gesundheitsfragen',
};

const questionRules = {
  'F1': ['R-01'],
  'F0': ['R-16'],
  'V1': ['R-16'],
  'F5': ['R-02', 'R-09'],
  'F6': ['R-02', 'R-09'],
  'F7': ['R-02', 'R-09'],
  'F8': ['R-02', 'R-09'],
  'F2': ['R-07'],
  'F13': ['R-10', 'R-14'],
  'F2B': ['R-07', 'R-15'],
  'F3': ['R-03', 'R-09'],
  'F4': ['R-05'],
  'F9': ['R-04', 'R-09'],
  'F10': ['R-06'],
  'F11': ['R-07'],
  'F12': ['R-07'],
  'R11_SCHMERZ': ['R-11', 'R-12'],
};

/// Stichworte, wenn mehrere Regeln in einer Annotation stehen (wie in Figma).
const ruleTag = {
  'R-01': 'Alter',
  'R-02': 'Warnzeichen',
  'R-03': 'Schmerz ≥ 7',
  'R-04': 'Vorerkrankung',
  'R-05': 'Dauer > 6 Wochen',
  'R-06': 'ärztliche Vorgabe',
  'R-07': 'Auswahl',
  'R-08': 'keine Übung',
  'R-09': 'unklare Angabe',
  'R-10': 'Freitext',
  'R-11': 'unangenehm',
  'R-12': 'Schmerz',
  'R-13': 'zweimal unangenehm',
  'R-16': 'vorbeugend',
};

String annotation(List<String> rules) {
  final r = rules.toSet().toList();
  if (r.isEmpty) return '';
  if (r.length == 1) return 'Regel ${r.first} · ${ruleShort[r.first] ?? ''}';
  return 'Regeln ${r.join(', ')} · ${r.map((x) => ruleTag[x] ?? x).join(' / ')}';
}

class SessionScreen extends StatefulWidget {
  final ApiClient api;
  final ProfileStorage storage;
  const SessionScreen({super.key, required this.api, required this.storage});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  SessionView? _view;
  bool _adult = false;
  bool _consent = false;
  bool _busy = false;
  String? _error;
  final List<(String, Reply)> _chat = [];
  Catalog _catalog = Catalog.empty;
  final _chatInput = TextEditingController();

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Start wie Skizze 01: Altersbestätigung beantwortet F1 direkt (R-01 im Backend).
  Future<void> _start() => _run(() async {
        final pid = _consent ? await widget.storage.load() : null;
        var v = await widget.api.startSession(consent: _consent, profileId: pid);
        if (v.profileId != null) await widget.storage.save(v.profileId!);
        if (_catalog.muskeln.isEmpty) {
          try {
            _catalog = await widget.api.catalog();
          } on ApiException {
            // ohne Katalog werden IDs angezeigt
          }
        }
        if (v.question?.id == 'F1') {
          v = await widget.api.answer(v.sessionId, 'F1', _adult ? 'ja' : 'nein');
        }
        setState(() {
          _view = v;
          _chat.clear();
        });
      });

  Future<void> _answer(Object value) => _run(() async {
        final v = await widget.api.answer(_view!.sessionId, _view!.question!.id, value);
        setState(() => _view = v);
      });

  Future<void> _choose(List<String> ids) => _run(() async {
        final v = await widget.api.choose(_view!.sessionId, ids);
        setState(() => _view = v);
      });

  Future<void> _feedback(String rating, bool newSymptoms) => _run(() async {
        final v = await widget.api.feedback(_view!.sessionId, _view!.exercise!.id, rating, newSymptoms: newSymptoms);
        setState(() => _view = v);
      });

  Future<void> _send() async {
    final text = _chatInput.text.trim();
    if (text.isEmpty || _view == null) return;
    _chatInput.clear();
    await _run(() async {
      final (reply, v) = await widget.api.message(_view!.sessionId, text);
      setState(() {
        _chat.add((text, reply));
        _view = v;
      });
    });
  }

  /// A-20: Nur der letzte Vorschlag und nur, solange seine Frage noch offen ist. Übernehmen = normale Antwort.
  VoidCallback? _acceptFor(Reply r, bool last) {
    final s = r.vorschlag;
    if (!last || s == null || _busy || _view?.state != 'frage' || _view?.question?.id != s.frage) return null;
    return () => _answer(s.antwort);
  }

  void _reset() => setState(() {
        _view = null;
        _chat.clear();
      });

  @override
  Widget build(BuildContext context) {
    final v = _view;
    return Column(children: [
      Expanded(
        child: ListView(
          padding: MW.pad,
          children: [
            if (_error != null) ...[
              MwCard.danger(child: Text(_error!, style: const TextStyle(fontSize: 14, color: MW.danger))),
              const SizedBox(height: MW.gap),
            ],
            if (v == null) ..._startScreen() else ..._sessionContent(v),
            for (final (i, (q, r)) in _chat.indexed)
              ReplyBubble(question: q, reply: r, onAccept: _acceptFor(r, i == _chat.length - 1)),
          ],
        ),
      ),
      if (v != null) _chatBar(),
    ]);
  }

  List<Widget> _startScreen() => [
        const Text('Willkommen bei Move Well', style: MW.h1),
        const SizedBox(height: MW.gap),
        const Text(
            'Ich bin ein KI-Assistent und zeige dir sanfte Übungen bei leichten Nacken- und Schulterbeschwerden. '
            'Ich stelle keine Diagnosen und ersetze keine Behandlung.',
            style: MW.bodyMuted),
        const SizedBox(height: MW.gap),
        OptionTile(
          key: const Key('age'),
          label: 'Ich bin 18 Jahre oder älter',
          checkbox: true,
          selected: _adult,
          onTap: () => setState(() => _adult = !_adult),
        ),
        const SizedBox(height: MW.gap),
        MwCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Verlauf speichern (optional)', style: MW.label)),
              Switch(key: const Key('consent'), value: _consent, onChanged: (c) => setState(() => _consent = c)),
            ]),
            const SizedBox(height: 4),
            const Text(
                'Nur mit deiner ausdrücklichen Einwilligung. Einsicht, Export und Löschung jederzeit möglich. '
                'Ohne Speicherung verfällt alles nach der Sitzung.',
                style: MW.small),
          ]),
        ),
        const SizedBox(height: MW.gap),
        MwButton('Weiter', key: const Key('start'), onPressed: _busy ? null : _start),
        const SizedBox(height: MW.gap),
        Align(alignment: Alignment.centerLeft, child: RuleAnnotation(annotation(['R-01']))),
      ];

  List<Widget> _sessionContent(SessionView v) {
    final rules = <String>[];
    final out = <Widget>[];
    for (final n in v.notices) {
      if (n.rule != null) rules.add(n.rule!);
      out
        ..add(MwCard.primary(
            child: Text(n.text, style: const TextStyle(fontSize: 13, color: MW.ink))))
        ..add(const SizedBox(height: MW.gap));
    }
    if (v.question != null) {
      final q = v.question!;
      if (v.questionNr != null && v.questionTotal != null) {
        out
          ..add(StepProgress(label: 'Frage ${v.questionNr} von ${v.questionTotal}', value: v.questionNr! / v.questionTotal!))
          ..add(const SizedBox(height: MW.gap));
      }
      out.add(QuestionCard(question: q, onAnswer: _answer, busy: _busy));
      rules.addAll(questionRules[q.id] ?? []);
    }
    if (v.state == 'auswahl') {
      out.add(ExerciseChoice(
        key: ValueKey('choice_${v.sessionId}'),
        candidates: v.candidates,
        max: v.choiceMax,
        busy: _busy,
        catalog: _catalog,
        onChoose: _choose,
      ));
      rules.addAll([...?v.decision?.rules]);
    }
    if (v.state == 'uebung' && v.exercise != null) {
      out.add(ExerciseCard(
        exercise: v.exercise!,
        current: v.progressCurrent,
        total: v.progressTotal,
        busy: _busy,
        catalog: _catalog,
        onFeedback: _feedback,
      ));
    }
    if (v.state == 'ende') {
      out.addAll(_endScreen(v));
      rules.addAll([...?v.decision?.rules, ...v.endRules]);
    }
    if (rules.isNotEmpty) {
      out
        ..add(const SizedBox(height: MW.gap))
        ..add(Align(alignment: Alignment.centerLeft, child: RuleAnnotation(annotation(rules))));
    }
    return out;
  }

  List<Widget> _endScreen(SessionView v) {
    final d = v.decision;
    final warn = d?.kind == 'warnzeichen';
    final aborted = v.endRules.contains('R-12');
    final texts = (d != null && d.kind != 'uebungen') ? d.texts : <String>[];
    final (title, danger) = switch (d?.kind) {
      'warnzeichen' => ('Bitte lass dich ärztlich abklären', true),
      'ende_alter' => ('Nur für Erwachsene', false),
      'keine_uebung' => ('Keine passende Übung', false),
      'abklaerung' => ('Bitte lass dich ärztlich abklären', false),
      _ when aborted => ('Übung abgebrochen', true),
      _ when v.endRules.isNotEmpty => ('Sitzung beendet', false),
      _ => ('Sitzung abgeschlossen', false),
    };
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: danger ? MW.danger : MW.ink)),
      for (final t in texts) ...[const SizedBox(height: 8), Text(t, style: const TextStyle(fontSize: 14, color: MW.ink))],
    ]);
    return [
      danger ? MwCard.danger(child: content) : (texts.isEmpty ? MwCard(child: content) : MwCard.primary(child: content)),
      if (warn) ...[
        const SizedBox(height: MW.gap),
        const MwCard(
          key: Key('notruf'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Notfall?', style: MW.label),
            SizedBox(height: 8),
            Text('Bei Brustschmerz, Atemnot, Sprach- oder Sehstörung oder Lähmung sofort den Notruf wählen: 144 (Österreich) oder 112 (EU).',
                style: TextStyle(fontSize: 14, color: MW.muted)),
          ]),
        ),
        const SizedBox(height: MW.gap),
        MwButton('Notruf 144 anrufen', kind: MwButtonKind.danger, icon: Icons.call, onPressed: () => launchUrl(Uri.parse('tel:144'))),
      ],
      const SizedBox(height: MW.gap),
      MwButton(warn ? 'Sitzung beenden' : 'Neue Sitzung', key: const Key('restart'), kind: MwButtonKind.secondary, onPressed: _reset),
    ];
  }

  Widget _chatBar() => Container(
        color: MW.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Row(children: [
              Expanded(
                child: MwTextField(
                  fieldKey: 'chat_input',
                  controller: _chatInput,
                  hintText: 'Beschwerden beschreiben oder Frage stellen',
                  isDense: true,
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('chat_send'),
                style: IconButton.styleFrom(backgroundColor: MW.primary),
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.send, color: Colors.white),
              ),
            ]),
          ),
        ),
      );
}
