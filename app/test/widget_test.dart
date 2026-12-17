import 'package:app/api/api_client.dart';
import 'package:app/api/models.dart';
import 'package:app/api/token_storage.dart';
import 'package:app/auth/auth_controller.dart';
import 'package:app/l10n/l10n.dart';
import 'package:app/main.dart';
import 'package:app/screens/catalog_screen.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/chat.dart';
import 'package:app/widgets/exercise_card.dart';
import 'package:app/widgets/exercise_choice.dart';
import 'package:app/widgets/question_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake-Backend mit synthetischen Antworten. Die Logik liegt im Go-Backend,
/// hier wird nur geprüft, dass die Oberfläche die Antworten korrekt darstellt.
class FakeApi implements ApiClient {
  final List<String> calls = [];
  bool warn = false;

  @override
  String language = 'de';
  @override
  String? token;
  @override
  void Function()? onUnauthorized;

  /// Synthetische Konten des Fakes: Benutzername → Passwort.
  final Map<String, String> accounts = {'tester': 'sicheres-test-pw-1'};

  @override
  Future<(Account, String)> login(String username, String password) async {
    calls.add('login:$username');
    if (accounts[username] != password) throw ApiException(401, 'anmeldung fehlgeschlagen');
    return (Account(username, 'p1'), 'tok-$username');
  }

  @override
  Future<(Account, String)> register(String username, String password) async {
    calls.add('register:$username');
    if (accounts.containsKey(username)) throw ApiException(409, 'benutzername vergeben');
    if (username.length < 3 || password.length < 8) throw ApiException(400, 'ungültig');
    accounts[username] = password;
    return (Account(username, 'p-$username'), 'tok-$username');
  }

  @override
  Future<void> logout() async => calls.add('logout');

  /// Gesetzt: me() lehnt das Token ab (abgelaufen).
  bool tokenExpired = false;

  @override
  Future<Account> me() async {
    calls.add('me:$token');
    if (tokenExpired) throw ApiException(401, 'anmeldung fehlgeschlagen');
    return const Account('tester', 'p1');
  }

  @override
  Future<void> deleteAccount() async => calls.add('delete_account');

