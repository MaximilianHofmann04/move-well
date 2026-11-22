import 'package:app/api/models.dart';
import 'package:app/movement/movement.dart';
import 'package:app/screens/movement_check_screen.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/exercise_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  FakePose(this.available, [this.frames = const []]);
  @override
  Future<List<PoseFrame>> record(Duration max) async => frames;
}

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

  testWidgets('Ohne Kriterien: Hinweis statt Knopf', (t) async {
    await pumpCard(t, ex([]));
    expect(find.byKey(const Key('movement_none')), findsOneWidget);
    expect(find.byKey(const Key('movement_check')), findsNothing);
  });

  testWidgets('Mit Kriterien: Hinweis, Aufnahme, Ergebnis mit Zusatzzeile', (t) async {
    Movement.source = FakePose(true, [head(0)]);
    await pumpCard(t, ex([k(min: 170)]));
    await t.ensureVisible(find.byKey(const Key('movement_check')));
    await t.tap(find.byKey(const Key('movement_check')));
    await t.pumpAndSettle();
    expect(find.text(movementHinweis), findsOneWidget);
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    expect(find.text('gut'), findsOneWidget);
    expect(find.text(movementZusatz), findsOneWidget);
    expect(find.text('Automatische Prüfung, nicht fachlich geprüft.'), findsOneWidget);
  });

  testWidgets('Ohne Kamera-Auswertung auf dem Gerät: klare Meldung', (t) async {
    Movement.source = FakePose(false);
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: MovementCheckScreen(exercise: ex([k(min: 10)]))));
    await t.tap(find.byKey(const Key('movement_start')));
    await t.pumpAndSettle();
    expect(find.textContaining('noch nicht verfügbar'), findsOneWidget);
  });
}
