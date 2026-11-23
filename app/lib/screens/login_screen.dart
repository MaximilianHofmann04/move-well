import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

/// Anmelden / Registrieren (specs/02-dialog.md, Abschnitt 2c). Ohne Konto ist die App nicht nutzbar.
class LoginScreen extends StatefulWidget {
  final AuthController auth;
  const LoginScreen({super.key, required this.auth});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  String _message(AppLocalizations l, ApiException e) => switch (e.status) {
        401 => l.loginFailed,
        409 => l.usernameTaken,
        400 => l.registerInvalid,
        429 => l.tooManyAttempts,
        _ => apiError(l, e),
      };

  Future<void> _submit() async {
    final l = context.l10n;
    if (_register && _pw.text != _pw2.text) {
      setState(() => _error = l.passwordMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await widget.auth.register(_user.text.trim(), _pw.text);
      } else {
        await widget.auth.login(_user.text.trim(), _pw.text);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _message(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _field(String label) => InputDecoration(labelText: label);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListView(padding: MW.pad, children: [
      Text(_register ? l.registerTitle : l.loginTitle, style: MW.h1),
      const SizedBox(height: MW.gap),
      Text(_register ? l.registerIntro : l.loginIntro, style: MW.bodyMuted),
      const SizedBox(height: MW.gap),
      if (widget.auth.expired && !_register) ...[
        MwCard.primary(child: Text(l.sessionExpired, key: const Key('session_expired'), style: const TextStyle(fontSize: 14, color: MW.ink))),
        const SizedBox(height: MW.gap),
      ],
      if (_error != null) ...[
        MwCard.danger(child: Text(_error!, key: const Key('login_error'), style: const TextStyle(fontSize: 14, color: MW.danger))),
        const SizedBox(height: MW.gap),
      ],
      TextField(
        key: const Key('login_username'),
        controller: _user,
        autofillHints: const [AutofillHints.username],
        autocorrect: false,
        decoration: _field(l.username),
        textInputAction: TextInputAction.next,
      ),
      const SizedBox(height: MW.gap),
      TextField(
        key: const Key('login_password'),
        controller: _pw,
        obscureText: true,
        autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
        decoration: _field(l.password),
        onSubmitted: _register ? null : (_) => _submit(),
      ),
      if (_register) ...[
        const SizedBox(height: MW.gap),
        TextField(
          key: const Key('login_password2'),
          controller: _pw2,
          obscureText: true,
          decoration: _field(l.passwordRepeat),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 8),
        Text(l.registerRules, style: MW.small),
      ],
      const SizedBox(height: MW.gap),
      MwButton(_register ? l.registerButton : l.loginTitle, key: const Key('login_submit'), onPressed: _busy ? null : _submit),
      const SizedBox(height: 8),
      TextButton(
        key: const Key('login_switch'),
        onPressed: _busy
            ? null
            : () => setState(() {
                  _register = !_register;
                  _error = null;
                }),
        child: Text(_register ? l.toLogin : l.toRegister),
      ),
    ]);
  }
}

/// Konto-Menü rechts oben: Benutzername und „Abmelden“.
class AccountMenu extends StatelessWidget {
  final AuthController auth;
  const AccountMenu({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopupMenuButton<String>(
      key: const Key('account_menu'),
      tooltip: l.accountTitle,
      color: MW.surface,
      position: PopupMenuPosition.under,
      onSelected: (v) {
        if (v == 'logout') auth.logout();
      },
      itemBuilder: (_) => [
        PopupMenuItem(enabled: false, child: Text(l.loggedInAs(auth.account?.username ?? ''), style: MW.small)),
        PopupMenuItem(
          key: const Key('account_logout'),
          value: 'logout',
          child: Row(children: [const Icon(Icons.logout, size: 18, color: MW.ink), const SizedBox(width: 10), Text(l.logout, style: MW.body)]),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(border: Border.all(color: MW.border), borderRadius: BorderRadius.circular(10)),
        child: const Icon(Icons.person_outline, size: 18, color: MW.ink),
      ),
    );
  }
}
