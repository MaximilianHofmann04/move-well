import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pose_source_stub.dart' if (dart.library.js_interop) 'web_pose_source.dart';

export 'pose_source_stub.dart' if (dart.library.js_interop) 'web_pose_source.dart' show createPoseSource;

/// Bewegungsrückmeldung (specs/08-bewegungsfeedback.md). Deterministische Prüfung auf dem Gerät.
/// Kein Sprachmodell, keine Daten an das Backend; Aufnahme und Körperpunkte werden nach der Auswertung verworfen.

class Kriterium {
  final String id;
  final String typ; // winkel
  final List<String> punkte; // Winkel am mittleren Punkt
  final double? minGrad;
  final double? maxGrad;
  final String phase; // maximum | durchgehend
  final String textErfuellt;
  final String textNichtErfuellt;
  const Kriterium({
    required this.id,
    required this.typ,
    required this.punkte,
    this.minGrad,
    this.maxGrad,
    required this.phase,
    required this.textErfuellt,
    required this.textNichtErfuellt,
  });

  factory Kriterium.fromJson(Map<String, dynamic> j) => Kriterium(
        id: j['id'] as String,
        typ: j['typ'] as String,
        punkte: (j['punkte'] as List).map((e) => e as String).toList(),
        minGrad: (j['min_grad'] as num?)?.toDouble(),
        maxGrad: (j['max_grad'] as num?)?.toDouble(),
        phase: j['phase'] as String,
        textErfuellt: j['text_erfuellt'] as String? ?? '',
        textNichtErfuellt: j['text_nicht_erfuellt'] as String? ?? '',
      );
}

/// Ein Körperpunkt in Bildkoordinaten mit Erkennungssicherheit 0–1.
class PosePoint {
  final double x, y, confidence;
  const PosePoint(this.x, this.y, this.confidence);
}

/// Erkannte Körperpunkte eines Bildes, Schlüssel sind die Punktnamen aus 08 Abschnitt 4.
class PoseFrame {
  final Map<String, PosePoint> points;
  const PoseFrame(this.points);
}

enum Ergebnis { erfuellt, nichtErfuellt, nichtErkennbar, nichtGeprueft }

class KriteriumErgebnis {
  final Kriterium kriterium;
  final Ergebnis ergebnis;
  final double? wert; // ausgewerteter Winkel in Grad
  const KriteriumErgebnis(this.kriterium, this.ergebnis, this.wert);
}

/// Vorläufige Mindest-Erkennungssicherheit (08, TODO).
const minConfidence = 0.5;

/// Winkel in Grad am Punkt [b] zwischen [a] und [c], oder null, wenn ein Punkt fehlt oder unsicher ist.
double? angleAt(PoseFrame f, String a, String b, String c, double minConf) {
  final pa = f.points[a], pb = f.points[b], pc = f.points[c];
  if (pa == null || pb == null || pc == null) return null;
  if (pa.confidence < minConf || pb.confidence < minConf || pc.confidence < minConf) return null;
  final v1x = pa.x - pb.x, v1y = pa.y - pb.y, v2x = pc.x - pb.x, v2y = pc.y - pb.y;
  final l1 = sqrt(v1x * v1x + v1y * v1y), l2 = sqrt(v2x * v2x + v2y * v2y);
  if (l1 == 0 || l2 == 0) return null;
  final cos = ((v1x * v2x + v1y * v2y) / (l1 * l2)).clamp(-1.0, 1.0);
  return acos(cos) * 180 / pi;
}

bool _within(double v, Kriterium k) => (k.minGrad == null || v >= k.minGrad!) && (k.maxGrad == null || v <= k.maxGrad!);

/// Wertet alle Kriterien über alle Bilder aus (08 Abschnitt 4).
List<KriteriumErgebnis> evaluate(List<Kriterium> kriterien, List<PoseFrame> frames, {double minConf = minConfidence}) => [
      for (final k in kriterien) _evaluateOne(k, frames, minConf),
    ];

