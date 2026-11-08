import 'package:app/api/api_client.dart';
import 'package:app/api/models.dart';
import 'package:app/api/profile_storage.dart';
import 'package:app/main.dart';
import 'package:app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake-Backend mit synthetischen Antworten. Die Logik liegt im Go-Backend,
/// hier wird nur geprüft, dass die Oberfläche die Antworten korrekt darstellt.
class FakeApi implements ApiClient {
  final List<String> calls = [];
  bool warn = false;

  SessionView _q(String id, String text, String type, List<AnswerOption> opts, {String? pid}) => SessionView(
      sessionId: 's1', profileId: pid, consent: pid != null, kiHinweis: 'KI', state: 'frage', questionNr: 1, questionTotal: 11,
      question: Question(id, text, type, opts, false, null));

  /// Nächste Frage, die der Fake nach F1 liefert, wenn [askQuestion] gesetzt ist.
  bool askQuestion = false;

  @override
  Future<SessionView> startSession({required bool consent, String? profileId}) async {
    calls.add('start:$consent');
    return _q('F1', 'Bist du mindestens 18 Jahre alt?', 'yesno', [AnswerOption('ja', 'Ja'), AnswerOption('nein', 'Nein')],
        pid: consent ? 'p1' : null);
  }

  @override
  Future<SessionView> answer(String sessionId, String questionId, Object value) async {
    calls.add('answer:$questionId=$value');
    if (questionId == 'F1' && value == 'nein') {
      return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'ende',
          decision: Decision('ende_alter', ['R-01'], ['Dieser Dienst ist nur für Erwachsene ab 18 Jahren.'], false, []));
    }
    if (askQuestion && questionId == 'F1') {
      return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'frage', questionNr: 7, questionTotal: 11,
          question: Question('F3', 'Wie stark sind deine Schmerzen jetzt?', 'number', [], false, null));
    }
    if (warn) {
      return SessionView(
          sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'ende',
          decision: Decision('warnzeichen', ['R-02'], ['Bitte suche umgehend ärztliche Hilfe.'], true, []),
          erklaerung: [Source('warnzeichen#x', 'Warnzeichen', 'Was passiert?', 'Keine Übungen.', 'specs/01-rules.md', 'entwurf', 0)]);
    }
    return SessionView(
        sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'uebung', progressCurrent: 1, progressTotal: 2,
        exercise: Exercise('N-01', 'Sanftes Kopfnicken im Sitzen', 'nacken', 'TODO Team', 'TODO Team',
            [ExerciseStep(1, 'TODO Team')], ['Schwindel'], 'entwurf', 'Schmerz ≤ 6/10'));
  }

  @override
  Future<SessionView> feedback(String sessionId, String exerciseId, String rating, {bool newSymptoms = false}) async {
    calls.add('feedback:$exerciseId=$rating');
    return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'ende', endRules: ['R-12'],
        notices: [Notice('R-12', 'Brich die Übung sofort ab.')]);
  }

  @override
  Future<(Reply, SessionView)> message(String sessionId, String text) async =>
      (Reply('Antwort', null, 'extraktiv', [], false), await answer(sessionId, 'x', text));

  @override
  Future<Reply> ask(String question) async {
    calls.add('ask:$question');
    if (question.contains('Ibuprofen')) return Reply('Das liegt außerhalb meines Angebots.', 'R-14', 'regel', [], false);
    return Reply('Trifft ein Warnzeichen zu, schlägt Move Well keine Übungen vor.', null, 'extraktiv',
        [Source('warnzeichen#a', 'Warnzeichen und Sicherheitsregeln', 'Was passiert bei einem Warnzeichen?', 'Text', 'specs/01-rules.md', 'entwurf', 0.4)], false);
  }

  Map<String, dynamic>? stored = {
    'id': 'p1',
    'blocks': [{'exercise_id': 'N-02', 'rule': 'R-12'}],
    'sessions': [{}],
  };

  @override
  Future<Map<String, dynamic>?> profile(String profileId) async => stored;

  @override
  Future<bool> deleteProfile(String profileId) async {
    calls.add('delete:$profileId');
    stored = null;
    return true;
  }
}

Future<void> pump(WidgetTester t, FakeApi api, [ProfileStorage? storage, Size size = const Size(800, 1600)]) async {
  await t.binding.setSurfaceSize(size);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MoveWellApp(api: api, storage: storage ?? MemoryProfileStorage()));
  await t.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

Future<void> startAdult(WidgetTester t) async {
  await tapKey(t, 'age');
  await tapKey(t, 'start');
}

