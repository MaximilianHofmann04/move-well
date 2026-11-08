import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Fragen an die Wissensbasis (RAG). Erst prüft das Regelwerk R-10 und R-14.
class KnowledgeScreen extends StatefulWidget {
  final ApiClient api;
  const KnowledgeScreen({super.key, required this.api});
  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  final _input = TextEditingController();
  final List<(String, Reply)> _items = [];
  bool _busy = false;
  String? _error;

  static const examples = [
    'Was passiert bei Warnzeichen?',
    'Werden meine Daten gespeichert?',
    'Warum bekomme ich keine Übung?',
    'Was bedeuten die Feedback-Antworten?',
  ];

  Future<void> _ask([String? q]) async {
    final text = (q ?? _input.text).trim();
    if (text.isEmpty) return;
    _input.clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.api.ask(text);
      setState(() => _items.insert(0, (text, r)));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: MW.pad,
        children: [
          const Text('Wissensbasis', style: MW.h1),
          const SizedBox(height: MW.gap),
          const Text('Antworten stammen nur aus der geprüften Wissensbasis, mit Quellenangabe. Sie erklären, entscheiden aber nichts.',
              style: MW.bodyMuted),
          const SizedBox(height: MW.gap),
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('kb_input'),
                controller: _input,
                decoration: const InputDecoration(hintText: 'Deine Frage'),
                onSubmitted: (_) => _ask(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              key: const Key('kb_send'),
              style: IconButton.styleFrom(backgroundColor: MW.primary, minimumSize: const Size(48, 48)),
              onPressed: _busy ? null : _ask,
              icon: const Icon(Icons.search, color: Colors.white),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in examples)
              ActionChip(
                label: Text(e, style: const TextStyle(fontSize: 13, color: MW.ink)),
                backgroundColor: MW.surface,
                side: const BorderSide(color: MW.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onPressed: _busy ? null : () => _ask(e),
              ),
          ]),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: MW.primary))),
          if (_error != null) ...[
            const SizedBox(height: MW.gap),
            MwCard.danger(child: Text(_error!, style: const TextStyle(fontSize: 14, color: MW.danger))),
          ],
          for (final (q, r) in _items) ReplyBubble(question: q, reply: r),
          const SizedBox(height: MW.gap),
          const Align(alignment: Alignment.centerLeft, child: RuleAnnotation('Regeln R-10, R-14 vor RAG · RAG erklärt nur')),
        ],
      );
}
