import 'dart:async';

import 'package:flutter/material.dart';

import '../api/models.dart';
import '../movement/movement.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

/// Bewegungsrückmeldung (Screen 14, specs/08-bewegungsfeedback.md). Ergebnis wird nicht gespeichert.
class MovementCheckScreen extends StatefulWidget {
  final Exercise exercise;
  const MovementCheckScreen({super.key, required this.exercise});
  @override
  State<MovementCheckScreen> createState() => _MovementCheckScreenState();
}

enum _Phase { bereit, vorbereiten, countdown, aufnahme, ergebnis }

class _MovementCheckScreenState extends State<MovementCheckScreen> {
  _Phase _phase = _Phase.bereit;
  int _count = 0;
  String? _message;
  List<KriteriumErgebnis>? _results;
  final PoseSource _source = Movement.source;

  // Puppe (08 Abschnitt 3a)
  bool _female = false;
  bool _mirror = true; // voreingestellt an
  PoseStatus _status = const PoseStatus(PoseQuality.ok);
  Timer? _poll;
  DateTime? _recordStart;

  /// Laufende Aufnahmezeit, z. B. „0:12 / 0:30“.
  String _elapsed() {
    String f(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    final d = _recordStart == null ? Duration.zero : DateTime.now().difference(_recordStart!);
    final max = Movement.aufnahme;
    if (max == null) return f(d); // ohne Höchstdauer zählt die Anzeige nur hoch
    return '${f(d > max ? max : d)} / ${f(max)}';
  }

  bool get _camera => _phase == _Phase.vorbereiten || _phase == _Phase.countdown || _phase == _Phase.aufnahme;

  @override
  void dispose() {
    _poll?.cancel();
    _source.dispose(); // Kamera immer freigeben (08 Abschnitt 3)
    super.dispose();
  }

  void _configure() => _source.configure(PuppetConfig(female: _female, mirror: _mirror, template: widget.exercise.puppeVorlage));

  /// Beim ersten Mal: Frage männlich/weiblich (08 Abschnitt 3a). null = abgebrochen.
  Future<bool?> _askPuppet() => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(c.l10n.movementPuppetQuestion),
      content: Text(c.l10n.movementPuppetInfo, style: MW.body),
      actions: [
        TextButton(key: const Key('puppet_choose_m'), onPressed: () => Navigator.pop(c, false), child: Text(c.l10n.movementPuppetMale)),
        TextButton(key: const Key('puppet_choose_w'), onPressed: () => Navigator.pop(c, true), child: Text(c.l10n.movementPuppetFemale)),
      ],
    ),
  );

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || !_camera) return;
      final s = _source.status();
      if (s.quality != _status.quality || s.side != _status.side || _phase == _Phase.aufnahme) setState(() => _status = s);
    });
  }

  void _setFemale(bool v) {
    setState(() => _female = v);
    PuppetPrefs.saveFemale(v);
    _configure();
  }

  void _setMirror(bool v) {
    setState(() => _mirror = v);
    _configure();
  }

  Future<void> _start() async {
    if (!_source.available) {
      setState(() => _message = context.l10n.movementUnavailable);
      return;
    }
    var female = await PuppetPrefs.loadFemale();
    if (!mounted) return;
    if (female == null) {
      female = await _askPuppet();
      if (female == null || !mounted) return; // Frage abgebrochen: Kamera startet nicht
      await PuppetPrefs.saveFemale(female);
      if (!mounted) return;
    }
    _female = female;
    _configure();
    _status = const PoseStatus(PoseQuality.ok);
    _startPolling();
    setState(() {
      _phase = _Phase.vorbereiten;
      _message = null;
    });
    List<PoseFrame> frames;
    try {
      await _source.prepare();
      for (var i = Movement.countdown; i > 0; i--) {
        if (!mounted) return;
        setState(() {
          _phase = _Phase.countdown;
          _count = i;
        });
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      _recordStart = DateTime.now();
      setState(() => _phase = _Phase.aufnahme);
      frames = await _source.record(Movement.aufnahme);
    } catch (_) {
      // Kamera, Modell oder Erkennung fehlgeschlagen: feste Meldung, kein Ergebnis (08 Abschnitt 3)
      _poll?.cancel();
      _source.dispose();
      if (mounted) {
        setState(() {
          _phase = _Phase.bereit;
          _message = context.l10n.movementStartError;
        });
      }
      return;
    }
    _poll?.cancel();
    _source.dispose();
    final results = evaluate(widget.exercise.kriterien, frames);
    frames = const []; // Körperpunkte verwerfen (06-privacy.md, Abschnitt 6)
    if (!mounted) return;
    setState(() {
      _phase = _Phase.ergebnis;
      _results = results;
    });
  }

  String? _qualityText(BuildContext context) => switch (_status.quality) {
    PoseQuality.ok => null,
    PoseQuality.none => context.l10n.movementQualityNone,
    PoseQuality.partial => context.l10n.movementQualityPartial,
    PoseQuality.dark => context.l10n.movementQualityDark,
  };

  Widget _label(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(999)),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.ink),
    ),
  );

  /// Vorschau = Puppe, dazu klein das Kamerabild als Kontrollbild (08 Abschnitt 3a).
  Widget _cameraView() {
    final l = context.l10n;
    final template = widget.exercise.puppeVorlage != null;
    final quality = _phase == _Phase.vorbereiten ? null : _qualityText(context);
    final side = switch (_status.side) {
      'rechts' => l.movementRightArm,
      'links' => l.movementLeftArm,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: const Color(0xFFE6E8EC), child: _phase == _Phase.vorbereiten ? null : _source.preview()),
                if (_phase == _Phase.vorbereiten) const Center(child: CircularProgressIndicator()),
                if (template && _phase != _Phase.vorbereiten) ...[
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(l.movementTemplate),
                        if (side != null) ...[const SizedBox(height: 6), _label(side)],
                      ],
                    ),
                  ),
                  Positioned(right: 10, top: 10, child: _label(l.movementYou)),
                ],
                if (_phase == _Phase.countdown)
                  Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.9),
                        border: Border.all(color: MW.accent, width: 4),
                        boxShadow: MW.shadow,
                      ),
                      child: Text(
                        '$_count',
                        style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w700, color: MW.ink),
                      ),
                    ),
                  ),
                if (_phase == _Phase.aufnahme)
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        key: const Key('movement_timer'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: MW.danger),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _elapsed(),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MW.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (quality != null)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.7, // rechts unten liegt das Kontrollbild (08 Abschnitt 3a)
                      child: Container(
                        key: const Key('puppet_quality'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: MW.danger, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(quality, style: const TextStyle(fontSize: 14, color: MW.ink)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: MW.gap),
        MwCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l.movementPuppetMale, key: const Key('puppet_m'))),
                  ButtonSegment(value: true, label: Text(l.movementPuppetFemale, key: const Key('puppet_w'))),
                ],
                selected: {_female},
                onSelectionChanged: (v) => _setFemale(v.first),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(key: const Key('puppet_mirror'), value: _mirror, onChanged: _setMirror),
                  Text(l.movementMirror, style: MW.body),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: MW.gap),
        Text(switch (_phase) {
          _Phase.vorbereiten => l.movementStarting,
          _Phase.countdown => l.movementGetReady,
          _ => l.movementRecording,
        }, style: MW.body),
        if (_phase == _Phase.aufnahme) ...[
          const SizedBox(height: MW.gap),
          MwButton(l.movementDone, key: const Key('movement_finish'), onPressed: _source.finish),
        ],
      ],
    );
  }

  Widget _result(KriteriumErgebnis r) {
    final (icon, color, text) = switch (r.ergebnis) {
      Ergebnis.erfuellt => (Icons.check_circle, MW.primary, r.kriterium.textErfuellt),
      Ergebnis.nichtErfuellt => (Icons.error_outline, MW.danger, r.kriterium.textNichtErfuellt),
      Ergebnis.nichtErkennbar => (Icons.visibility_off_outlined, MW.muted, context.l10n.movementNotVisible),
      Ergebnis.nichtGeprueft => (Icons.remove_circle_outline, MW.muted, context.l10n.movementNoLimits),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: MW.gap),
      child: MwCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: MW.body)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.movementTitle)),
      body: ListView(
        padding: MW.pad,
        children: [
          Text(widget.exercise.name, style: MW.h2),
          const SizedBox(height: MW.gap),
          if (_phase == _Phase.bereit) ...[
            MwCard.primary(
              child: Text(l.movementHint, style: const TextStyle(fontSize: 14, color: MW.ink)),
            ),
            const SizedBox(height: MW.gap),
            if (_message != null) ...[
              MwCard.danger(
                child: Text(_message!, style: const TextStyle(fontSize: 14, color: MW.danger)),
              ),
              const SizedBox(height: MW.gap),
            ],
            MwButton(l.movementStart, key: const Key('movement_start'), onPressed: _start),
          ] else if (_phase != _Phase.ergebnis) ...[
            _cameraView(),
          ] else ...[
            if (_results!.isEmpty)
              // Übung ohne Kriterien: Analyse folgt später (08 Abschnitt 2, Schritt 7)
              Padding(
                padding: const EdgeInsets.only(bottom: MW.gap),
                child: MwCard(
                  key: const Key('movement_pending'),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.hourglass_empty, color: MW.muted),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l.movementPending, style: MW.body)),
                    ],
                  ),
                ),
              ),
            for (final r in _results!) _result(r),
            MwCard.danger(
              child: Text(
                l.movementExtra,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.danger),
              ),
            ),
            const SizedBox(height: MW.gap),
            MwButton(l.movementBack, key: const Key('movement_back'), kind: MwButtonKind.secondary, onPressed: () => Navigator.pop(context)),
          ],
          const SizedBox(height: MW.gap),
          Text(l.movementAutomatic, style: MW.tiny),
        ],
      ),
    );
  }
}
