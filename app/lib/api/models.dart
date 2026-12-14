// Datenmodelle der Backend-API (specs/05-api.md, Abschnitt 3a).

import '../movement/movement.dart' show Kriterium;

List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    (v as List? ?? []).map((e) => f(e as Map<String, dynamic>)).toList();

List<String> _strings(dynamic v) =>
    (v as List? ?? []).map((e) => e.toString()).toList();

class AnswerOption {
  final String value;
  final String label;
  AnswerOption(this.value, this.label);
  factory AnswerOption.fromJson(Map<String, dynamic> j) =>
      AnswerOption(j['value'] as String, j['label'] as String);
}

class Question {
  final String id;
  final String text;
  final String type; // yesno | choice | number | multi | yesno_text | mode | confirm | equipment | bodymap | text
  final List<AnswerOption> options;
  final bool rueckfrage;
  final String? hinweis;
  /// Liste zur Anzeige, z. B. Warnzeichen in V1 (R-16).
  final List<String> items;
  /// F2B: vorgeschlagene Auswahl am Körpermodell (aus F13).
  final List<String> vorauswahl;
  Question(this.id, this.text, this.type, this.options, this.rueckfrage, this.hinweis,
      {this.items = const [], this.vorauswahl = const []});
  factory Question.fromJson(Map<String, dynamic> j) => Question(
        j['id'] as String,
        j['text'] as String,
        j['type'] as String,
        _list(j['options'], AnswerOption.fromJson),
        j['rueckfrage'] as bool? ?? false,
        j['hinweis'] as String?,
        items: _strings(j['items']),
        vorauswahl: _strings(j['vorauswahl']),
      );
}

class Notice {
  final String? rule;
  final String text;
  Notice(this.rule, this.text);
  factory Notice.fromJson(Map<String, dynamic> j) =>
      Notice(j['rule'] as String?, j['text'] as String);
}

class Decision {
  final String kind;
  final List<String> rules;
  final List<String> texts;
  final bool notruf;
  final List<String> exercises;
  Decision(this.kind, this.rules, this.texts, this.notruf, this.exercises);
  factory Decision.fromJson(Map<String, dynamic> j) => Decision(
        j['kind'] as String,
        _strings(j['rules']),
        _strings(j['texts']),
        j['notruf'] as bool? ?? false,
        _strings(j['exercises']),
      );
}

class ExerciseStep {
  final int nr;
  final String text;
  ExerciseStep(this.nr, this.text);
}

class Exercise {
  final String id;
  final String name;
  final String bereich;
  final String quelle;
  final String dosierung;
  final List<ExerciseStep> schritte;
  final List<String> abbruchregeln;
  final String freigabeStatus;
  final String? voraussetzungen;
  final List<String> muskeln;
  final List<String> geraete;
  /// Video: vorerst Platzhalter (03-exercise-schema.md, Feld video).
  final String videoStatus;
  final String? videoUrl;
  /// Kriterien der Bewegungsrückmeldung (08-bewegungsfeedback.md), vorerst meist leer.
  final List<Kriterium> kriterien;

  /// Vorlage-Bewegung der Puppe (03-exercise-schema.md, Feld puppe_vorlage; 08 Abschnitt 3a) oder null.
  final String? puppeVorlage;
  /// Platzhalter werden nie vorgeschlagen und nicht im Katalog gezeigt (03-exercise-schema.md, 2a).
  final bool platzhalter;
  Exercise(this.id, this.name, this.bereich, this.quelle, this.dosierung, this.schritte,
      this.abbruchregeln, this.freigabeStatus, this.voraussetzungen,
      {this.muskeln = const [],
      this.geraete = const [],
      this.videoStatus = 'platzhalter',
      this.videoUrl,
      this.kriterien = const [],
      this.puppeVorlage,
      this.platzhalter = false});
  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        j['id'] as String,
        j['name'] as String,
        j['bereich'] as String,
        j['quelle'] as String? ?? '',
        j['dosierung'] as String? ?? '',
        (j['schritte'] as List? ?? [])
            .map((s) => ExerciseStep((s['nr'] as num).toInt(), s['text'] as String))
            .toList(),
        _strings(j['abbruchregeln']),
        (j['freigabe'] as Map<String, dynamic>?)?['status'] as String? ?? 'entwurf',
        (j['voraussetzungen'] as Map<String, dynamic>?)?['text'] as String?,
        muskeln: _strings(j['muskeln']),
        geraete: _strings(j['geraete']),
        videoStatus: (j['video'] as Map<String, dynamic>?)?['status'] as String? ?? 'platzhalter',
        videoUrl: (j['video'] as Map<String, dynamic>?)?['url'] as String?,
        kriterien: _list(j['bewegungskriterien'], Kriterium.fromJson),
        puppeVorlage: j['puppe_vorlage'] as String?,
        platzhalter: j['platzhalter'] as bool? ?? false,
      );
}

class SessionView {
  final String sessionId;
  final String? profileId;

  /// Selbst gewählte Übung eines freien Trainings (R-17).
  final String? freeExercise;
  final bool consent;
  final String kiHinweis;
  final String state; // frage | auswahl | uebung | schmerz_rueckfrage | ende
  final Question? question;
  final List<Notice> notices;
  final Decision? decision;
  final Exercise? exercise;
  /// Zulässige Übungen im Zustand „auswahl“ (R-07) und Höchstzahl der Auswahl.
  final List<Exercise> candidates;
  final int choiceMax;
  final int? progressCurrent;
  final int? progressTotal;
  final List<String> endRules;
  final int? questionNr;
  final int? questionTotal;

