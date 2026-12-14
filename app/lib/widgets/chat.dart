import 'package:flutter/material.dart';

import '../theme.dart';

/// Sprechblasen des Chats (specs/02-dialog.md, Abschnitt 2e).
/// Der Assistent spricht links, die Nutzerin bzw. der Nutzer rechts. Inhalte kommen aus dem Backend bzw. sind feste App-Texte.
class ChatBubble extends StatelessWidget {
  final String text;
  final bool fromUser;
  final String? hint;
  final Widget? child; // z. B. Liste der Warnzeichen bei V1
  final bool highlight; // Hinweise (Notices) farbig
  const ChatBubble({super.key, required this.text, required this.fromUser, this.hint, this.child, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    if (fromUser) {
      return Padding(
        padding: const EdgeInsets.only(left: 56, bottom: 10),
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: MW.primary,
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18), topRight: Radius.circular(4), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18)),
            ),
            child: Text(text, style: const TextStyle(fontSize: 15, color: Colors.white)),
          ),
        ),
      );
    }
    return BotRow(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: highlight ? MW.accentSoft : MW.surface,
          borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4), topRight: Radius.circular(18), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18)),
          boxShadow: highlight ? null : MW.shadow,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: const TextStyle(fontSize: 15, height: 1.35, color: MW.ink)),
          if (hint != null && hint!.isNotEmpty) ...[const SizedBox(height: 6), Text(hint!, style: MW.small)],
          if (child != null) ...[const SizedBox(height: 10), child!],
        ]),
      ),
    );
  }
}

/// Zeile des Assistenten: Avatar links, Inhalt rechts daneben. [showAvatar] false rückt nur ein (Folgenachricht).
class BotRow extends StatelessWidget {
  final Widget child;
  final bool showAvatar;
  const BotRow({super.key, required this.child, this.showAvatar = true});

  @override
  Widget build(BuildContext context) => Padding(
        // Sprechblasen lassen rechts Platz, Eingaben (ohne Avatar) nutzen die volle Breite.
        padding: EdgeInsets.only(right: showAvatar ? 24 : 0, bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          showAvatar ? const BotAvatar() : const SizedBox(width: 32),
          const SizedBox(width: 8),
          Flexible(child: child),
        ]),
      );
}

class BotAvatar extends StatelessWidget {
  const BotAvatar({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: MW.accent),
        child: const Icon(Icons.self_improvement, size: 19, color: Colors.white),
      );
}