  /// Sprachwechsel (T-51): liefert F3 in der aktuellen Sprache.
  @override
  Future<SessionView> session(String sessionId) async {
    calls.add('session:$language');
    return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'frage', questionNr: 7, questionTotal: 11,
        question: Question('F3', language == 'en' ? 'How strong is your pain right now?' : 'Wie stark sind deine Schmerzen jetzt?', 'number', [], false, null));
  }

  SessionView _q(String id, String text, String type, List<AnswerOption> opts, {String? pid}) => SessionView(
      sessionId: 's1', profileId: pid, consent: pid != null, kiHinweis: 'KI', state: 'frage', questionNr: 1, questionTotal: 11,
      question: Question(id, text, type, opts, false, null));

  /// Nächste Frage, die der Fake nach F1 liefert, wenn [askQuestion] gesetzt ist.
  bool askQuestion = false;

  /// Gesetzt: nach F1 kommt F0 (Einfachauswahl), danach die Auswahl (T-76).
  bool askMode = false;

  @override
  Future<SessionView> startSession({required bool consent, String? exerciseId}) async {
    calls.add('start:$consent');
    if (exerciseId != null) calls.add('free:$exerciseId');
    calls.add('lang:$language');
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
    if (askMode && questionId == 'F1') {
      return SessionView(sessionId: 's1', consent: false, kiHinweis: 'KI', state: 'frage', questionNr: 2, questionTotal: 11,
          question: Question('F0', 'Wobei soll ich dich heute unterstützen?', 'mode',
              [AnswerOption('vorbeugend', 'Ich möchte vorbeugend trainieren'), AnswerOption('beschwerden', 'Ich habe Beschwerden')], false, null));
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
    calls.add('catalog:$language');
    return const Catalog(
        muskeln: {'nacken': 'Nacken (oberer Trapezmuskel)', 'gesaess': 'Gesäß'},
        geraete: {'theraband': 'Theraband / Widerstandsband', 'stuhl': 'Stuhl', 'matte': 'Gymnastikmatte oder Teppich'},
        bereiche: {'nacken': 'Nacken', 'huefte': 'Hüfte und Gesäß'});
  }

  /// Katalog (T-68): zwei Nackenübungen, eine Hüftübung mit Matte und ein Platzhalter.
  @override
  Future<List<Exercise>> exercises() async {
    calls.add('exercises:$language');
    return [
      _n01,
      Exercise('N-02', 'Seitneigung mit Dehnung', 'nacken', '', '', [], [], 'entwurf', null, geraete: ['theraband'], muskeln: ['nacken']),
      Exercise('HU-02', 'Beckenheben', 'huefte', '', '', [ExerciseStep(1, 'Leg dich auf den Rücken.')], ['Ausstrahlung ins Bein'], 'entwurf', null,
          muskeln: ['gesaess'], geraete: ['matte']),
      Exercise('S-03', 'TODO Team', 'schulter', '', '', [], [], 'entwurf', null, platzhalter: true),
    ];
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

  /// KI-Chat (T-86): letzte Nachricht mit „taub“ ergibt R-10, sonst eine KI-Antwort mit HU-02.
  final List<List<AiMessage>> aiCalls = [];

  @override
  Future<AiReply> aiChat(List<AiMessage> messages) async {
    aiCalls.add(messages);
    if (messages.last.text.contains('taub')) {
      return const AiReply('Deine Beschreibung enthält ein mögliches Warnzeichen.', 'regel', rule: 'R-10', notruf: true);
    }
    return const AiReply('Probier mal „Beckenheben“.', 'ki', exerciseIds: ['HU-02']);
  }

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

/// Startet die App angemeldet als „tester“ (Profil p1), außer [auth] wird übergeben.
Future<void> pump(WidgetTester t, FakeApi api, [AuthController? auth, Size size = const Size(800, 1600), LanguageController? language]) async {
  await t.binding.setSurfaceSize(size);
  await t.pumpWidget(const SizedBox());
  api.token ??= 'tok-tester';
  await t.pumpWidget(MoveWellApp(
      api: api, auth: auth ?? AuthController(api, MemoryTokenStorage('tok-tester'), account: const Account('tester', 'p1')), language: language));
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
    expect(find.text(lookupAppLocalizations(const Locale('de')).footer), findsOneWidget);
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
    // Name steht in der Übungskarte und (Chat, 02-dialog.md 2e) in der eigenen Sprechblase
    expect(find.descendant(of: find.byType(ExerciseCard), matching: find.text('Sanftes Kopfnicken im Sitzen')), findsOneWidget);
    expect(find.text('Uni-Prototyp, nicht fachlich geprüft'), findsOneWidget);
    expect(find.text('Schritt 1 von 1'), findsOneWidget);
    // Wunsch 6 und 9: Zielmuskeln und Video-Platzhalter
    expect(find.byKey(const Key('video_placeholder')), findsOneWidget);
    expect(find.text('Video folgt'), findsOneWidget);
    expect(find.byKey(const Key('exercise_targets')), findsOneWidget);
    expect(find.text('Nacken (oberer Trapezmuskel)'), findsOneWidget);
    expect(find.text('Du brauchst: Stuhl'), findsOneWidget);
    // Übungsansicht (02-dialog.md, Abschnitt 3): Körpermodell klein neben dem Video, keine Schrittbilder, kein „TODO Team“.
    expect(find.byKey(const Key('bodymap_compact')), findsOneWidget);
    final video = t.getRect(find.byKey(const Key('video_placeholder')));
    final map = t.getRect(find.byKey(const Key('bodymap_compact')));
    expect(map.left, greaterThan(video.right)); // rechts neben dem Video
    expect(map.width, lessThan(video.width));
    expect(find.textContaining('Illustration'), findsNothing);
    expect(find.text('TODO Team'), findsNothing);
    expect(find.textContaining('Quelle'), findsNothing); // Quelle ist noch „TODO Team“
    expect(find.text('Sofort abbrechen bei: Schwindel.'), findsOneWidget);
    expect(find.textContaining('Regel'), findsNothing);
    await tapKey(t, 'next_step');
    expect(find.text('Wie hat sich die Übung angefühlt?'), findsOneWidget);
    await tapKey(t, 'fb_schmerz');
    await tapKey(t, 'fb_submit');
    expect(api.calls, contains('feedback:N-01=schmerz'));
    expect(find.text('Übung abgebrochen'), findsOneWidget);
    expect(find.textContaining('R-12'), findsNothing); // keine Regel-Annotationen mehr (02-dialog.md, Abschnitt 3)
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

  testWidgets('Einwilligung wird beim Start gesendet, Profil-ID kommt aus dem Konto', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await tapKey(t, 'consent');
    await startAdult(t);
    expect(api.calls, contains('start:true'));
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
    expect(api.calls.firstWhere((c) => c.startsWith('start:')), 'start:false');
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

  testWidgets('Freitextfelder haben einen Mikrofon-Knopf (Wunsch 8), kein Chat-Eingabefeld im Training', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    expect(find.byKey(const Key('chat_input')), findsNothing);
    expect(find.byKey(const Key('chat_input_mic')), findsNothing);
    expect(find.byKey(const Key('number_input_mic')), findsOneWidget); // F3 in eigenen Worten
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
    expect(find.text('Training'), findsOneWidget);
    expect(find.text('Meine Daten'), findsOneWidget);
  });

  testWidgets('Meine Daten wie Skizze 07: Einsicht und vollständige Löschung', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await t.tap(find.text('Meine Daten'));
    await t.pumpAndSettle();
    expect(find.text('Gespeicherte Daten ansehen'), findsOneWidget);
    expect(find.textContaining('N-02 (R-12)'), findsOneWidget);
    await tapKey(t, 'delete');
    await t.tap(find.byKey(const Key('confirm_delete')));
    await t.pumpAndSettle();
    expect(api.calls, contains('delete:p1'));
    expect(find.text('Alle Daten wurden gelöscht.'), findsOneWidget);
    expect(find.byKey(const Key('account_card')), findsOneWidget); // Konto bleibt (06-privacy.md, Abschnitt 9)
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

  testWidgets('T-51: Sprache rechts oben umstellen, Sitzung wird in der neuen Sprache neu gelesen', (t) async {
    final storage = MemoryLanguageStorage();
    final api = FakeApi()..askQuestion = true;
    await pump(t, api, null, const Size(360, 740), LanguageController(storage));
    expect(find.byKey(const Key('flag_de')), findsOneWidget);
    expect(find.text('Deutsch'), findsOneWidget);
    expect(api.language, 'de');
    await startAdult(t);
    expect(find.text('Wie stark sind deine Schmerzen jetzt?'), findsOneWidget);

    await tapKey(t, 'language_menu');
    expect(find.byKey(const Key('language_en')), findsOneWidget);
    expect(find.byKey(const Key('flag_en')), findsOneWidget); // Flagge im Menü
    await t.tap(find.byKey(const Key('language_en')));
    await t.pumpAndSettle();

    expect(api.language, 'en');
    expect(api.calls, containsAll(['session:en', 'catalog:en']));
    expect(storage.code, 'en');
    expect(find.text('English'), findsOneWidget);
    expect(find.byKey(const Key('flag_en')), findsOneWidget);
    expect(find.text('How strong is your pain right now?'), findsOneWidget);
    expect(find.text('Question 7 of 11'), findsOneWidget);
    expect(find.text('worst pain'), findsOneWidget);
    expect(find.text('Training'), findsOneWidget);
    expect(find.text('My data'), findsOneWidget);
    expect(find.text('AI assistant'), findsOneWidget);
    expect(t.takeException(), isNull); // keine Überläufe bei 360 px

    // Neustart: Wahl bleibt erhalten.
    final again = await LanguageController.load(storage);
    expect(again.value.languageCode, 'en');
  });

  testWidgets('Englisch von Anfang an: Start und Anfragen auf Englisch', (t) async {
    final api = FakeApi();
    await pump(t, api, null, const Size(800, 1600), LanguageController(MemoryLanguageStorage(), const Locale('en')));
    expect(find.text('Welcome to Move Well'), findsOneWidget);
    expect(find.text('I am 18 years or older'), findsOneWidget);
    await startAdult(t);
    expect(api.calls, contains('lang:en'));
    expect(api.calls.where((c) => c.startsWith('session:')), isEmpty); // kein unnötiges Neuladen
    expect(find.text('Choose your exercises'), findsOneWidget);
    expect(find.byKey(const Key('chat_input')), findsNothing); // Training ohne Eingabefeld (02-dialog.md 2e)
  });

  test('Sprache beim ersten Start: immer Deutsch, danach die gespeicherte Wahl', () async {
    expect((await LanguageController.load(MemoryLanguageStorage())).value.languageCode, 'de');
    expect((await LanguageController.load(MemoryLanguageStorage('en'))).value.languageCode, 'en');
    expect((await LanguageController.load(MemoryLanguageStorage('xx'))).value.languageCode, 'de');
  });

  test('Deutsch und Englisch haben dieselben Texte (ARB)', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(de.languageName, 'Deutsch');
    expect(en.languageName, 'English');
    expect(de.speechLocale, 'de_DE');
    expect(en.speechLocale, 'en_GB');
  });

  // T-62: Ohne Token nur Anmelden/Registrieren; nach Anmelden Start-Screen; Abmelden löscht das Token.
  testWidgets('T-62: Anmelden, Abmelden, Registrieren', (t) async {
    final api = FakeApi();
    final storage = MemoryTokenStorage();
    final auth = AuthController(api, storage);
    await auth.restore();
    await pump(t, api, auth, const Size(360, 740));
    api.token = null;
    expect(find.text('Anmelden'), findsWidgets);
    expect(find.text('Willkommen bei Move Well'), findsNothing);
    expect(find.text('Sitzung'), findsNothing); // keine Navigation ohne Konto
    expect(find.byKey(const Key('language_menu')), findsOneWidget);

    await t.enterText(find.byKey(const Key('login_username')), 'tester');
    await t.enterText(find.byKey(const Key('login_password')), 'falsch-falsch');
    await tapKey(t, 'login_submit');
    expect(find.text('Benutzername oder Passwort ist falsch.'), findsOneWidget);
    expect(storage.token, isNull);

    await t.enterText(find.byKey(const Key('login_password')), 'sicheres-test-pw-1');
    await tapKey(t, 'login_submit');
    expect(find.text('Willkommen bei Move Well'), findsOneWidget);
    expect(storage.token, 'tok-tester');
    expect(api.token, 'tok-tester');
    expect(t.takeException(), isNull); // Kopfzeile mit Sprache und Konto passt auf 360 px

    await tapKey(t, 'account_menu');
    expect(find.text('Angemeldet als tester'), findsOneWidget);
    await tapKey(t, 'account_logout');
    expect(api.calls, contains('logout'));
    expect(storage.token, isNull);
    expect(api.token, isNull);
    expect(find.byKey(const Key('login_submit')), findsOneWidget);

    // Registrieren: Passwörter müssen übereinstimmen, vergebene Namen werden gemeldet.
    await tapKey(t, 'login_switch');
    expect(find.text('Konto erstellen'), findsOneWidget);
    await t.enterText(find.byKey(const Key('login_username')), 'neu_konto');
    await t.enterText(find.byKey(const Key('login_password')), 'neues-test-pw');
    await t.enterText(find.byKey(const Key('login_password2')), 'anderes-pw');
    await tapKey(t, 'login_submit');
    expect(find.text('Die Passwörter stimmen nicht überein.'), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('register')), isEmpty);
    await t.enterText(find.byKey(const Key('login_username')), 'tester');
    await t.enterText(find.byKey(const Key('login_password2')), 'neues-test-pw');
    await tapKey(t, 'login_submit');
    expect(find.text('Dieser Benutzername ist schon vergeben.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('login_username')), 'neu_konto');
    await tapKey(t, 'login_submit');
    expect(find.text('Willkommen bei Move Well'), findsOneWidget);
    expect(storage.token, 'tok-neu_konto');
  });

  test('Gespeichertes Token: gültig angemeldet, abgelaufen abgemeldet', () async {
    final api = FakeApi();
    final ok = AuthController(api, MemoryTokenStorage('tok-tester'));
    await ok.restore();
    expect(ok.account?.username, 'tester');
    expect(api.token, 'tok-tester');

    final api2 = FakeApi()..tokenExpired = true;
    final storage = MemoryTokenStorage('alt');
    final expired = AuthController(api2, storage);
    await expired.restore();
    expect(expired.account, isNull);
    expect(storage.token, isNull);
    expect(api2.token, isNull);
  });

  testWidgets('401 während der Nutzung: zurück zum Anmelde-Screen mit Hinweis', (t) async {
    final api = FakeApi();
    await pump(t, api);
    expect(find.text('Willkommen bei Move Well'), findsOneWidget);
    api.onUnauthorized!();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('session_expired')), findsOneWidget);
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
  });

  testWidgets('Konto löschen nach Bestätigung, danach Anmelde-Screen', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await t.tap(find.text('Meine Daten'));
    await t.pumpAndSettle();
    expect(find.text('Angemeldet als tester'), findsOneWidget);
    await tapKey(t, 'delete_account');
    await t.tap(find.byKey(const Key('confirm_delete_account')));
    await t.pumpAndSettle();
    expect(api.calls, contains('delete_account'));
    expect(find.byKey(const Key('login_submit')), findsOneWidget);
  });

  // T-68: Übungskatalog und freie Wahl (02-dialog.md, Abschnitt 2d).
  Future<void> openCatalog(WidgetTester t) async {
    await t.tap(find.byKey(const Key('nav_exercises')));
    await t.pumpAndSettle();
  }

  testWidgets('T-68: Katalog ohne Platzhalter, Filter und Suche', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await openCatalog(t);
    expect(find.text('Übungskatalog'), findsOneWidget);
    for (final id in ['N-01', 'N-02', 'HU-02']) {
      expect(find.byKey(Key('catalog_$id')), findsOneWidget);
    }
    expect(find.byKey(const Key('catalog_S-03')), findsNothing);
    await tapKey(t, 'area_huefte');
    expect(find.byKey(const Key('catalog_HU-02')), findsOneWidget);
    expect(find.byKey(const Key('catalog_N-01')), findsNothing);
    await tapKey(t, 'area_all');
    await tapKey(t, 'filter_no_equipment');
    expect(find.byKey(const Key('catalog_N-01')), findsNothing); // N-01 braucht im Fake einen Stuhl
    expect(find.byKey(const Key('catalog_N-02')), findsNothing);
    await tapKey(t, 'filter_no_equipment');
    await t.enterText(find.byKey(const Key('catalog_search')), 'becken');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('catalog_HU-02')), findsOneWidget);
    expect(find.byKey(const Key('catalog_N-02')), findsNothing);
  });

  testWidgets('T-68: ohne Sitzung startet „Diese Übung machen“ ein freies Training', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await openCatalog(t);
    await tapKey(t, 'catalog_HU-02');
    expect(find.text('1. Leg dich auf den Rücken.'), findsOneWidget);
    expect(find.text('Sofort abbrechen bei: Ausstrahlung ins Bein.'), findsOneWidget);
    expect(find.byKey(const Key('exercise_targets')), findsOneWidget);
    expect(find.text('Vor dem Start frage ich kurz dein Alter und mögliche Warnzeichen ab.'), findsOneWidget);
    await tapKey(t, 'catalog_start');
    expect(api.calls, contains('free:HU-02'));
    expect(find.text('Bist du mindestens 18 Jahre alt?'), findsOneWidget); // F1 kommt als Frage
    expect(find.text('Willkommen bei Move Well'), findsNothing);
  });

  testWidgets('T-68: in der Auswahl nur Kandidaten wählbar', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await startAdult(t); // Fake: Auswahl mit N-01 und N-02
    await openCatalog(t);
    await tapKey(t, 'catalog_HU-02');
    expect(find.text('Passt gerade nicht zu deinen Angaben.'), findsOneWidget);
    expect(t.widget<TextButton>(find.descendant(of: find.byKey(const Key('catalog_start')), matching: find.byType(TextButton))).onPressed, isNull);
    Navigator.of(t.element(find.byKey(const Key('catalog_start')))).pop();
    await t.pumpAndSettle();
    await tapKey(t, 'catalog_N-01');
    expect(find.text('Diese Übung passt zu deinen Angaben.'), findsOneWidget);
    await tapKey(t, 'catalog_start');
    expect(api.calls, contains('choose:N-01'));
    expect(api.calls.where((c) => c.startsWith('free:')), isEmpty);
  });

  testWidgets('T-68: während einer Frage nicht möglich', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t); // Fake: F3 offen
    await openCatalog(t);
    await tapKey(t, 'catalog_N-01');
    expect(find.text('Beende zuerst deine aktuelle Sitzung.'), findsOneWidget);
    expect(t.widget<TextButton>(find.descendant(of: find.byKey(const Key('catalog_start')), matching: find.byType(TextButton))).onPressed, isNull);
  });

  test('catalogAction folgt dem Sitzungszustand', () {
    SessionView v(String state, [List<String> cands = const []]) => SessionView(sessionId: 's', consent: false, kiHinweis: '', state: state,
        candidates: [for (final c in cands) Exercise(c, c, 'nacken', '', '', [], [], 'entwurf', null)]);
    expect(catalogAction(null, 'X'), CatalogAction.startFree);
    expect(catalogAction(v('ende'), 'X'), CatalogAction.startFree);
    expect(catalogAction(v('auswahl', ['X']), 'X'), CatalogAction.choose);
    expect(catalogAction(v('auswahl', ['Y']), 'X'), CatalogAction.notCandidate);
    expect(catalogAction(v('frage'), 'X'), CatalogAction.busy);
    expect(catalogAction(v('uebung'), 'X'), CatalogAction.busy);
  });

  // Chat statt Sitzungs-Formular (02-dialog.md, Abschnitt 2e)

  Finder bubble(String text, {required bool user}) =>
      find.byWidgetPredicate((w) => w is ChatBubble && w.fromUser == user && w.text == text, skipOffstage: false);

  testWidgets('T-75: Navigation Training, KI-Chat, Übungen, Meine Daten', (t) async {
    await pump(t, FakeApi());
    expect(find.text('Training'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.text('KI-Chat'), findsOneWidget);
    expect(find.text('Übungen'), findsOneWidget);
    expect(find.text('Meine Daten'), findsOneWidget);
    expect(find.text('Sitzung'), findsNothing);
  });

  testWidgets('T-86: KI-Chat mit Hinweis, Verlauf, Marke „KI“ und Übungsknopf', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await tapKey(t, 'nav_ai');
    expect(find.byKey(const Key('ai_notice')), findsOneWidget);
    expect(find.textContaining('Keine Diagnose'), findsOneWidget);

    await t.enterText(find.byKey(const Key('ai_input')), 'Was ist gut für den Rücken?');
    await tapKey(t, 'ai_send');
    expect(bubble('Was ist gut für den Rücken?', user: true), findsOneWidget);
    expect(bubble('Probier mal „Beckenheben“.', user: false), findsOneWidget);
    expect(find.byKey(const Key('ai_label')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('ai_exercise_HU-02')), matching: find.text('Beckenheben')), findsOneWidget);

    // Warnzeichen: Antwort des Regelwerks ohne Marke „KI“, mit Notruf; der Verlauf geht mit
    await t.enterText(find.byKey(const Key('ai_input')), 'mein Arm ist taub');
    await tapKey(t, 'ai_send');
    expect(api.aiCalls.last.map((m) => m.role), ['user', 'assistant', 'user']);
    expect(find.byKey(const Key('ai_label')), findsOneWidget);
    expect(find.text('Notruf 144 anrufen'), findsOneWidget);

    // Übungsknopf öffnet die Detailansicht im Katalog
    await tapKey(t, 'ai_exercise_HU-02');
    expect(find.byType(ExerciseDetailScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(ExerciseDetailScreen), matching: find.text('Beckenheben')), findsWidgets);
  });

  testWidgets('T-76: Einfachauswahl per Antippen, Frage und Antwort als Sprechblasen', (t) async {
    final api = FakeApi()..askMode = true;
    await pump(t, api);
    await startAdult(t);
    // F1 aus dem Start-Screen steht im Verlauf
    expect(bubble('Bist du mindestens 18 Jahre alt?', user: false), findsOneWidget);
    expect(bubble('Ja', user: true), findsOneWidget);
    expect(find.text('Wobei soll ich dich heute unterstützen?'), findsOneWidget);
    await tapKey(t, 'opt_beschwerden');
    expect(api.calls, contains('answer:F0=beschwerden')); // ohne „Weiter“
    expect(bubble('Wobei soll ich dich heute unterstützen?', user: false), findsOneWidget);
    expect(bubble('Ich habe Beschwerden', user: true), findsOneWidget);
  });

  testWidgets('T-76: Schmerzskala braucht „Weiter“, Antwort als Zahl im Verlauf', (t) async {
    final api = FakeApi()..askQuestion = true;
    await pump(t, api);
    await startAdult(t);
    await tapKey(t, 'pain_4');
    expect(api.calls.where((c) => c.startsWith('answer:F3')), isEmpty);
    await tapKey(t, 'submit');
    expect(api.calls, contains('answer:F3=4'));
    expect(bubble('4', user: true), findsOneWidget);
  });

  testWidgets('T-78: Entscheidung, Übungswahl als Sprechblase, dann die Übung', (t) async {
    final api = FakeApi();
    await pump(t, api);
    await startAdult(t);
    expect(find.text('Diese Übungen passen zu deinen Angaben.'), findsOneWidget);
    await tapKey(t, 'choice_N-01');
    await tapKey(t, 'choice_submit');
    expect(bubble('Sanftes Kopfnicken im Sitzen', user: true), findsOneWidget);
    expect(find.byKey(const Key('next_step')), findsOneWidget);
  });
}