  SessionView({
    required this.sessionId,
    this.profileId,
    this.freeExercise,
    required this.consent,
    required this.kiHinweis,
    required this.state,
    this.question,
    this.notices = const [],
    this.decision,
    this.exercise,
    this.candidates = const [],
    this.choiceMax = 3,
    this.progressCurrent,
    this.progressTotal,
    this.endRules = const [],
    this.questionNr,
    this.questionTotal,
  });

  factory SessionView.fromJson(Map<String, dynamic> j) {
    final p = j['progress'] as Map<String, dynamic>?;
    final qp = j['question_progress'] as Map<String, dynamic>?;
    final pid = j['profile_id'] as String?;
    return SessionView(
      sessionId: j['session_id'] as String,
      profileId: (pid == null || pid.isEmpty) ? null : pid,
      freeExercise: j['free_exercise'] as String?,
      consent: j['consent'] as bool? ?? false,
      kiHinweis: j['ki_hinweis'] as String? ?? '',
      state: j['state'] as String,
      question: j['question'] == null ? null : Question.fromJson(j['question']),
      notices: _list(j['notices'], Notice.fromJson),
      decision: j['decision'] == null ? null : Decision.fromJson(j['decision']),
      exercise: j['exercise'] == null ? null : Exercise.fromJson(j['exercise']),
      candidates: _list(j['candidates'], Exercise.fromJson),
      choiceMax: (j['choice_max'] as num?)?.toInt() ?? 3,
      progressCurrent: (p?['current'] as num?)?.toInt(),
      progressTotal: (p?['total'] as num?)?.toInt(),
      endRules: _strings(j['end_rules']),
      questionNr: (qp?['current'] as num?)?.toInt(),
      questionTotal: (qp?['total'] as num?)?.toInt(),
    );
  }
}

class Reply {
  final String text;
  final String? rule;
  final String mode; // regel | vorschlag | fest
  final bool notruf;
  final Vorschlag? vorschlag;
  Reply(this.text, this.rule, this.mode, this.notruf, {this.vorschlag});
  factory Reply.fromJson(Map<String, dynamic> j) {
    final r = j['rule'] as String?;
    final v = j['vorschlag'];
    return Reply(
      j['text'] as String,
      (r == null || r.isEmpty) ? null : r,
      j['mode'] as String? ?? 'regel',
      j['notruf'] as bool? ?? false,
      vorschlag: v is Map<String, dynamic> ? Vorschlag.fromJson(v) : null,
    );
  }
}

/// Antwortvorschlag aus dem Chat (A-20, 05-api.md). [antwort] wird bei Bestätigung unverändert an POST /answer geschickt.
class Vorschlag {
  final String frage;
  final Object antwort;
  final String label;
  final String art; // antwort | markiert
  Vorschlag(this.frage, this.antwort, this.label, this.art);
  factory Vorschlag.fromJson(Map<String, dynamic> j) {
    final a = j['antwort'];
    return Vorschlag(j['frage'] as String, a is List ? a.map((e) => e as String).toList() : a as Object,
        j['label'] as String? ?? '', j['art'] as String? ?? 'antwort');
  }
}

/// Muskel- und Gerätekatalog (GET /api/catalog). Ohne Katalog werden die IDs angezeigt.
class Catalog {
  final Map<String, String> muskeln;
  final Map<String, String> geraete;

  /// Körperbereiche in Katalogreihenfolge (Filter im Übungskatalog).
  final Map<String, String> bereiche;
  const Catalog({this.muskeln = const {}, this.geraete = const {}, this.bereiche = const {}});
  static const empty = Catalog();

  factory Catalog.fromJson(Map<String, dynamic> j) => Catalog(
        muskeln: {for (final m in (j['muskeln'] as List? ?? [])) m['id'] as String: m['label'] as String},
        geraete: {for (final g in (j['geraete'] as List? ?? [])) g['id'] as String: g['label'] as String},
        bereiche: {for (final b in (j['bereiche'] as List? ?? [])) b['id'] as String: b['label'] as String},
      );

  String muskel(String id) => muskeln[id] ?? id;
  String geraet(String id) => geraete[id] ?? id;
}

/// Konto (specs/05-api.md, Abschnitt 3b). Enthält keine Gesundheitsdaten.
class Account {
  final String username;
  final String profileId;
  const Account(this.username, this.profileId);
  factory Account.fromJson(Map<String, dynamic> j) => Account(j['username'] as String, j['profile_id'] as String);
}

/// Nachricht im KI-Chat (specs/02-dialog.md, Abschnitt 2f). [role] ist `user` oder `assistant`.
class AiMessage {
  final String role;
  final String text;
  const AiMessage(this.role, this.text);
  Map<String, dynamic> toJson() => {'role': role, 'text': text};
}

/// Antwort von POST /api/chat (specs/05-api.md). [mode]: ki | regel | fest.
class AiReply {
  final String text;
  final String mode;
  final String? rule;
  final bool notruf;
  final List<String> exerciseIds;
  const AiReply(this.text, this.mode, {this.rule, this.notruf = false, this.exerciseIds = const []});
  factory AiReply.fromJson(Map<String, dynamic> j) {
    final r = j['rule'] as String?;
    return AiReply(
      j['text'] as String,
      j['mode'] as String? ?? 'fest',
      rule: (r == null || r.isEmpty) ? null : r,
      notruf: j['notruf'] as bool? ?? false,
      exerciseIds: [for (final id in (j['exercise_ids'] as List? ?? const [])) id as String],
    );
  }
}
