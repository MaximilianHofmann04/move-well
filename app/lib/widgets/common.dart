import 'package:flutter/material.dart';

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
