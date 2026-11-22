import 'dart:io';

import 'package:app/api/models.dart';
import 'package:app/theme.dart';
import 'package:app/widgets/body_map.dart';
import 'package:app/widgets/question_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

BodyModel load(String file) => BodyModel.parse(File('assets/body/$file').readAsStringSync());

void main() {
  test('Treffer: Vorderansicht linke Bildhälfte ist die rechte Körperseite', () {
    final front = load('body_front.svg');
    expect(front.view, 'vorne');
    expect(front.hit(const Offset(80, 95)), 'brust_rechts');
    expect(front.hit(const Offset(120, 95)), 'brust_links');
    expect(front.hit(const Offset(100, 160)), 'bauch');
    expect(front.hit(const Offset(100, 30)), isNull); // Kopf
    expect(front.hit(const Offset(5, 5)), isNull); // Hintergrund
  });

  test('Treffer: Rückansicht linke Bildhälfte ist die linke Körperseite', () {
    final back = load('body_back.svg');
    expect(back.view, 'hinten');
    expect(back.hit(const Offset(70, 130)), 'seitlicher_ruecken_links');
    expect(back.hit(const Offset(130, 130)), 'seitlicher_ruecken_rechts');
    expect(back.hit(const Offset(100, 100)), 'oberer_ruecken');
    expect(back.hit(const Offset(80, 350)), 'wade_links');
  });

  test('Alle Muskelflächen haben eine ID', () {
    final ids = {...load('body_front.svg').muscleIds, ...load('body_back.svg').muscleIds};
    expect(ids.length, 39); // 23 vorne + 18 hinten, Unterarm in beiden Ansichten = 39 Auswahl-IDs wie im Backend
    expect(ids, containsAll(['hals_vorne_rechts', 'fuss_links', 'nacken_rechts', 'unterer_ruecken']));
  });

  testWidgets('Tippen wählt Muskel, erneutes Tippen hebt Auswahl auf', (t) async {
    final models = (load('body_front.svg'), load('body_back.svg'));
    var selected = <String>{};
    await t.binding.setSurfaceSize(const Size(400, 900));
    await t.pumpWidget(MaterialApp(
      theme: MW.theme(),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => BodyMap(
            models: models,
            selected: selected,
            onToggle: (id) => setState(() => selected = selected.contains(id) ? ({...selected}..remove(id)) : {...selected, id}),
          ),
        ),
      ),
    ));
    final rect = t.getRect(find.byKey(const Key('bodymap_vorne')));
    Offset at(double x, double y) => rect.topLeft + Offset(x / 200 * rect.width, y / 440 * rect.height);
    await t.tapAt(at(80, 95));
    await t.pump();
    expect(selected, {'brust_rechts'});
    await t.tapAt(at(80, 95));
    await t.pump();
    expect(selected, isEmpty);
    expect(find.text('Vorne'), findsOneWidget);
    expect(find.text('Hinten'), findsOneWidget);
  });

  testWidgets('Körpermodell-Frage: Chips, „Weiß nicht genau“ und Ganzkörper exklusiv', (t) async {
    final models = (load('body_front.svg'), load('body_back.svg'));
    var value = <String>{};
    final opts = [
      AnswerOption('brust_rechts', 'Brust (rechts)'),
      AnswerOption('bereich:ruecken_oben', 'Rücken oben (weiß nicht genau)'),
      AnswerOption('ganzkoerper', 'Ganzkörper'),
    ];
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(MaterialApp(
      theme: MW.theme(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setState) => BodyMapQuestion(
              models: models,
              options: opts,
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const Key('bm_bereich:ruecken_oben')));
    await t.pump();
    expect(value, {'bereich:ruecken_oben'});
    expect(find.byKey(const Key('chip_bereich:ruecken_oben')), findsOneWidget);
    await t.tap(find.byKey(const Key('bm_ganzkoerper')));
    await t.pump();
    expect(value, {'ganzkoerper'});
    final rect = t.getRect(find.byKey(const Key('bodymap_vorne')));
    await t.tapAt(rect.topLeft + Offset(80 / 200 * rect.width, 95 / 440 * rect.height));
    await t.pump();
    expect(value, {'brust_rechts'});
    expect(find.text('Brust (rechts)'), findsOneWidget); // Chip mit Bezeichnung
  });

  testWidgets('Frage-Karte lädt das Körpermodell aus den App-Assets (F2)', (t) async {
    Object? answer;
    final q = Question('F2', 'Wo sind die Beschwerden?', 'bodymap', [AnswerOption('brust_rechts', 'Brust (rechts)')], false, null);
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: QuestionCard(question: q, onAnswer: (v) => answer = v)))));
    await t.runAsync(() => BodyModel.load());
    await t.pumpAndSettle();
    final rect = t.getRect(find.byKey(const Key('bodymap_vorne')));
    await t.tapAt(rect.topLeft + Offset(80 / 200 * rect.width, 95 / 440 * rect.height));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('submit')));
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, ['brust_rechts']);
  });

  testWidgets('F2B übernimmt die Vorauswahl, Nutzer:in kann sie ändern', (t) async {
    Object? answer;
    final q = Question('F2B', 'Meinst du auch diese Bereiche?', 'bodymap',
        [AnswerOption('nacken_links', 'Nacken (links)'), AnswerOption('unterer_ruecken', 'Unterer Rücken')], false, null,
        vorauswahl: ['nacken_links', 'unterer_ruecken']);
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(MaterialApp(theme: MW.theme(), home: Scaffold(body: SingleChildScrollView(child: QuestionCard(question: q, onAnswer: (v) => answer = v)))));
    await t.runAsync(() => BodyModel.load());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('chip_unterer_ruecken')), findsOneWidget);
    await t.tap(find.byKey(const Key('chip_del_nacken_links')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('submit')));
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, ['unterer_ruecken']);
  });

  testWidgets('F2: neue Vorauswahl aus dem Chat ergänzt die Auswahl, eigene Taps bleiben (A-20)', (t) async {
    Object? answer;
    final opts = [AnswerOption('brust_rechts', 'Brust (rechts)'), AnswerOption('unterer_ruecken', 'Unterer Rücken')];
    var q = Question('F2', 'Wo sind die Beschwerden?', 'bodymap', opts, false, null);
    late StateSetter set;
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(MaterialApp(
        theme: MW.theme(),
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(builder: (c, s) {
          set = s;
          return QuestionCard(question: q, onAnswer: (v) => answer = v);
        })))));
    await t.runAsync(() => BodyModel.load());
    await t.pumpAndSettle();
    final rect = t.getRect(find.byKey(const Key('bodymap_vorne')));
    await t.tapAt(rect.topLeft + Offset(80 / 200 * rect.width, 95 / 440 * rect.height)); // eigener Tap: Brust rechts
    await t.pump();
    set(() => q = Question('F2', 'Wo sind die Beschwerden?', 'bodymap', opts, false, null, vorauswahl: ['unterer_ruecken']));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('chip_unterer_ruecken')), findsOneWidget);
    expect(find.byKey(const Key('chip_brust_rechts')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('submit')));
    await t.tap(find.byKey(const Key('submit')));
    expect(answer, ['brust_rechts', 'unterer_ruecken']);
  });

  test('Zielmuskeln werden auf beiden Seiten markiert', () {
    final sel = targetSelection(['nacken', 'bauch']);
    final front = load('body_front.svg'), back = load('body_back.svg');
    final marked = {...front.muscleIds, ...back.muscleIds}.where(sel.contains).toSet();
    expect(marked, {'nacken_links', 'nacken_rechts', 'bauch'});
  });
}
