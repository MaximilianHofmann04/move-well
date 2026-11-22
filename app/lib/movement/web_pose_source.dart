import 'dart:js_interop';

import 'package:flutter/widgets.dart';

import 'mediapipe.dart';
import 'movement.dart';

/// Web: Kamera und MediaPipe Pose Landmarker über web/mediapipe/pose.js (specs/08-bewegungsfeedback.md, Abschnitt 3).
/// Alles läuft im Browser. Bilder und Körperpunkte gehen nicht an das Backend oder an Dritte.
PoseSource createPoseSource() => WebPoseSource();

@JS('mwPose')
external _MwPose? get _mwPose;

extension type _MwPose(JSObject _) implements JSObject {
  external bool available();
  external JSPromise<JSAny?> prepare();
  external void attach(JSObject container);
  external JSPromise<_Recording> record(int ms);
  external void finish();
  external void dispose();
}

extension type _Recording(JSObject _) implements JSObject {
  external double get width;
  external double get height;
  external JSArray<JSFloat64Array> get frames;
}

class WebPoseSource implements PoseSource {
  @override
  bool get available => _mwPose?.available() ?? false;

  @override
  Future<void> prepare() async {
    final p = _mwPose;
    if (p == null) throw StateError('pose.js nicht geladen');
    await p.prepare().toDart;
  }

  @override
  Widget preview() => HtmlElementView.fromTagName(
        tagName: 'div',
        onElementCreated: (el) => _mwPose?.attach(el as JSObject),
      );

  @override
  Future<List<PoseFrame>> record(Duration max) async {
    final p = _mwPose;
    if (p == null) return const [];
    final r = await p.record(max.inMilliseconds).toDart;
    return [for (final f in r.frames.toDart) fromMediaPipe(f.toDart, r.width, r.height)];
  }

  @override
  void finish() => _mwPose?.finish();

  @override
  void dispose() => _mwPose?.dispose();
}
