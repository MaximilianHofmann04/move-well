import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme.dart';

/// Sprachauswahl rechts oben (specs/02-dialog.md, Abschnitt 2b): Flagge und Name der Sprache.
/// Die Flaggen sind gezeichnet, weil Flaggen-Emojis nicht überall angezeigt werden (z. B. Chrome unter Windows).
class LanguageMenu extends StatelessWidget {
  final LanguageController controller;
  const LanguageMenu({super.key, required this.controller});

  /// Name jeder Sprache in der Sprache selbst.
  static const names = {'de': 'Deutsch', 'en': 'English'};

  @override
  Widget build(BuildContext context) {
    final current = controller.value.languageCode;
    return PopupMenuButton<String>(
      key: const Key('language_menu'),
      tooltip: context.l10n.languageTooltip,
      initialValue: current,
      color: MW.surface,
      position: PopupMenuPosition.under,
      onSelected: controller.select,
      itemBuilder: (_) => [
        for (final code in supportedLanguages)
          PopupMenuItem(
            key: Key('language_$code'),
            value: code,
            child: Row(children: [
              LanguageFlag(code),
              const SizedBox(width: 10),
              Expanded(child: Text(names[code]!, style: MW.body)),
              if (code == current) const Icon(Icons.check, size: 18, color: MW.primary),
            ]),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(border: Border.all(color: MW.border), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          LanguageFlag(current),
          const SizedBox(width: 6),
          Text(names[current]!, key: const Key('language_current'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MW.ink)),
          const Icon(Icons.arrow_drop_down, size: 18, color: MW.muted),
        ]),
      ),
    );
  }
}

/// Kleine Flagge: Deutschland für Deutsch, Vereinigtes Königreich für Englisch.
class LanguageFlag extends StatelessWidget {
  final String code;
  final double width;
  const LanguageFlag(this.code, {super.key, this.width = 21});

  @override
  Widget build(BuildContext context) => Container(
        key: Key('flag_$code'),
        width: width,
        height: width * 2 / 3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: MW.border, width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(painter: code == 'en' ? _UnionJackPainter() : _GermanFlagPainter()),
      );
}

class _GermanFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height / 3;
    final p = Paint();
    for (final (i, c) in [const Color(0xFF000000), const Color(0xFFDD0000), const Color(0xFFFFCE00)].indexed) {
      canvas.drawRect(Rect.fromLTWH(0, i * h, size.width, h + 0.5), p..color = c);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _UnionJackPainter extends CustomPainter {
  static const _blue = Color(0xFF012169);
  static const _red = Color(0xFFC8102E);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _blue);
    final diag = Paint()..style = PaintingStyle.stroke;
    void diagonals(Color c, double stroke) {
      diag
        ..color = c
        ..strokeWidth = stroke;
      canvas
        ..drawLine(Offset.zero, Offset(w, h), diag)
        ..drawLine(Offset(w, 0), Offset(0, h), diag);
    }

    diagonals(Colors.white, h * 0.2);
    diagonals(_red, h * 0.07);
    final fill = Paint()..color = Colors.white;
    var t = h / 3;
    canvas
      ..drawRect(Rect.fromLTWH(0, (h - t) / 2, w, t), fill)
      ..drawRect(Rect.fromLTWH((w - t) / 2, 0, t, h), fill);
    fill.color = _red;
    t = h / 5;
    canvas
      ..drawRect(Rect.fromLTWH(0, (h - t) / 2, w, t), fill)
      ..drawRect(Rect.fromLTWH((w - t) / 2, 0, t, h), fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
