import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/chat.dart';
import '../widgets/mw_text_field.dart';

/// KI-Chat (specs/02-dialog.md, Abschnitt 2f): freie Antworten von Claude, Schutzregeln im Backend.
/// Der Verlauf liegt nur hier im Arbeitsspeicher; die App entscheidet nichts.
class AiChatScreen extends StatefulWidget {
  final ApiClient api;
  final ValueChanged<String> onOpenExercise;
  const AiChatScreen({super.key, required this.api, required this.onOpenExercise});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _Entry {
  final AiMessage message;
  final AiReply? reply; // nur bei Antworten aus dem Backend
  final bool error;
  const _Entry(this.message, {this.reply, this.error = false});
}

class _AiChatScreenState extends State<AiChatScreen> {
  static const _maxHistory = 20; // 05-api.md: höchstens 20 Nachrichten pro Anfrage
  final _log = <_Entry>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Map<String, String> _names = {};
  String? _namesLang;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadNames() async {
    if (_namesLang == widget.api.language) return;
    try {
      final ex = await widget.api.exercises();
      _names = {for (final e in ex) e.id: e.name};
      _namesLang = widget.api.language;
    } on ApiException {
      // ohne Namen zeigen die Knöpfe die ID
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _log.add(_Entry(AiMessage('user', text)));
      _busy = true;
    });
    _follow();
    // Fehlermeldungen gehen nicht mit ans Modell.
    final history = [for (final e in _log.where((e) => !e.error)) e.message];
    final sent = history.length > _maxHistory ? history.sublist(history.length - _maxHistory) : history;
    try {
      final reply = await widget.api.aiChat(sent);
      if (reply.exerciseIds.isNotEmpty) await _loadNames();
      if (!mounted) return;
      setState(() => _log.add(_Entry(AiMessage('assistant', reply.text), reply: reply)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _log.add(_Entry(AiMessage('assistant', apiError(context.l10n, e)), error: true)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _follow();
    }
  }

  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(children: [
      Container(
        key: const Key('ai_notice'),
        width: double.infinity,
        color: MW.accentSoft,
        padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
        child: Row(children: [
          const Icon(Icons.auto_awesome, size: 18, color: MW.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(l.aiChatNotice, style: MW.small.copyWith(color: MW.ink))),
          IconButton(
            key: const Key('ai_new'),
            tooltip: l.aiChatNew,
            onPressed: _log.isEmpty || _busy ? null : () => setState(_log.clear),
            icon: const Icon(Icons.refresh, color: MW.accent),
          ),
        ]),
      ),
      Expanded(
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            ChatBubble(text: l.aiChatWelcome, fromUser: false),
            for (final e in _log) _bubble(e),
            if (_busy) BotRow(child: Text(l.aiChatTyping, key: const Key('ai_typing'), style: MW.small)),
          ],
        ),
      ),
      _inputBar(),
    ]);
  }

  Widget _bubble(_Entry e) {
    final l = context.l10n;
    if (e.message.role == 'user') return ChatBubble(text: e.message.text, fromUser: true);
    final r = e.reply;
    final ki = r?.mode == 'ki';
    final rule = r?.mode == 'regel';
    return ChatBubble(
      text: e.message.text,
      fromUser: false,
      highlight: rule || e.error,
      child: (!ki && !(r?.notruf ?? false))
          ? null
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (r!.notruf)
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: MW.danger),
                  onPressed: () => launchUrl(Uri.parse('tel:144')),
                  icon: const Icon(Icons.call, size: 18),
                  label: Text(l.emergencyCall),
                ),
              if (r.exerciseIds.isNotEmpty)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final id in r.exerciseIds)
                    ActionChip(
                      key: Key('ai_exercise_$id'),
                      avatar: const Icon(Icons.fitness_center, size: 16, color: MW.accent),
                      label: Text(_names[id] ?? id),
                      backgroundColor: MW.accentSoft,
                      side: BorderSide.none,
                      onPressed: () => widget.onOpenExercise(id),
                    ),
                ]),
              if (ki) ...[
                if (r.exerciseIds.isNotEmpty) const SizedBox(height: 8),
                Container(
                  key: const Key('ai_label'),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(border: Border.all(color: MW.border), borderRadius: BorderRadius.circular(6)),
                  child: Text(l.aiChatLabel, style: MW.tiny),
                ),
              ],
            ]),
    );
  }

  Widget _inputBar() {
    final l = context.l10n;
    return Container(
      color: MW.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: Row(children: [
            Expanded(
              child: MwTextField(fieldKey: 'ai_input', controller: _input, hintText: l.aiChatHint, isDense: true, onSubmitted: (_) => _send()),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              key: const Key('ai_send'),
              style: IconButton.styleFrom(backgroundColor: MW.accent),
              onPressed: _busy ? null : _send,
              icon: const Icon(Icons.send, color: Colors.white),
            ),
          ]),
        ),
      ),
    );
  }
}
