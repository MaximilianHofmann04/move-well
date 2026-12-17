import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/chat.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_choice.dart';
import '../widgets/question_card.dart';

class SessionScreen extends StatefulWidget {
  final ApiClient api;
  const SessionScreen({super.key, required this.api});
  @override
  State<SessionScreen> createState() => SessionScreenState();
}

/// Öffentlich, damit der Übungskatalog die Sitzung lesen und eine Übung starten kann (02-dialog.md, Abschnitt 2d).
class SessionScreenState extends State<SessionScreen> {
  SessionView? _view;
  bool _adult = false;
  bool _consent = false;
  bool _busy = false;
  String? _error;
  /// Chat-Verlauf der laufenden Sitzung (02-dialog.md, Abschnitt 2e). Nur in der App, wird nicht gespeichert.
  final List<_Entry> _log = [];
  final _current = GlobalKey();
  final _scroll = ScrollController();
  Catalog _catalog = Catalog.empty;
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
          final f1 = v.question!;
          v = await widget.api.answer(v.sessionId, 'F1', _adult ? 'ja' : 'nein');
          _log
            ..clear()
            ..add(_Entry.bot(f1.text))
            ..add(_Entry.user(_answerLabel(f1, _adult ? 'ja' : 'nein')));
        }
        setState(() => _view = v);
        _follow();
      });

  Future<void> _answer(Object value) => _run(() async {
        final q = _view!.question!;
        final v = await widget.api.answer(_view!.sessionId, q.id, value);
        setState(() {
          _log
            ..add(_Entry.bot(q.text))
            ..add(_Entry.user(_answerLabel(q, value)));
          _view = v;
        });
        _follow();
      });

  /// Lesbare Antwort für die Sprechblase (02-dialog.md, Abschnitt 2e).
  String _answerLabel(Question q, Object value) {
    final l = context.l10n;
    String one(Object v) {
      if (q.type == 'yesno' || q.id == 'F1') {
        switch (v) {
          case 'ja':
            return l.yes;
          case 'nein':
            return l.no;
          case 'unsicher':
            return l.unsureLong;
        }
      }
      for (final o in q.options) {
        if (o.value == v) return o.label;
      }
      return '$v';
    }

    if (value is List) return value.map((v) => one(v as Object)).join(', ');
    if (value is String && value.trim().isEmpty) return l.skip;
    return one(value);
  }

  /// Nach jeder Änderung zur aktuellen Nachricht scrollen.
  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _current.currentContext;
        if (c != null && mounted) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  /// Aktuelle Sitzung, null ohne Sitzung.
  SessionView? get view => _view;

  /// Freies Training mit einer im Katalog gewählten Übung (R-17). Fragen F1 und V1 stellt das Backend.
  Future<void> startFree(String exerciseId) => _run(() async {
        final v = await widget.api.startSession(consent: _consent, exerciseId: exerciseId);
        if (_catalog.muskeln.isEmpty) await _loadCatalog();
        setState(() {
          _view = v;
          _log.clear();
        });
        _follow();
      });

  /// Eine Übung aus dem Katalog im Zustand „auswahl“ wählen; das Backend prüft sie (R-07).
  Future<void> chooseOne(String exerciseId) => _choose([exerciseId]);

  Future<void> _choose(List<String> ids) => _run(() async {
        final names = {for (final e in _view!.candidates) e.id: e.name};
        final v = await widget.api.choose(_view!.sessionId, ids);
        setState(() {
          _log.add(_Entry.user(ids.map((id) => names[id] ?? id).join(', ')));
          _view = v;
        });
        _follow();
      });

  Future<void> _feedback(String rating, bool newSymptoms) => _run(() async {
        final l = context.l10n;
        final e = _view!.exercise!;
        final v = await widget.api.feedback(_view!.sessionId, e.id, rating, newSymptoms: newSymptoms);
        final label = switch (rating) {
          'angenehm' => l.feedbackPleasant,
          'unangenehm' => l.feedbackUnpleasant,
          _ => l.feedbackPain,
        };
        setState(() {
          _log.add(_Entry.user('${e.name}: $label'));
          _view = v;
        });
        _follow();
      });

  void _reset() => setState(() {
        _view = null;
        _log.clear();
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _entry(_Entry e) {
    return ChatBubble(text: e.text, fromUser: e.user);
  }

  @override
  Widget build(BuildContext context) {
    final v = _view;
    return Column(children: [
      Expanded(
        child: ListView(
          controller: _scroll,
          padding: MW.pad,
          children: [
            for (final e in _log) _entry(e),
            KeyedSubtree(
              key: _current,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(a), child: child),
                ),
                child: Column(
                  key: ValueKey('${v?.sessionId}|${v?.state}|${v?.question?.id}|${v?.question?.rueckfrage}|${v?.exercise?.id}'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      MwCard.danger(child: Text(_error!, style: const TextStyle(fontSize: 14, color: MW.danger))),
                      const SizedBox(height: MW.gap),
                    ],
                    if (v == null) ..._startScreen() else ..._sessionContent(v),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  List<Widget> _startScreen() {
    final l = context.l10n;
    return [
      ChatBubble(text: l.welcomeTitle, hint: l.welcomeText, fromUser: false),
      const SizedBox(height: 6),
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

  /// Aktuelle Nachricht des Assistenten mit Eingabe (02-dialog.md, Abschnitt 2e).
  List<Widget> _sessionContent(SessionView v) {
    final l = context.l10n;
    final out = <Widget>[];
    for (final n in v.notices) {
      out.add(ChatBubble(text: n.text, fromUser: false, highlight: true));
    }
    if (v.question != null) {
      final q = v.question!;
      if (v.questionNr != null && v.questionTotal != null) {
        out.add(Padding(
          padding: const EdgeInsets.only(left: 40, bottom: 10),
          child: StepProgress(label: l.questionProgress(v.questionNr!, v.questionTotal!), value: v.questionNr! / v.questionTotal!),
        ));
      }
      out
        ..add(ChatBubble(
          text: q.text,
          fromUser: false,
          hint: q.rueckfrage ? null : q.hinweis,
          child: q.items.isEmpty ? null : KeyedSubtree(key: const Key('question_items'), child: QuestionItems(q.items)),
        ))
        ..add(BotRow(showAvatar: false, child: QuestionCard(question: q, onAnswer: _answer, busy: _busy, chat: true)));
    }
    if (v.state == 'auswahl') {
      final texts = v.decision?.texts ?? const <String>[];
      if (texts.isNotEmpty) out.add(ChatBubble(text: texts.join(' '), fromUser: false));
      out.add(BotRow(
        showAvatar: texts.isEmpty,
        child: ExerciseChoice(
          key: ValueKey('choice_${v.sessionId}'),
          candidates: v.candidates,
          max: v.choiceMax,
          busy: _busy,
          catalog: _catalog,
          onChoose: _choose,
        ),
      ));
    }
    if (v.state == 'uebung' && v.exercise != null) {
      out
        ..add(ChatBubble(text: l.chatLetsGo, fromUser: false))
        ..add(MwCard(
          padding: const EdgeInsets.all(18),
          child: ExerciseCard(
            exercise: v.exercise!,
            current: v.progressCurrent,
            total: v.progressTotal,
            busy: _busy,
            catalog: _catalog,
            onFeedback: _feedback,
          ),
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

}

/// Eintrag im Chat-Verlauf: Nachricht des Assistenten, eigene Nachricht oder Antwort auf Freitext.
class _Entry {
  final String text;
  final bool user;
  const _Entry.bot(this.text) : user = false;
  const _Entry.user(this.text) : user = true;
}
