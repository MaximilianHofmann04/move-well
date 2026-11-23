import 'package:flutter/material.dart';

import '../speech/speech_input.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

/// Textfeld mit Mikrofon-Knopf (Wunsch 8). Der erkannte Text wird ins Feld geschrieben, nicht automatisch gesendet.
/// Schlüssel: Feld [fieldKey], Mikrofon '[fieldKey]_mic'.
class MwTextField extends StatefulWidget {
  final String fieldKey;
  final TextEditingController controller;
  final String? hintText;
  final int minLines;
  final int maxLines;
  final bool isDense;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  const MwTextField({
    super.key,
    required this.fieldKey,
    required this.controller,
    this.hintText,
    this.minLines = 1,
    this.maxLines = 1,
    this.isDense = false,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<MwTextField> createState() => _MwTextFieldState();
}

class _MwTextFieldState extends State<MwTextField> {
  bool _listening = false;

  @override
  void dispose() {
    if (_listening) Speech.input.stop();
    super.dispose();
  }

  Future<bool> _askConsent() async {
    if (await Speech.consent.accepted()) return true;
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.speechTitle),
        content: Text(context.l10n.speechHint),
        actions: [
          TextButton(key: const Key('stt_decline'), onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
          TextButton(key: const Key('stt_accept'), onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.understood)),
        ],
      ),
    );
    if (ok == true) await Speech.consent.accept();
    return ok == true;
  }

  Future<void> _toggle() async {
    if (_listening) {
      await Speech.input.stop();
      setState(() => _listening = false);
      return;
    }
    if (!await _askConsent()) return;
    if (!await Speech.input.initialize()) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(context.l10n.speechUnavailable)));
      }
      return;
    }
    if (!mounted) return;
    final locale = context.l10n.speechLocale;
    final base = widget.controller.text.trim();
    setState(() => _listening = true);
    await Speech.input.start(locale, (words, done) {
      if (!mounted) return;
      final text = base.isEmpty ? words : '$base $words';
      widget.controller.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
      widget.onChanged?.call(text);
      if (done) setState(() => _listening = false);
    });
  }

  @override
  Widget build(BuildContext context) => TextField(
        key: Key(widget.fieldKey),
        controller: widget.controller,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          hintText: widget.hintText,
          isDense: widget.isDense,
          suffixIcon: IconButton(
            key: Key('${widget.fieldKey}_mic'),
            tooltip: _listening ? context.l10n.speechStop : context.l10n.speechTitle,
            onPressed: _toggle,
            icon: Icon(_listening ? Icons.stop_circle_outlined : Icons.mic_none, color: _listening ? MW.danger : MW.primary),
          ),
        ),
      );
}