KriteriumErgebnis _evaluateOne(Kriterium k, List<PoseFrame> frames, double minConf) {
  if (k.minGrad == null && k.maxGrad == null) return KriteriumErgebnis(k, Ergebnis.nichtGeprueft, null);
  if (k.typ != 'winkel' || k.punkte.length != 3) return KriteriumErgebnis(k, Ergebnis.nichtGeprueft, null);
  final values = [
    for (final f in frames) ?angleAt(f, k.punkte[0], k.punkte[1], k.punkte[2], minConf),
  ];
  if (values.isEmpty) return KriteriumErgebnis(k, Ergebnis.nichtErkennbar, null);
  if (k.phase == 'durchgehend') {
    final bad = values.where((v) => !_within(v, k));
    final shown = bad.isEmpty ? values.reduce(max) : bad.first;
    return KriteriumErgebnis(k, bad.isEmpty ? Ergebnis.erfuellt : Ergebnis.nichtErfuellt, shown);
  }
  final top = values.reduce(max);
  return KriteriumErgebnis(k, _within(top, k) ? Ergebnis.erfuellt : Ergebnis.nichtErfuellt, top);
}

/// Quelle der Körperpunkte (Kamera + Haltungserkennung auf dem Gerät). Austauschbar für Tests.
/// Ablauf: [prepare] → (Vorschau, Countdown) → [record] → [dispose]. [dispose] wird immer aufgerufen, auch bei Fehler oder Abbruch.
abstract class PoseSource {
  bool get available;

  /// Startet Kamera und Haltungserkennung. Wirft, wenn das nicht geht (keine Freigabe, keine Kamera, Modell fehlt).
  Future<void> prepare();

  /// Kameravorschau nach [prepare].
  Widget preview();

  /// Nimmt auf, bis [finish] oder [max] (null: ohne Höchstdauer, 08 Ablauf Punkt 4), und liefert die erkannten
  /// Körperpunkte, höchstens die der letzten 5 Minuten. Bilder werden nicht gespeichert.
  Future<List<PoseFrame>> record(Duration? max);

  /// Beendet eine laufende Aufnahme vorzeitig; [record] liefert dann die bisherigen Körperpunkte.
  void finish();

  /// Beendet die Kamera und verwirft alles. Darf mehrfach aufgerufen werden.
  void dispose();

  /// Darstellung der Puppe (08 Abschnitt 3a). Darf vor und nach [prepare] aufgerufen werden.
  void configure(PuppetConfig c);

  /// Erkennungsqualität und Seite der Vorlage für die Hinweise (08 Abschnitt 3a).
  PoseStatus status();
}

/// Einstellungen der Puppe (08 Abschnitt 3a). Haben keinen Einfluss auf Regeln oder Auswertung.
class PuppetConfig {
  final bool female;
  final bool mirror;
  final String? template; // Feld puppe_vorlage der Übung, z. B. armkreisen
  const PuppetConfig({required this.female, required this.mirror, this.template});
}

enum PoseQuality { ok, none, partial, dark }

class PoseStatus {
  final PoseQuality quality;
  final String? side; // Seite der Vorlage: rechts | links
  const PoseStatus(this.quality, [this.side]);
}

/// Gewählte Puppe, nur lokal auf dem Gerät gespeichert (08 Abschnitt 3a, 06-privacy.md Abschnitt 6).
class PuppetPrefs {
  static const key = 'mw_puppe'; // m | w
  static Future<bool?> loadFemale() async {
    final v = (await SharedPreferences.getInstance()).getString(key);
    return v == null ? null : v == 'w';
  }

  static Future<void> saveFemale(bool female) async => (await SharedPreferences.getInstance()).setString(key, female ? 'w' : 'm');
}

/// Android und iOS: Kamera und Haltungserkennung sind noch nicht eingebaut (08, TODO).
class UnavailablePoseSource implements PoseSource {
  @override
  bool get available => false;
  @override
  Future<void> prepare() async => throw UnsupportedError('Kamera-Auswertung nicht verfügbar');
  @override
  Widget preview() => const SizedBox.shrink();
  @override
  Future<List<PoseFrame>> record(Duration? max) async => const [];
  @override
  void finish() {}
  @override
  void dispose() {}
  @override
  void configure(PuppetConfig c) {}
  @override
  PoseStatus status() => const PoseStatus(PoseQuality.none);
}

class Movement {
  static PoseSource source = createPoseSource();
  static const Duration? aufnahme = null; // keine Höchstdauer, nur „Fertig“ (08 Ablauf Punkt 4)
  static const countdown = 3; // Sekunden (08 Abschnitt 3)
}

// Texte der Bewegungsrückmeldung: lib/l10n/app_*.arb (movementHint, movementExtra, movementStartError, movementUnavailable).
