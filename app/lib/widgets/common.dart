import 'package:flutter/material.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

class DraftBadge extends StatelessWidget {
  const DraftBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: MW.primarySoft, borderRadius: BorderRadius.circular(10)),
        child: Text(context.l10n.draftBadge, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MW.primary)),
      );
}

class ReplyBubble extends StatelessWidget {
  final String question;
  final Reply reply;

  /// Übernimmt den Vorschlag (A-20). Nur gesetzt, solange die vorgeschlagene Frage noch offen ist.
  final VoidCallback? onAccept;
  const ReplyBubble({super.key, required this.question, required this.reply, this.onAccept});

  String _modeLabel(AppLocalizations l) => switch (reply.mode) {
        'vorschlag' => l.replySuggestion,
        _ => l.replyNote,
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
              Text(_modeLabel(context.l10n), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: warn ? MW.danger : MW.muted)),
              const SizedBox(height: 6),
              Text(reply.text, style: const TextStyle(fontSize: 14, color: MW.ink)),
              if (onAccept != null && reply.vorschlag?.art == 'antwort') ...[
                const SizedBox(height: 10),
                MwButton(context.l10n.accept, key: const Key('vorschlag_uebernehmen'), onPressed: onAccept),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}
