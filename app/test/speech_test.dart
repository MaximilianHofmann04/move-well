import 'package:app/speech/speech_input.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/mw_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/l10n/l10n.dart';

/// Simulierte Spracherkennung: Tests geben Ergebnisse über [emit] vor.
class FakeSpeech implements SpeechInput {
  bool available = true;
  bool started = false;
  int stops = 0;
  void Function(String, bool)? _onResult;

  void emit(String words, {bool done = false}) => _onResult?.call(words, done);

  String? locale;

  @override
  Future<bool> initialize() async => available;

  @override
  Future<void> start(String localeId, void Function(String words, bool done) onResult) async {
    started = true;
    locale = localeId;
    _onResult = onResult;
  }

  @override
  Future<void> stop() async => stops++;
}

final de = lookupAppLocalizations(const Locale('de'));

void main() {
  late FakeSpeech speech;
  late MemorySpeechConsent consent;
  late TextEditingController ctrl;
  late List<String> submitted;

  setUp(() {
    speech = FakeSpeech();
    consent = MemorySpeechConsent();
    Speech.input = speech;
    Speech.consent = consent;
    ctrl = TextEditingController();
    submitted = [];
  });

  Future<void> pumpField(WidgetTester t) => t.pumpWidget(MaterialApp(
      theme: MW.theme(),
      home: Scaffold(body: MwTextField(fieldKey: 'f', controller: ctrl, onSubmitted: submitted.add))));

  testWidgets('Hinweis vor der ersten Nutzung; ohne Bestätigung kein Mikrofon', (t) async {
    await pumpField(t);
    await t.tap(find.byKey(const Key('f_mic')));
    await t.pumpAndSettle();
    expect(find.text(de.speechHint), findsOneWidget);
    await t.tap(find.byKey(const Key('stt_decline')));
    await t.pumpAndSettle();
    expect(speech.started, isFalse);
    expect(consent.value, isFalse);
  });

  testWidgets('Erkannter Text landet im Feld, wird aber nicht gesendet', (t) async {
    await pumpField(t);
    ctrl.text = 'Seit gestern';
    await t.tap(find.byKey(const Key('f_mic')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('stt_accept')));
    await t.pumpAndSettle();
    expect(speech.started, isTrue);
    expect(consent.value, isTrue);
    speech.emit('zieht der');
    speech.emit('zieht der Nacken', done: true);
    await t.pump();
    expect(ctrl.text, 'Seit gestern zieht der Nacken');
    expect(submitted, isEmpty);
  });

  testWidgets('Nach Bestätigung kein erneuter Hinweis; zweites Tippen beendet die Aufnahme', (t) async {
    consent.value = true;
    await pumpField(t);
    await t.tap(find.byKey(const Key('f_mic')));
    await t.pumpAndSettle();
    expect(find.text(de.speechHint), findsNothing);
    expect(speech.started, isTrue);
    await t.tap(find.byKey(const Key('f_mic')));
    await t.pumpAndSettle();
    expect(speech.stops, 1);
  });

  testWidgets('Nicht verfügbar: Hinweis, Tippen bleibt möglich', (t) async {
    consent.value = true;
    speech.available = false;
    await pumpField(t);
    await t.tap(find.byKey(const Key('f_mic')));
    await t.pumpAndSettle();
    expect(find.textContaining('nicht verfügbar'), findsOneWidget);
    expect(speech.started, isFalse);
    await t.enterText(find.byKey(const Key('f')), 'getippt');
    expect(ctrl.text, 'getippt');
  });

  testWidgets('Spracheingabe erkennt die eingestellte Sprache (02-dialog.md 2b)', (t) async {
    consent.value = true;
    for (final (code, locale) in [('de', 'de_DE'), ('en', 'en_GB')]) {
      await t.pumpWidget(MaterialApp(
          theme: MW.theme(),
          locale: Locale(code),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: MwTextField(fieldKey: 'f', controller: ctrl))));
      await t.tap(find.byKey(const Key('f_mic')));
      await t.pumpAndSettle();
      expect(speech.locale, locale);
      await t.tap(find.byKey(const Key('f_mic'))); // beenden
      await t.pumpAndSettle();
    }
  });
}
