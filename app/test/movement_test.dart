import 'dart:async';

import 'package:app/api/models.dart';
import 'package:app/movement/movement.dart';
import 'package:app/screens/movement_check_screen.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/exercise_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bild mit Kopfpunkten: Ohren auf gleicher Höhe, Nase [drop] tiefer → Winkel an der Nase.
PoseFrame head(double drop, {double conf = 0.9}) => PoseFrame({
      'linkes_ohr': PosePoint(-1, 0, conf),
      'nase': PosePoint(0, drop, conf),
      'rechtes_ohr': PosePoint(1, 0, conf),
    });

Kriterium k({double? min, double? max, String phase = 'maximum'}) => Kriterium(
    id: 'k', typ: 'winkel', punkte: ['linkes_ohr', 'nase', 'rechtes_ohr'], minGrad: min, maxGrad: max, phase: phase,
    textErfuellt: 'gut', textNichtErfuellt: 'tiefer');

class FakePose implements PoseSource {
  @override
  final bool available;
  final List<PoseFrame> frames;
  final Object? prepareError;
  final bool waitForFinish; // record endet erst mit finish()
  final Object? recordError;
  int prepared = 0, finished = 0, disposed = 0;
  final configs = <PuppetConfig>[];
  PoseStatus poseStatus = const PoseStatus(PoseQuality.ok);
  Duration? recordedMax;
  bool recorded = false;
  Completer<List<PoseFrame>>? _rec;
  FakePose(this.available, [this.frames = const [], this.prepareError, this.waitForFinish = false, this.recordError]);
  @override
  Future<void> prepare() async {
    prepared++;
    if (prepareError != null) throw prepareError!;
  }

  @override
  Widget preview() => const SizedBox(key: Key('fake_preview'));
  @override
  Future<List<PoseFrame>> record(Duration? max) {
    recorded = true;
    recordedMax = max;
    if (recordError != null) return Future.error(recordError!);
    if (!waitForFinish) return Future.value(frames);
    _rec = Completer();
    return _rec!.future;
  }

  @override
  void finish() {
    finished++;
    _rec?.complete(frames);
  }

  @override
  void dispose() => disposed++;

  @override
  void configure(PuppetConfig c) => configs.add(c);

  @override
  PoseStatus status() => poseStatus;
}

final de = lookupAppLocalizations(const Locale('de'));