void main() {
  testWidgets('Start wie Skizze 01: Willkommen, Alter, Einwilligung, KI-Badge', (t) async {
    await pump(t, FakeApi());
    expect(find.text('Willkommen bei Move Well'), findsOneWidget);
    expect(find.text('Ich bin 18 Jahre oder älter'), findsOneWidget);
    expect(find.text('Verlauf speichern (optional)'), findsOneWidget);
    expect(find.text('KI-Assistent'), findsOneWidget);
    expect(find.text(footerText), findsOneWidget);
  });

  testWidgets('Ohne Altersbestätigung wird F1 mit Nein beantwortet (R-01)', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await tapKey(t, 'start');
    expect(api.calls, contains('answer:F1=nein'));
    expect(find.text('Nur für Erwachsene'), findsOneWidget);
  });

  testWidgets('Schmerzskala 0–10 und Fortschritt', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    expect(api.calls, contains('answer:F1=ja'));
    expect(find.text('Frage 7 von 11'), findsOneWidget);
    expect(find.text('stärkster Schmerz'), findsOneWidget);
    await tapKey(t, 'pain_4');
    await tapKey(t, 'submit');
    expect(api.calls, contains('answer:F3=4'));
  });

  testWidgets('Übung in Schritten, dann Feedback „Schmerz“ beendet nach R-12', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await startAdult(t);
    expect(find.text('Sanftes Kopfnicken im Sitzen'), findsOneWidget);
    expect(find.text('Uni-Prototyp, nicht fachlich geprüft'), findsOneWidget);
    expect(find.text('Schritt 1 von 1'), findsOneWidget);
    await tapKey(t, 'next_step');
    expect(find.text('Wie hat sich die Übung angefühlt?'), findsOneWidget);
    await tapKey(t, 'fb_schmerz');
    await tapKey(t, 'fb_submit');
    expect(api.calls, contains('feedback:N-01=schmerz'));
    expect(find.text('Übung abgebrochen'), findsOneWidget);
    expect(find.textContaining('R-12'), findsWidgets);
  });

  testWidgets('Warnzeichen wie Skizze 04: Hinweis, Notfall, Notruf-Button, Erklärung', (t) async {
    final api = FakeApi()..warn = true;
    await pump(t, api);
    await startAdult(t);
    expect(find.text('Bitte lass dich ärztlich abklären'), findsOneWidget);
    expect(find.byKey(const Key('notruf')), findsOneWidget);
    expect(find.text('Notruf 144 anrufen'), findsOneWidget);
    expect(find.text('Warum? Erklärung aus der Wissensbasis'), findsOneWidget);
    expect(find.text('Sanftes Kopfnicken im Sitzen'), findsNothing);
  });

  testWidgets('Einwilligung speichert Profil-ID lokal', (t) async {
    final storage = MemoryProfileStorage();
    await pump(t, FakeApi(), storage);
    await tapKey(t, 'consent');
    await startAdult(t);
    expect(storage.id, 'p1');
  });

  testWidgets('Wissensbasis zeigt Antwort mit Quellen und R-14', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await t.tap(find.text('Wissen'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('kb_input')), 'Wie viel Ibuprofen?');
    await t.tap(find.byKey(const Key('kb_send')));
    await t.pumpAndSettle();
    expect(find.text('Regelwerk R-14'), findsOneWidget);
    await t.tap(find.text('Was passiert bei Warnzeichen?'));
    await t.pumpAndSettle();
    expect(find.text('Auszug aus der Wissensbasis'), findsOneWidget);
    expect(find.text('Quellen'), findsOneWidget);
  });

  testWidgets('Meine Daten wie Skizze 07: Einsicht und vollständige Löschung', (t) async {
    final api = FakeApi();
    final storage = MemoryProfileStorage('p1');
    await pump(t, api, storage);
    await t.tap(find.text('Meine Daten'));
    await t.pumpAndSettle();
    expect(find.text('Gespeicherte Daten ansehen'), findsOneWidget);
    expect(find.textContaining('N-02 (R-12)'), findsOneWidget);
    await tapKey(t, 'delete');
    await t.tap(find.byKey(const Key('confirm_delete')));
    await t.pumpAndSettle();
    expect(api.calls, contains('delete:p1'));
    expect(storage.id, isNull);
    expect(find.text('Alle Daten wurden gelöscht.'), findsOneWidget);
  });

  testWidgets('Handybreite 360 px ohne Layout-Überlauf', (t) async {
    for (final warn in [true, false]) {
      final api = FakeApi()..warn = warn;
      await pump(t, api, null, const Size(360, 740));
      await startAdult(t);
      expect(find.byKey(Key(warn ? 'restart' : 'next_step'), skipOffstage: false), findsOneWidget);
      if (!warn) {
        await tapKey(t, 'next_step');
        expect(find.text('Wie hat sich die Übung angefühlt?'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    }
    final api = FakeApi()..askQuestion = true;
    await pump(t, api, null, const Size(360, 740));
    await startAdult(t);
    expect(find.byKey(const Key('pain_10')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
