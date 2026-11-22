import 'package:app/api/api_client.dart';
import 'package:app/api/models.dart';
import 'package:app/api/profile_storage.dart';
import 'package:app/main.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/exercise_choice.dart';
import 'package:app/widgets/question_card.dart';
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
          decision: Decision('warnzeichen', ['R-02'], ['Bitte suche umgehend ärztliche Hilfe.'], true, []));
    }
    return SessionView(
        sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'auswahl', choiceMax: 3,
        decision: Decision('uebungen', ['R-07'], ['Diese Übungen passen zu deinen Angaben.'], false, ['N-01', 'N-02']),
        candidates: [_n01, Exercise('N-02', 'Seitneigung mit Dehnung', 'nacken', '', '', [], [], 'entwurf', null, geraete: ['theraband'])]);
  }

  static final _n01 = Exercise('N-01', 'Sanftes Kopfnicken im Sitzen', 'nacken', 'TODO Team', 'TODO Team',
      [ExerciseStep(1, 'TODO Team')], ['Schwindel'], 'entwurf', 'Schmerz ≤ 6/10', muskeln: ['nacken'], geraete: ['stuhl']);

  @override
  Future<Catalog> catalog() async {
    calls.add('catalog');
    return const Catalog(muskeln: {'nacken': 'Nacken (oberer Trapezmuskel)'}, geraete: {'theraband': 'Theraband / Widerstandsband', 'stuhl': 'Stuhl'});
  }

  @override
  Future<SessionView> choose(String sessionId, List<String> exerciseIds) async {
    calls.add('choose:${exerciseIds.join(',')}');
    return SessionView(
        sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'uebung', progressCurrent: 1, progressTotal: exerciseIds.length,
        exercise: _n01);
  }

  @override
  Future<SessionView> feedback(String sessionId, String exerciseId, String rating, {bool newSymptoms = false}) async {
    calls.add('feedback:$exerciseId=$rating');
    return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'ende', endRules: ['R-12'],
        notices: [Notice('R-12', 'Brich die Übung sofort ab.')]);
  }

  /// Gesetzt: message liefert diese Antwort und [messageView] (A-20), ohne etwas zu beantworten.
  Reply? nextReply;
  SessionView? messageView;

  @override
  Future<(Reply, SessionView)> message(String sessionId, String text) async {
    calls.add('message:$text');
    if (nextReply != null) return (nextReply!, messageView!);
    return (Reply('Antwort', null, 'fest', false), await answer(sessionId, 'x', text));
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
    await tapKey(t, 'choice_N-01');
    await tapKey(t, 'choice_submit');
    expect(api.calls, contains('choose:N-01'));
    expect(find.text('Sanftes Kopfnicken im Sitzen'), findsOneWidget);
    expect(find.text('Uni-Prototyp, nicht fachlich geprüft'), findsOneWidget);
    expect(find.text('Schritt 1 von 1'), findsOneWidget);
    // Wunsch 6 und 9: Zielmuskeln und Video-Platzhalter
    expect(find.byKey(const Key('video_placeholder')), findsOneWidget);
    expect(find.text('Video folgt'), findsOneWidget);
    expect(find.byKey(const Key('exercise_targets')), findsOneWidget);
    expect(find.text('Nacken (oberer Trapezmuskel)'), findsOneWidget);
    expect(find.text('Du brauchst: Stuhl'), findsOneWidget);
    await tapKey(t, 'next_step');
    expect(find.text('Wie hat sich die Übung angefühlt?'), findsOneWidget);
    await tapKey(t, 'fb_schmerz');
    await tapKey(t, 'fb_submit');
    expect(api.calls, contains('feedback:N-01=schmerz'));
    expect(find.text('Übung abgebrochen'), findsOneWidget);
    expect(find.textContaining('R-12'), findsWidgets);
  });

  testWidgets('Warnzeichen wie Skizze 04: Hinweis, Notfall, Notruf-Button', (t) async {
    final api = FakeApi()..warn = true;
    await pump(t, api);
    await startAdult(t);
    expect(find.text('Bitte lass dich ärztlich abklären'), findsOneWidget);
    expect(find.byKey(const Key('notruf')), findsOneWidget);
    expect(find.text('Notruf 144 anrufen'), findsOneWidget);
    expect(find.text('Sanftes Kopfnicken im Sitzen'), findsNothing);
  });

  testWidgets('Einwilligung speichert Profil-ID lokal', (t) async {
    final storage = MemoryProfileStorage();
    await pump(t, FakeApi(), storage);
    await tapKey(t, 'consent');
    await startAdult(t);
    expect(storage.id, 'p1');
  });

  testWidgets('V1 zeigt Warnzeichenliste und Bestätigung (R-16)', (t) async {
    Object? answer;
    final q = Question('V1', 'Ich bestätige: Ich habe aktuell keine Beschwerden und keines dieser Warnzeichen.', 'confirm',
        [AnswerOption('bestaetigt', 'Ja, ich bestätige das'), AnswerOption('nicht_bestaetigt', 'Nein, etwas davon trifft zu')], false, null,
        items: ['Unfall, Sturz oder Verletzung', 'Fieber, Brustschmerz, Atemnot']);
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: QuestionCard(question: q, onAnswer: (v) => answer = v)))));
    expect(find.byKey(const Key('question_items')), findsOneWidget);
    expect(find.text('Fieber, Brustschmerz, Atemnot'), findsOneWidget);
    await t.tap(find.byKey(const Key('opt_bestaetigt')));
    await t.pump();
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, 'bestaetigt');
  });

  testWidgets('F12 Geräte: Mehrfachauswahl, „Nichts davon“ schließt andere aus', (t) async {
    Object? answer;
    final q = Question('F12', 'Was hast du zu Hause?', 'equipment',
        [AnswerOption('theraband', 'Theraband / Widerstandsband'), AnswerOption('stuhl', 'Stuhl'), AnswerOption('nichts', 'Nichts davon')], false, null);
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: QuestionCard(question: q, onAnswer: (v) => answer = v)))));
    await t.tap(find.byKey(const Key('multi_theraband')));
    await t.tap(find.byKey(const Key('multi_stuhl')));
    await t.pump();
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, unorderedEquals(['theraband', 'stuhl']));
    await t.tap(find.byKey(const Key('multi_nichts')));
    await t.pump();
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, ['nichts']);
  });

  testWidgets('Übungsauswahl (R-07): Reihenfolge des Antippens, Geräte sichtbar, Knopf erst nach Wahl', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await startAdult(t);
    expect(find.text('Wähle deine Übungen'), findsOneWidget);
    expect(find.textContaining('Geräte: Theraband / Widerstandsband'), findsOneWidget);
    expect(api.calls.first, 'start:false');
    expect(api.calls, contains('catalog'));
    expect(t.widget<TextButton>(find.descendant(of: find.byKey(const Key('choice_submit')), matching: find.byType(TextButton))).onPressed, isNull);
    await tapKey(t, 'choice_N-02');
    await tapKey(t, 'choice_N-01');
    await tapKey(t, 'choice_submit');
    expect(api.calls, contains('choose:N-02,N-01'));
  });

  testWidgets('Übungsauswahl begrenzt auf choice_max', (t) async {
    Object? chosen;
    final c = [for (final id in ['A', 'B', 'C']) Exercise(id, 'Übung $id', 'nacken', '', '', [], [], 'entwurf', null)];
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(
        child: ExerciseChoice(candidates: c, max: 2, onChoose: (ids) => chosen = ids)))));
    for (final id in ['A', 'B', 'C']) {
      await t.tap(find.byKey(Key('choice_$id')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('choice_submit')));
    expect(chosen, ['A', 'B']);
  });

  testWidgets('F13 Freitext: leer überspringen, sonst Text senden', (t) async {
    final answers = <Object>[];
    final q = Question('F13', 'Beschreibe deine Beschwerden in eigenen Worten.', 'text', [], false, 'Optional.');
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: QuestionCard(question: q, onAnswer: answers.add)))));
    expect(find.text('Überspringen'), findsOneWidget);
    await t.tap(find.byKey(const Key('submit')));
    await t.enterText(find.byKey(const Key('text_input')), '  Nacken zieht abends 3 Tage  ');
    await t.pump();
    expect(find.text('Weiter'), findsOneWidget);
    await t.tap(find.byKey(const Key('submit')));
    expect(answers, ['', 'Nacken zieht abends 3 Tage']);
  });

  testWidgets('Chat und Freitextfelder haben einen Mikrofon-Knopf (Wunsch 8)', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    expect(find.byKey(const Key('chat_input_mic')), findsOneWidget);
    expect(find.byKey(const Key('number_input_mic')), findsOneWidget); // F3 in eigenen Worten
  });

  SessionView f3View() => SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'frage', questionNr: 7, questionTotal: 11,
      question: Question('F3', 'Wie stark sind deine Schmerzen jetzt?', 'number', [], false, null));

  Future<void> sendChat(WidgetTester t, String text) async {
    await t.enterText(find.byKey(const Key('chat_input')), text);
    await tapKey(t, 'chat_send');
  }

  testWidgets('Chat-Vorschlag: erst Übernehmen beantwortet die aktuelle Frage (A-20, T-43)', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    api
      ..nextReply = Reply('Meinst du: „4“?', null, 'vorschlag', false, vorschlag: Vorschlag('F3', 4, '4', 'antwort'))
      ..messageView = f3View();
    await sendChat(t, 'so etwa 4');
    expect(find.text('Meinst du: „4“?'), findsOneWidget);
    expect(find.text('Vorschlag'), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('answer:F3')), isEmpty); // Vorschlag beantwortet nichts
    await tapKey(t, 'vorschlag_uebernehmen');
    expect(api.calls, contains('answer:F3=4'));
    expect(find.byKey(const Key('vorschlag_uebernehmen')), findsNothing); // Frage ist weiter, Knopf weg
  });

  testWidgets('Chat-Vorschlag für eine andere Frage zeigt keinen Knopf', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    api
      ..nextReply = Reply('Meinst du …?', null, 'vorschlag', false, vorschlag: Vorschlag('F0', 'beschwerden', 'Ich habe Beschwerden', 'antwort'))
      ..messageView = f3View();
    await sendChat(t, 'ich habe nackenschmerzen');
    expect(find.byKey(const Key('vorschlag_uebernehmen')), findsNothing);
  });

  testWidgets('Markierung am Körpermodell braucht keinen Übernehmen-Knopf', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    api
      ..nextReply = Reply('Ich habe markiert: Nacken.', null, 'vorschlag', false,
          vorschlag: Vorschlag('F3', ['nacken_links'], 'Nacken (links)', 'markiert'))
      ..messageView = f3View();
    await sendChat(t, 'nacken links');
    expect(find.text('Ich habe markiert: Nacken.'), findsOneWidget);
    expect(find.byKey(const Key('vorschlag_uebernehmen')), findsNothing);
  });

  test('Reply liest den Vorschlag aus dem Backend-JSON (05-api.md)', () {
    final r = Reply.fromJson({
      'text': 'Meinst du?', 'mode': 'vorschlag', 'notruf': false,
      'vorschlag': {'frage': 'F12', 'antwort': ['stuhl', 'handtuch'], 'label': 'Stuhl, Handtuch', 'art': 'antwort'},
    });
    expect(r.vorschlag!.frage, 'F12');
    expect(r.vorschlag!.antwort, ['stuhl', 'handtuch']);
    expect(r.vorschlag!.art, 'antwort');
    expect(Reply.fromJson({'text': 'x', 'mode': 'fest'}).vorschlag, isNull);
  });

  testWidgets('Kein Wissens-Tab mehr (04-rag.md entfällt)', (t) async {
    await pump(t, FakeApi());
    expect(find.text('Wissen'), findsNothing);
    expect(find.text('Sitzung'), findsOneWidget);
    expect(find.text('Meine Daten'), findsOneWidget);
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
      if (!warn) {
        expect(t.takeException(), isNull); // Auswahl-Screen auf 360 px
        await tapKey(t, 'choice_N-01');
        await tapKey(t, 'choice_submit');
      }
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
