import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Spracheingabe (Wunsch 8, specs/06-privacy.md Abschnitt 7).
/// Audio wird von Move Well weder gespeichert noch an das Backend gesendet.
abstract class SpeechInput {
  /// Bereitet die Erkennung vor und fragt die Mikrofon-Berechtigung ab. false = nicht verfügbar.
  Future<bool> initialize();

  /// Startet die Erkennung. [onResult] liefert den bisher erkannten Text, [done] beim Ende.
  Future<void> start(void Function(String words, bool done) onResult);
  Future<void> stop();
}

/// Bestätigung des Datenschutz-Hinweises vor der ersten Nutzung (06-privacy.md §7).
abstract class SpeechConsent {
  Future<bool> accepted();
  Future<void> accept();
}

class DeviceSpeechInput implements SpeechInput {
  final _stt = SpeechToText();
  bool _ready = false;

  @override
  Future<bool> initialize() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize();
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  @override
  Future<void> start(void Function(String words, bool done) onResult) => _stt.listen(
        onResult: (r) => onResult(r.recognizedWords, r.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: 'de_DE',
          partialResults: true,
          cancelOnError: true,
          // Wo möglich auf dem Gerät erkennen (iOS), 06-privacy.md §7.
          onDevice: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS,
        ),
      );

  @override
  Future<void> stop() => _stt.stop();
}

class PrefsSpeechConsent implements SpeechConsent {
  static const _key = 'movewell_stt_hinweis';
  @override
  Future<bool> accepted() async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;
  @override
  Future<void> accept() async => (await SharedPreferences.getInstance()).setBool(_key, true);
}

class MemorySpeechConsent implements SpeechConsent {
  bool value;
  MemorySpeechConsent([this.value = false]);
  @override
  Future<bool> accepted() async => value;
  @override
  Future<void> accept() async => value = true;
}

/// Austauschbar für Tests.
class Speech {
  static SpeechInput input = DeviceSpeechInput();
  static SpeechConsent consent = PrefsSpeechConsent();
}

const speechHinweis = 'Die Spracheingabe nutzt die Spracherkennung deines Geräts oder Browsers. '
    'Je nach Gerät kann dabei Audio an Server von Google oder Apple gehen. '
    'Move Well speichert kein Audio und sendet keines an das eigene Backend. '
    'Der erkannte Text erscheint im Feld und wird erst gesendet, wenn du ihn abschickst. '
    'Tippen ist immer möglich.';
