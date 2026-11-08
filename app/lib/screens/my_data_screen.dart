import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/profile_storage.dart';
import '../theme.dart';

/// Einsicht, Export und vollständige Löschung (Skizze 07, specs/06-privacy.md).
class MyDataScreen extends StatefulWidget {
  final ApiClient api;
  final ProfileStorage storage;
  const MyDataScreen({super.key, required this.api, required this.storage});
  @override
  State<MyDataScreen> createState() => _MyDataScreenState();
}

class _MyDataScreenState extends State<MyDataScreen> {
  String? _pid;
  Map<String, dynamic>? _profile;
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pid = await widget.storage.load();
      final p = pid == null ? null : await widget.api.profile(pid);
      setState(() {
        _pid = pid;
        _profile = p;
      });
    } on ApiException catch (e) {
      setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _consentDate {
    final raw = _profile?['consent_at'] as String?;
    final d = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year}';
  }

  Future<void> _view() async {
    final p = _profile!;
    final blocks = (p['blocks'] as List?) ?? [];
    final sessions = (p['sessions'] as List?) ?? [];
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: const Text('Gespeicherte Daten', style: MW.question),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pseudonyme Profil-ID: $_pid', style: MW.small),
          const SizedBox(height: 12),
          Text('Gespeicherte Sitzungen: ${sessions.length}', style: MW.body),
          const SizedBox(height: 8),
          Text('Gesperrte Übungen: ${blocks.isEmpty ? 'keine' : blocks.map((b) => '${b['exercise_id']} (${b['rule']})').join(', ')}',
              key: const Key('blocks'), style: MW.body),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Schließen'))],
      ),
    );
  }

  Future<void> _export() async {
    final json = const JsonEncoder.withIndent('  ').convert(_profile);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: const Text('Export (JSON)', style: MW.question),
        content: SingleChildScrollView(child: SelectableText(json, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Kopieren'),
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Schließen')),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: const Text('Alle Daten löschen?', style: MW.question),
        content: const Text('Profil, Verlauf, Feedback und gespeicherte Übungssperren werden vollständig gelöscht. '
            'Die Einwilligung gilt damit als widerrufen.', style: MW.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
          FilledButton(
            key: const Key('confirm_delete'),
            style: FilledButton.styleFrom(backgroundColor: MW.danger),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Endgültig löschen'),
          ),
        ],
      ),
    );
    if (ok != true || _pid == null) return;
    try {
      await widget.api.deleteProfile(_pid!);
      await widget.storage.clear();
      setState(() {
        _pid = null;
        _profile = null;
        _message = 'Alle Daten wurden gelöscht.';
      });
    } on ApiException catch (e) {
      setState(() => _message = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: MW.pad, children: [
        const Text('Meine Daten', style: MW.h1),
        const SizedBox(height: MW.gap),
        if (_message != null) ...[
          MwCard.primary(child: Text(_message!, style: const TextStyle(fontSize: 14, color: MW.ink))),
          const SizedBox(height: MW.gap),
        ],
        if (_loading)
          const Center(child: CircularProgressIndicator(color: MW.primary))
        else ...[
          MwCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Verlauf speichern', style: MW.label)),
                Switch(key: const Key('consent_toggle'), value: p != null, onChanged: p == null ? null : (_) => _delete()),
              ]),
              const SizedBox(height: 4),
              Text(
                p == null
                    ? 'Keine gespeicherten Daten. Speichern kannst du beim Start einer Sitzung einschalten. Ohne Einwilligung verfällt alles nach der Sitzung.'
                    : 'Einwilligung erteilt am $_consentDate. Widerruf jederzeit möglich.',
                style: MW.small,
              ),
            ]),
          ),
          if (p != null) ...[
            const SizedBox(height: MW.gap),
            MwButton('Gespeicherte Daten ansehen', key: const Key('view'), kind: MwButtonKind.secondary, onPressed: _view),
            const SizedBox(height: MW.gap),
            MwButton('Daten exportieren', key: const Key('export'), kind: MwButtonKind.secondary, onPressed: _export),
            const SizedBox(height: MW.gap),
            MwCard.danger(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Alle Daten löschen', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: MW.danger)),
                const SizedBox(height: 8),
                const Text(
                    'Profil, Verlauf, Feedback und Übungssperren werden vollständig entfernt. Backups werden nach spätestens 30 Tagen überschrieben.',
                    style: TextStyle(fontSize: 12, color: MW.ink)),
                const SizedBox(height: 8),
                MwButton('Endgültig löschen', key: const Key('delete'), kind: MwButtonKind.danger, onPressed: _delete),
              ]),
            ),
          ],
        ],
        const SizedBox(height: MW.gap),
        const Align(alignment: Alignment.centerLeft, child: RuleAnnotation('Kap. 4.5 / 4.6 · Einwilligung, Export, vollständige Löschung')),
        if (p != null && (p['blocks'] as List? ?? []).isNotEmpty) ...[
          const SizedBox(height: MW.gap),
          Text('Gesperrte Übungen: ${(p['blocks'] as List).map((b) => '${b['exercise_id']} (${b['rule']})').join(', ')}', style: MW.small),
        ],
      ]),
    );
  }
}
