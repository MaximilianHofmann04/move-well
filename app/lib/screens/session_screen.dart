import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_choice.dart';
import '../widgets/mw_text_field.dart';
import '../widgets/question_card.dart';

class SessionScreen extends StatefulWidget {
  final ApiClient api;
  const SessionScreen({super.key, required this.api});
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
  String? _lang;

  /// Sprachwechsel (02-dialog.md, Abschnitt 2b): Sitzung und Katalog in der neuen Sprache neu lesen.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'de';
    if (code == _lang) return;
    final first = _lang == null;
    _lang = code;
    widget.api.language = code;
    if (first) return;
    _catalog = Catalog.empty;
    final v = _view;
    if (v != null) {
      _run(() async {
        await _loadCatalog();
        final fresh = await widget.api.session(v.sessionId);
        if (mounted && _view?.sessionId == fresh.sessionId) setState(() => _view = fresh);
      });
    }
  }

  Future<void> _loadCatalog() async {
    try {
      _catalog = await widget.api.catalog();
    } on ApiException {
      // ohne Katalog werden IDs angezeigt
    }
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = apiError(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Start wie Skizze 01: Altersbestätigung beantwortet F1 direkt (R-01 im Backend).
  Future<void> _start() => _run(() async {
        // Die Profil-ID kommt aus dem Konto (05-api.md, Abschnitt 3b).
        var v = await widget.api.startSession(consent: _consent);
        if (_catalog.muskeln.isEmpty) await _loadCatalog();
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

  List<Widget> _startScreen() {
    final l = context.l10n;
    return [
      Text(l.welcomeTitle, style: MW.h1),
      const SizedBox(height: MW.gap),
      Text(l.welcomeText, style: MW.bodyMuted),
      const SizedBox(height: MW.gap),
      OptionTile(
        key: const Key('age'),
        label: l.ageConfirm,
        checkbox: true,
        selected: _adult,
        onTap: () => setState(() => _adult = !_adult),
      ),
      const SizedBox(height: MW.gap),
      MwCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l.consentTitle, style: MW.label)),
            Switch(key: const Key('consent'), value: _consent, onChanged: (c) => setState(() => _consent = c)),
          ]),
          const SizedBox(height: 4),
          Text(l.consentText, style: MW.small),
        ]),
      ),
      const SizedBox(height: MW.gap),
      MwButton(l.next, key: const Key('start'), onPressed: _busy ? null : _start),
    ];
  }

  List<Widget> _sessionContent(SessionView v) {
    final l = context.l10n;
    final out = <Widget>[];
    for (final n in v.notices) {
      out
        ..add(MwCard.primary(
            child: Text(n.text, style: const TextStyle(fontSize: 13, color: MW.ink))))
        ..add(const SizedBox(height: MW.gap));
    }
    if (v.question != null) {
      final q = v.question!;
      if (v.questionNr != null && v.questionTotal != null) {
        out
          ..add(StepProgress(label: l.questionProgress(v.questionNr!, v.questionTotal!), value: v.questionNr! / v.questionTotal!))
          ..add(const SizedBox(height: MW.gap));
      }
      out.add(QuestionCard(question: q, onAnswer: _answer, busy: _busy));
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
    }
    return out;
  }

  List<Widget> _endScreen(SessionView v) {
    final l = context.l10n;
    final d = v.decision;
    final warn = d?.kind == 'warnzeichen';
    final aborted = v.endRules.contains('R-12');
    final texts = (d != null && d.kind != 'uebungen') ? d.texts : <String>[];
    final (title, danger) = switch (d?.kind) {
      'warnzeichen' => (l.endWarnTitle, true),
      'ende_alter' => (l.endAdultsOnly, false),
      'keine_uebung' => (l.endNoExercise, false),
      'abklaerung' => (l.endWarnTitle, false),
      _ when aborted => (l.endAborted, true),
      _ when v.endRules.isNotEmpty => (l.endStopped, false),
      _ => (l.endDone, false),
    };
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: danger ? MW.danger : MW.ink)),
      for (final t in texts) ...[const SizedBox(height: 8), Text(t, style: const TextStyle(fontSize: 14, color: MW.ink))],
    ]);
    return [
      danger ? MwCard.danger(child: content) : (texts.isEmpty ? MwCard(child: content) : MwCard.primary(child: content)),
      if (warn) ...[
        const SizedBox(height: MW.gap),
        MwCard(
          key: const Key('notruf'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.emergencyTitle, style: MW.label),
            const SizedBox(height: 8),
            Text(l.emergencyText, style: const TextStyle(fontSize: 14, color: MW.muted)),
          ]),
        ),
        const SizedBox(height: MW.gap),
        MwButton(l.emergencyCall, kind: MwButtonKind.danger, icon: Icons.call, onPressed: () => launchUrl(Uri.parse('tel:144'))),
      ],
      const SizedBox(height: MW.gap),
      MwButton(warn ? l.endSession : l.newSession, key: const Key('restart'), kind: MwButtonKind.secondary, onPressed: _reset),
    ];
  }

  Widget _chatBar() {
    final l = context.l10n;
    final row = Row(children: [
      Expanded(
        child: MwTextField(
          fieldKey: 'chat_input',
          controller: _chatInput,
          hintText: l.chatHint,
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
    ]);
    return Container(
      color: MW.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: row,
        ),
      ),
    );
  }
}
