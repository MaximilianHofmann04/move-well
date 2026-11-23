import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

/// Einsicht, Export und vollständige Löschung (Skizze 07, specs/06-privacy.md).
class MyDataScreen extends StatefulWidget {
  final ApiClient api;
  final AuthController auth;
  const MyDataScreen({super.key, required this.api, required this.auth});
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
      final pid = widget.auth.account?.profileId;
      final p = pid == null ? null : await widget.api.profile(pid);
      setState(() {
        _pid = pid;
        _profile = p;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = apiError(context.l10n, e));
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
    final l = context.l10n;
    final p = _profile!;
    final blocks = (p['blocks'] as List?) ?? [];
    final sessions = (p['sessions'] as List?) ?? [];
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: Text(l.storedData, style: MW.question),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.profileId(_pid ?? ''), style: MW.small),
          const SizedBox(height: 12),
          Text(l.storedSessions(sessions.length), style: MW.body),
          const SizedBox(height: 8),
          Text(l.blockedExercises(blocks.isEmpty ? l.none : blocks.map((b) => '${b['exercise_id']} (${b['rule']})').join(', ')),
              key: const Key('blocks'), style: MW.body),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close))],
      ),
    );
  }

  Future<void> _export() async {
    final l = context.l10n;
    final json = const JsonEncoder.withIndent('  ').convert(_profile);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: Text(l.exportTitle, style: MW.question),
        content: SingleChildScrollView(child: SelectableText(json, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: json));
              if (c.mounted) Navigator.pop(c);
            },
            child: Text(l.copy),
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close)),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: Text(l.deleteAllQuestion, style: MW.question),
        content: Text(l.deleteAllText, style: MW.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(
            key: const Key('confirm_delete'),
            style: FilledButton.styleFrom(backgroundColor: MW.danger),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.deleteFinal),
          ),
        ],
      ),
    );
    if (ok != true || _pid == null) return;
    try {
      await widget.api.deleteProfile(_pid!);
      setState(() {
        _profile = null;
        _message = l.deleted;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = apiError(l, e));
    }
  }

  /// Konto löschen (06-privacy.md, Abschnitt 9): Konto, Profil, Verlauf, Feedback und Sperren.
  Future<void> _deleteAccount() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MW.surface,
        title: Text(l.deleteAccountQuestion, style: MW.question),
        content: Text(l.deleteAccountText, style: MW.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(
            key: const Key('confirm_delete_account'),
            style: FilledButton.styleFrom(backgroundColor: MW.danger),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.deleteAccount),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.auth.deleteAccount();
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = apiError(l, e));
    }
  }

  Widget _accountCard(AppLocalizations l) => MwCard(
        key: const Key('account_card'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.accountTitle, style: MW.label),
          const SizedBox(height: 4),
          Text(l.loggedInAs(widget.auth.account?.username ?? ''), style: MW.small),
          const SizedBox(height: MW.gap),
          MwButton(l.logout, key: const Key('logout'), kind: MwButtonKind.secondary, icon: Icons.logout, onPressed: widget.auth.logout),
          const SizedBox(height: 8),
          MwButton(l.deleteAccount, key: const Key('delete_account'), kind: MwButtonKind.danger, onPressed: _deleteAccount),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = _profile;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: MW.pad, children: [
        Text(l.navMyData, style: MW.h1),
        const SizedBox(height: MW.gap),
        _accountCard(l),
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
                Expanded(child: Text(l.saveHistory, style: MW.label)),
                Switch(key: const Key('consent_toggle'), value: p != null, onChanged: p == null ? null : (_) => _delete()),
              ]),
              const SizedBox(height: 4),
              Text(
                p == null ? l.noStoredData : l.consentGiven(_consentDate),
                style: MW.small,
              ),
            ]),
          ),
          if (p != null) ...[
            const SizedBox(height: MW.gap),
            MwButton(l.viewData, key: const Key('view'), kind: MwButtonKind.secondary, onPressed: _view),
            const SizedBox(height: MW.gap),
            MwButton(l.exportData, key: const Key('export'), kind: MwButtonKind.secondary, onPressed: _export),
            const SizedBox(height: MW.gap),
            MwCard.danger(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.deleteAllTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: MW.danger)),
                const SizedBox(height: 8),
                Text(l.deleteAllNote, style: const TextStyle(fontSize: 12, color: MW.ink)),
                const SizedBox(height: 8),
                MwButton(l.deleteFinal, key: const Key('delete'), kind: MwButtonKind.danger, onPressed: _delete),
              ]),
            ),
          ],
        ],
        if (p != null && (p['blocks'] as List? ?? []).isNotEmpty) ...[
          const SizedBox(height: MW.gap),
          Text(l.blockedExercises((p['blocks'] as List).map((b) => '${b['exercise_id']} (${b['rule']})').join(', ')), style: MW.small),
        ],
      ]),
    );
  }
}
