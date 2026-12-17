import 'package:shared_preferences/shared_preferences.dart';

/// Speichert lokal nur das Anmelde-Token, keine Gesundheitsdaten (06-privacy.md, Abschnitt 9).
abstract class TokenStorage {
  Future<String?> load();
  Future<void> save(String token);
  Future<void> clear();
}

class PrefsTokenStorage implements TokenStorage {
  static const _key = 'movewell_token';
  static const _alteProfilId = 'movewell_profile_id'; // vor den Konten (2026-11-23), wird entfernt
  @override
  Future<String?> load() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_alteProfilId);
    return p.getString(_key);
  }

  @override
  Future<void> save(String token) async => (await SharedPreferences.getInstance()).setString(_key, token);
  @override
  Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}

class MemoryTokenStorage implements TokenStorage {
  String? token;
  MemoryTokenStorage([this.token]);
  @override
  Future<String?> load() async => token;
  @override
  Future<void> save(String t) async => token = t;
  @override
  Future<void> clear() async => token = null;
}
