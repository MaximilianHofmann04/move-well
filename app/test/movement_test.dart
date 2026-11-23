import 'dart:async';

import 'package:app/api/models.dart';
import 'package:app/movement/movement.dart';
import 'package:app/screens/movement_check_screen.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/exercise_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/l10n/l10n.dart';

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
  Duration? recordedMax;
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
  Future<List<PoseFrame>> record(Duration max) {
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
}

final de = lookupAppLocalizations(const Locale('de'));

void main() {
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

  Exercise ex(List<Kriterium> kriterien) =>
      Exercise('N-01', 'Kopfnicken', 'nacken', '', '', [ExerciseStep(1, 'x')], [], 'entwurf', null, kriterien: kriterien);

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

  Future<void> openScreen(WidgetTester t, FakePose p) async {
    Movement.source = p;
    await t.binding.setSurfaceSize(const Size(400, 1200));
    await t.pumpWidget(MaterialApp(
        theme: MW.theme(),
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => MovementCheckScreen(exercise: ex([k(min: 170)])))),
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
    expect(p.recordedMax, isNull); // während des Countdowns wird nichts ausgewertet
    await t.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(p.recordedMax, Movement.aufnahme);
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
    expect(p.recordedMax, isNull);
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
}