void main() {
  // Puppe schon gewählt, damit die Abläufe ohne Frage starten (T-70 prüft die Frage)
  setUp(() => SharedPreferences.setMockInitialValues({PuppetPrefs.key: 'm'}));

  test('Winkel am mittleren Punkt', () {
    expect(angleAt(head(0), 'linkes_ohr', 'nase', 'rechtes_ohr', 0.5), closeTo(180, 0.01));
    expect(angleAt(head(1), 'linkes_ohr', 'nase', 'rechtes_ohr', 0.5), closeTo(90, 0.01));
    expect(angleAt(head(1, conf: 0.3), 'linkes_ohr', 'nase', 'rechtes_ohr', 0.5), isNull);
  });

  test('Phase maximum, durchgehend, nicht erkennbar, nicht geprüft', () {
    final frames = [head(1), head(0.2), head(0)]; // 90°, ~157°, 180°
    expect(evaluate([k(min: 170)], frames).single.ergebnis, Ergebnis.erfuellt);
    expect(evaluate([k(max: 170)], frames).single.ergebnis, Ergebnis.nichtErfuellt);
    expect(evaluate([k(min: 80, phase: 'durchgehend')], frames).single.ergebnis, Ergebnis.erfuellt);
    expect(evaluate([k(min: 100, phase: 'durchgehend')], frames).single.ergebnis, Ergebnis.nichtErfuellt);
    expect(evaluate([k(min: 10)], [head(1, conf: 0.2)]).single.ergebnis, Ergebnis.nichtErkennbar);
    expect(evaluate([k(min: 10)], []).single.ergebnis, Ergebnis.nichtErkennbar);
    expect(evaluate([k()], frames).single.ergebnis, Ergebnis.nichtGeprueft);
  });

  test('Deterministisch: gleiche Punkte, gleiches Ergebnis', () {
    final a = evaluate([k(min: 120, max: 170)], [head(0.5), head(0.3)]);
    final b = evaluate([k(min: 120, max: 170)], [head(0.5), head(0.3)]);
    expect(a.single.ergebnis, b.single.ergebnis);
    expect(a.single.wert, b.single.wert);
  });

  Exercise ex(List<Kriterium> kriterien, {String? vorlage}) => Exercise('N-01', 'Kopfnicken', 'nacken', '', '', [ExerciseStep(1, 'x')], [], 'entwurf', null,
      kriterien: kriterien, puppeVorlage: vorlage);

  Future<void> pumpCard(WidgetTester t, Exercise e) async {
    await t.binding.setSurfaceSize(const Size(400, 1600));
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: ExerciseCard(exercise: e, onFeedback: (_, _) {})))));
    await t.pumpAndSettle();
  }

  testWidgets('Ohne Kriterien: Knopf trotzdem da, Aufnahme läuft, Auswertung folgt später', (t) async {
    final pose = FakePose(true, [head(0)]);
    Movement.source = pose;
    await pumpCard(t, ex([]));
    await t.ensureVisible(find.byKey(const Key('movement_check')));
    await t.tap(find.byKey(const Key('movement_check')));
    await t.pumpAndSettle();
    expect(find.text(de.movementHint), findsOneWidget);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump(const Duration(seconds: Movement.countdown));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('movement_pending')), findsOneWidget);
    expect(find.text(de.movementPending), findsOneWidget);
    expect(find.text(de.movementExtra), findsOneWidget);
    expect(find.byKey(const Key('movement_back')), findsOneWidget);
  });

  testWidgets('Mit Kriterien: Hinweis, Aufnahme, Ergebnis mit Zusatzzeile', (t) async {
    Movement.source = FakePose(true, [head(0)]);
    await pumpCard(t, ex([k(min: 170)]));
    await t.ensureVisible(find.byKey(const Key('movement_check')));
    await t.tap(find.byKey(const Key('movement_check')));
    await t.pumpAndSettle();
    expect(find.text(de.movementHint), findsOneWidget);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump(const Duration(seconds: Movement.countdown));
    await t.pumpAndSettle();
    expect(find.text('gut'), findsOneWidget);
    expect(find.text(de.movementExtra), findsOneWidget);
    expect(find.text('Automatische Prüfung, nicht fachlich geprüft.'), findsOneWidget);
  });

  testWidgets('Ohne Kamera-Auswertung auf dem Gerät: klare Meldung', (t) async {
    Movement.source = FakePose(false);
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: MovementCheckScreen(exercise: ex([k(min: 10)]))));
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    expect(find.textContaining('noch nicht verfügbar'), findsOneWidget);
  });

  Future<void> openScreen(WidgetTester t, FakePose p, {String? vorlage}) async {
    Movement.source = p;
    await t.binding.setSurfaceSize(const Size(400, 1200));
    await t.pumpWidget(MaterialApp(
        theme: MW.theme(),
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => MovementCheckScreen(exercise: ex([k(min: 170)], vorlage: vorlage)))),
                child: const Text('öffnen')))));
    await t.tap(find.text('öffnen'));
    await t.pumpAndSettle();
  }

  testWidgets('Vorschau und Countdown vor der Aufnahme, danach Kamera freigegeben', (t) async {
    final p = FakePose(true, [head(0)]);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    expect(p.prepared, 1);
    await t.pump();
    expect(find.byKey(const Key('fake_preview')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(p.recorded, isFalse); // während des Countdowns wird nichts ausgewertet
    await t.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(p.recorded, isTrue);
    expect(p.recordedMax, isNull); // keine Höchstdauer, nur „Fertig“ (08 Ablauf Punkt 4)
    expect(find.text('gut'), findsOneWidget);
    expect(p.disposed, greaterThanOrEqualTo(1));
  });

  testWidgets('„Fertig“ beendet die Aufnahme vorzeitig und wertet aus', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.byKey(const Key('movement_finish')), findsOneWidget);
    // Ohne Höchstdauer läuft die Kamera weiter, auch nach 5 Minuten (08 Ablauf Punkt 4)
    await t.pump(const Duration(minutes: 5));
    expect(p.finished, 0);
    expect(p.disposed, 0);
    expect(find.byKey(const Key('movement_finish')), findsOneWidget);
    expect(find.textContaining('/'), findsNothing); // Zeitanzeige nur hochzählend
    await t.tap(find.byKey(const Key('movement_finish')));
    await t.pumpAndSettle();
    expect(p.finished, 1);
    expect(find.text('gut'), findsOneWidget);
    expect(find.text(de.movementExtra), findsOneWidget);
  });

  testWidgets('Kamera oder Modell startet nicht: feste Meldung, kein Ergebnis', (t) async {
    final p = FakePose(true, [head(0)], Exception('NotAllowedError'));
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    expect(find.text(de.movementStartError), findsOneWidget);
    expect(find.text('gut'), findsNothing);
    expect(p.recorded, isFalse);
    expect(p.disposed, greaterThanOrEqualTo(1));
  });

  testWidgets('Verlassen während der Aufnahme gibt die Kamera frei', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    final before = p.disposed;
    await t.pageBack();
    await t.pumpAndSettle();
    expect(p.disposed, greaterThan(before));
  });

  testWidgets('Haltungserkennung bricht während der Aufnahme ab: feste Meldung, kein Ergebnis', (t) async {
    final p = FakePose(true, [head(0)], null, false, Exception('WebGL'));
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump(const Duration(seconds: Movement.countdown));
    await t.pumpAndSettle();
    expect(find.text(de.movementStartError), findsOneWidget);
    expect(find.text('gut'), findsNothing);
    expect(p.disposed, greaterThanOrEqualTo(1));
  });

  // Puppe statt Kamerabild (specs/08-bewegungsfeedback.md, Abschnitt 3a)

  /// Countdown ablaufen lassen, dann zurück (gibt die Kamera frei).
  Future<void> leave(WidgetTester t) async {
    await t.pump(const Duration(seconds: Movement.countdown));
    await t.pump();
    await t.pageBack();
    await t.pumpAndSettle();
  }

  test('Modell: puppe_vorlage aus JSON', () {
    Map<String, dynamic> j(Object? v) => {'id': 'S-04', 'name': 'Armkreisen', 'bereich': 'schulter', 'puppe_vorlage': v};
    expect(Exercise.fromJson(j('armkreisen')).puppeVorlage, 'armkreisen');
    expect(Exercise.fromJson(j(null)).puppeVorlage, isNull);
  });

  testWidgets('T-70: Beim ersten Start Frage männlich/weiblich, Wahl wird gespeichert', (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    expect(find.text(de.movementPuppetQuestion), findsOneWidget);
    expect(p.prepared, 0);
    await t.tap(find.byKey(const Key('puppet_choose_w')));
    await t.pump();
    await t.pump();
    expect(p.prepared, 1);
    expect(p.configs.last.female, isTrue);
    expect(p.configs.last.mirror, isTrue); // Spiegel voreingestellt an
    expect((await SharedPreferences.getInstance()).getString(PuppetPrefs.key), 'w');
    await leave(t);

    // Beim nächsten Mal keine Frage mehr
    final q = FakePose(true, [head(0)], null, true);
    await openScreen(t, q);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump();
    expect(find.text(de.movementPuppetQuestion), findsNothing);
    expect(q.prepared, 1);
    expect(q.configs.last.female, isTrue);
    await leave(t);
  });

  testWidgets('T-70: Frage abgebrochen, Kamera startet nicht', (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = FakePose(true, [head(0)]);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5)); // außerhalb des Dialogs
    await t.pumpAndSettle();
    expect(p.prepared, 0);
    expect(find.byKey(const Key('movement_start')), findsOneWidget);
  });

  testWidgets('T-71: Umschalter männlich/weiblich und Spiegeln während der Vorschau', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('fake_preview')), findsOneWidget); // die Puppe, kein Kamerabild
    expect(p.configs.last.female, isFalse);
    await t.tap(find.byKey(const Key('puppet_w')));
    await t.pump();
    expect(p.configs.last.female, isTrue);
    expect((await SharedPreferences.getInstance()).getString(PuppetPrefs.key), 'w');
    await t.tap(find.byKey(const Key('puppet_mirror')));
    await t.pump();
    expect(p.configs.last.mirror, isFalse);
    expect(p.configs.last.female, isTrue);
    await leave(t);
  });

  testWidgets('T-72: Hinweise bei schlechter Erkennung', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump();
    for (final (q, text) in [
      (PoseQuality.none, de.movementQualityNone),
      (PoseQuality.partial, de.movementQualityPartial),
      (PoseQuality.dark, de.movementQualityDark),
    ]) {
      p.poseStatus = PoseStatus(q);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text(text), findsOneWidget, reason: '$q');
    }
    p.poseStatus = const PoseStatus(PoseQuality.ok);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('puppet_quality')), findsNothing);
    await leave(t);
  });

  testWidgets('T-73: Übung mit Vorlage armkreisen: Vorlage und Du, Seite', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p, vorlage: 'armkreisen');
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump();
    expect(p.configs.last.template, 'armkreisen');
    expect(find.text(de.movementTemplate), findsOneWidget);
    expect(find.text(de.movementYou), findsOneWidget);
    p.poseStatus = const PoseStatus(PoseQuality.ok, 'rechts');
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(de.movementRightArm), findsOneWidget);
    p.poseStatus = const PoseStatus(PoseQuality.ok, 'links');
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(de.movementLeftArm), findsOneWidget);
    await leave(t);
  });

  testWidgets('Ohne Vorlage: keine Beschriftung Vorlage/Du', (t) async {
    final p = FakePose(true, [head(0)], null, true);
    await openScreen(t, p);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pump();
    await t.pump();
    expect(p.configs.last.template, isNull);
    expect(find.text(de.movementTemplate), findsNothing);
    await leave(t);
  });
}
