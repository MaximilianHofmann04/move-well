import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../api/token_storage.dart';

/// Anmeldestatus der App (specs/02-dialog.md, Abschnitt 2c). Ohne Konto zeigt die App nur den Anmelde-Screen.
class AuthController extends ChangeNotifier {
  final ApiClient api;
  final TokenStorage storage;
  Account? account;

  /// true, wenn die Anmeldung abgelaufen ist; der Anmelde-Screen zeigt dann einen Hinweis.
  bool expired = false;

  AuthController(this.api, this.storage, {this.account}) {
    api.onUnauthorized = _expire;
  }

  /// Beim Start: gespeichertes Token prüfen. Ungültig → abmelden; Backend nicht erreichbar → Anmelde-Screen.
  Future<void> restore() async {
    final t = await storage.load();
    if (t == null) return;
    api.token = t;
    try {
      account = await api.me();
    } on ApiException catch (e) {
      account = null;
      if (e.status == 401) await _clearLocal();
    }
    notifyListeners();
  }

  Future<void> _signedIn(Account a, String token) async {
    api.token = token;
    await storage.save(token);
    account = a;
    expired = false;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final (a, t) = await api.login(username, password);
    await _signedIn(a, t);
  }

  Future<void> register(String username, String password) async {
    final (a, t) = await api.register(username, password);
    await _signedIn(a, t);
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } on ApiException {
      // lokal trotzdem abmelden
    }
    await _clearLocal();
    notifyListeners();
  }

  /// Löscht Konto, Profil, Verlauf und Sperren im Backend (06-privacy.md, Abschnitt 9).
  Future<void> deleteAccount() async {
    await api.deleteAccount();
    await _clearLocal();
    notifyListeners();
  }

  Future<void> _clearLocal() async {
    api.token = null;
    account = null;
    await storage.clear();
  }

  void _expire() {
    if (account == null) return;
    expired = true;
    _clearLocal().then((_) => notifyListeners());
  }
}
