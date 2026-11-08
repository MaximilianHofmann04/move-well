import 'package:flutter/material.dart';

import '../api/models.dart';
import '../theme.dart';

class DraftBadge extends StatelessWidget {
  const DraftBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: MW.primarySoft, borderRadius: BorderRadius.circular(10)),
        child: const Text('Uni-Prototyp, nicht fachlich geprüft',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MW.primary)),
      );
}

/// Quellenangaben aus der Wissensbasis (RAG erklärt nur).
class SourceList extends StatelessWidget {
  final List<Source> sources;
  final String title;
  const SourceList(this.sources, {super.key, this.title = 'Aus der Wissensbasis'});
  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(color: MW.surface, border: Border.all(color: MW.border), borderRadius: BorderRadius.circular(16)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(),
          collapsedShape: const RoundedRectangleBorder(),
          iconColor: MW.primary,
          collapsedIconColor: MW.muted,
          leading: const Icon(Icons.menu_book_outlined, color: MW.primary),
          title: Text(title, style: MW.label),
          subtitle: Text('${sources.length} Abschnitt(e) · nicht fachlich geprüft', style: MW.small),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            for (final s in sources)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.titel}: ${s.abschnitt}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.ink)),
                  const SizedBox(height: 4),
                  Text(s.text, style: const TextStyle(fontSize: 13, color: MW.ink)),
                  const SizedBox(height: 4),
                  Text('Quelle: ${s.quelle}', style: MW.tiny),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class ReplyBubble extends StatelessWidget {
  final String question;
  final Reply reply;
  const ReplyBubble({super.key, required this.question, required this.reply});

  String get _modeLabel => switch (reply.mode) {
        'regel' => 'Regelwerk ${reply.rule ?? ''}',
        'extraktiv' => reply.rule == 'R-15' ? 'Auszug (Sprachmodell nicht verfügbar, R-15)' : 'Auszug aus der Wissensbasis',
        'sprachmodell' => 'Vom Sprachmodell umformuliert, Quellen unten',
        _ => 'Kein Treffer',
      };

  @override
  Widget build(BuildContext context) {
    final warn = reply.rule == 'R-10';
    return Padding(
      padding: const EdgeInsets.only(top: MW.gap),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(left: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: MW.primary, borderRadius: BorderRadius.circular(14)),
            child: Text(question, style: const TextStyle(fontSize: 15, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 24),
          child: (warn ? MwCard.danger : MwCard.new)(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_modeLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: warn ? MW.danger : MW.muted)),
              const SizedBox(height: 6),
              Text(reply.text, style: const TextStyle(fontSize: 14, color: MW.ink)),
            ]),
          ),
        ),
        if (reply.sources.isNotEmpty) ...[const SizedBox(height: 8), SourceList(reply.sources, title: 'Quellen')],
      ]),
    );
  }
}
