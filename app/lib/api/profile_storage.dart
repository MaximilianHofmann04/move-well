import 'package:shared_preferences/shared_preferences.dart';

/// Speichert lokal nur die pseudonyme Profil-ID, keine Gesundheitsdaten.
abstract class ProfileStorage {
  Future<String?> load();
  Future<void> save(String id);
  Future<void> clear();
}

class PrefsProfileStorage implements ProfileStorage {
  static const _key = 'movewell_profile_id';
  @override
  Future<String?> load() async => (await SharedPreferences.getInstance()).getString(_key);
  @override
  Future<void> save(String id) async => (await SharedPreferences.getInstance()).setString(_key, id);
  @override
  Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}

class MemoryProfileStorage implements ProfileStorage {
  String? id;
  MemoryProfileStorage([this.id]);
  @override
  Future<String?> load() async => id;
  @override
  Future<void> save(String v) async => id = v;
  @override
  Future<void> clear() async => id = null;
}
