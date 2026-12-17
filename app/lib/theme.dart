import 'package:flutter/material.dart';

import 'l10n/l10n.dart';

/// Design-Tokens aus den Figma-Skizzen „Move Well – UI-Skizzen MVP“.
class MW {
  static const bg = Color(0xFFF7F6F1);
  static const surface = Colors.white;
  static const border = Color(0xFFD9DBE0);
  static const primary = Color(0xFFD9612B);
  static const primarySoft = Color(0xFFFCEDE0);
  static const danger = Color(0xFFBF382B);
  static const dangerSoft = Color(0xFFFCEBE8);
  static const ink = Color(0xFF12203A);
  static const muted = Color(0xFF596675);
  // CHANGED (2026-12-13): Zweitfarbe gedecktes Schieferblau statt Türkis (Wunsch von Max: beißt sich nicht mit Orange).
  // Passt zur Schrift (Navy); die Puppengelenke nutzen eine hellere Stufe (#5A7397).
  static const accent = Color(0xFF3B5578);
  static const accentSoft = Color(0xFFE7ECF3);
  static const okSoft = accentSoft;
  static const ok = accent;
  static const shadow = [BoxShadow(color: Color(0x14122033), blurRadius: 14, offset: Offset(0, 4))];
  static const placeholder = Color(0xFFEDEDEB);

  static const gap = 16.0;
  static const pad = EdgeInsets.all(20);

  static const h1 = TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink);
  static const h2 = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: ink);
  static const question = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink);
  static const body = TextStyle(fontSize: 15, color: ink);
  static const bodyMuted = TextStyle(fontSize: 15, color: muted);
  static const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink);
  static const small = TextStyle(fontSize: 12, color: muted);
  static const meta = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: muted);
  static const tiny = TextStyle(fontSize: 11, color: muted);

  static ThemeData theme() => ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
          error: danger,
          surface: surface,
          onSurface: ink,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.all(Colors.white),
          trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? ok : border),
          trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        ),
        textSelectionTheme: const TextSelectionThemeData(cursorColor: primary),
        inputDecorationTheme: InputDecorationTheme(
          hintStyle: const TextStyle(fontSize: 14, color: muted),
          filled: true,
          fillColor: surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: primary)),
        ),
      );
}

/// Weiße Karte mit feinem Rand (Radius 16) oder farbige Hinweiskarte.
class MwCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsets padding;
  const MwCard({super.key, required this.child, this.color = MW.surface, this.borderColor = MW.border, this.padding = const EdgeInsets.all(16)});

  const MwCard.danger({super.key, required this.child, this.padding = const EdgeInsets.all(16)})
      : color = MW.dangerSoft,
        borderColor = MW.danger;

  const MwCard.primary({super.key, required this.child, this.padding = const EdgeInsets.all(16)})
      : color = MW.primarySoft,
        borderColor = MW.primary;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          // Weiße Karten: weicher Schatten statt hartem Rand; farbige Hinweiskarten behalten ihren Rand.
          border: color == MW.surface ? Border.all(color: const Color(0xFFECEDF0)) : Border.all(color: borderColor.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(16),
          boxShadow: color == MW.surface ? MW.shadow : null,
        ),
        child: child,
      );
}

enum MwButtonKind { primary, secondary, danger }

/// Vollbreiter Button mit Radius 14, wie in den Skizzen.
class MwButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final MwButtonKind kind;
  final IconData? icon;
  const MwButton(this.label, {super.key, required this.onPressed, this.kind = MwButtonKind.primary, this.icon});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (kind) {
      MwButtonKind.primary => (MW.primary, Colors.white, BorderSide.none),
      MwButtonKind.danger => (MW.danger, Colors.white, BorderSide.none),
      MwButtonKind.secondary => (MW.surface, MW.ink, const BorderSide(color: MW.border)),
    };
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.45),
          disabledForegroundColor: fg.withValues(alpha: 0.8),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: side),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ]),
      ),
    );
  }
}

/// Auswahlkarte mit Radio-Kreis oder Checkbox (Skizzen 02, 03, 06).
class OptionTile extends StatelessWidget {
  final String label;
  final bool selected;
  final bool checkbox;
  final VoidCallback? onTap;
  const OptionTile({super.key, required this.label, required this.selected, this.onTap, this.checkbox = false});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: selected ? MW.primarySoft : MW.surface,
              border: Border.all(color: selected ? MW.primary : MW.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              checkbox ? _CheckMark(selected) : _RadioMark(selected),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: MW.body)),
            ]),
          ),
        ),
      );
}

class _RadioMark extends StatelessWidget {
  final bool on;
  const _RadioMark(this.on);
  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? MW.primary : Colors.transparent,
          border: Border.all(color: on ? MW.primary : MW.muted, width: 2),
        ),
      );
}

class _CheckMark extends StatelessWidget {
  final bool on;
  const _CheckMark(this.on);
  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: on ? MW.primary : Colors.transparent,
          border: Border.all(color: on ? MW.primary : MW.muted, width: 2),
          borderRadius: BorderRadius.circular(5),
        ),
        child: on ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
      );
}

/// „Frage x von y“ mit Fortschrittsbalken.
class StepProgress extends StatelessWidget {
  final String label;
  final double value;
  const StepProgress({super.key, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: MW.meta),
        const SizedBox(height: MW.gap),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: value, minHeight: 6, backgroundColor: MW.border, color: MW.primary),
        ),
      ]);
}

/// Kopfzeile mit Logo-Schriftzug, KI-Badge und rechts oben [trailing] (Sprachauswahl).
class MwHeader extends StatelessWidget implements PreferredSizeWidget {
  final Widget? trailing;
  const MwHeader({super.key, this.trailing});
  @override
  Size get preferredSize => const Size.fromHeight(53);
  @override
  Widget build(BuildContext context) => Material(
        color: MW.surface,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 53,
              // Auf schmalen Geräten werden Schriftzug und Badge kleiner, die Sprachauswahl bleibt vollständig.
              child: Row(children: [
                const Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Move Well', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: MW.primary)),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: MW.okSoft, borderRadius: BorderRadius.circular(10)),
                      child: Text(context.l10n.aiBadge, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MW.ok)),
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 10), trailing!],
              ]),
            ),
          ),
        ),
      );
}
