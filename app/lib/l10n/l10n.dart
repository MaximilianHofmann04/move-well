import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Sprachauswahl (specs/02-dialog.md, Abschnitt 2b). Unterstützt: Deutsch (Standard) und Englisch.
const supportedLanguages = ['de', 'en'];

/// Texte der App. Ohne Localizations im Baum (z. B. in einzelnen Widget-Tests) gilt Deutsch.
extension L10nContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? lookupAppLocalizations(const Locale('de'));
}

/// Speichert die gewählte Sprache nur lokal auf dem Gerät (06-privacy.md, Abschnitt 8).
abstract class LanguageStorage {
  Future<String?> load();
  Future<void> save(String code);
}

class PrefsLanguageStorage implements LanguageStorage {
  static const _key = 'movewell_sprache';
  @override
  Future<String?> load() async => (await SharedPreferences.getInstance()).getString(_key);
  @override
  Future<void> save(String code) async => (await SharedPreferences.getInstance()).setString(_key, code);
}

class MemoryLanguageStorage implements LanguageStorage {
  String? code;
  MemoryLanguageStorage([this.code]);
  @override
  Future<String?> load() async => code;
  @override
  Future<void> save(String c) async => code = c;
}

/// Aktuelle Sprache der App.
class LanguageController extends ValueNotifier<Locale> {
  final LanguageStorage storage;
  LanguageController(this.storage, [Locale initial = const Locale('de')]) : super(initial);

  /// Gespeicherte Wahl, sonst Deutsch (Standard, 02-dialog.md Abschnitt 2b).
  static Future<LanguageController> load(LanguageStorage storage) async {
    String? saved;
    try {
      saved = await storage.load();
    } catch (_) {
      saved = null; // ohne Speicher gilt Deutsch
    }
    final code = supportedLanguages.contains(saved) ? saved! : 'de';
    return LanguageController(storage, Locale(code));
  }

  Future<void> select(String code) async {
    if (!supportedLanguages.contains(code) || code == value.languageCode) return;
    value = Locale(code);
    try {
      await storage.save(code);
    } catch (_) {
      // Wahl gilt trotzdem für diese Sitzung
    }
  }
}

/// Fehlermeldung für die Anzeige. Meldungen des Backends bleiben deutsch (05-api.md).
String apiError(AppLocalizations l, ApiException e) => e.status == 0 && e.url != null ? l.backendUnreachable(e.url!) : e.message;
