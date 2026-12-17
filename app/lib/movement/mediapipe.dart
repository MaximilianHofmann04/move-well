import 'movement.dart';

/// Abbildung der MediaPipe-Pose-Punkte (Index) auf die Punktnamen aus specs/08-bewegungsfeedback.md, Abschnitt 4.
/// MediaPipe benennt links/rechts aus Sicht der gefilmten Person, wie 08. Es wird nichts getauscht.
const mediapipeIndex = <int, String>{
  0: 'nase',
  2: 'linkes_auge',
  5: 'rechtes_auge',
  7: 'linkes_ohr',
  8: 'rechtes_ohr',
  11: 'linke_schulter',
  12: 'rechte_schulter',
  13: 'linker_ellbogen',
  14: 'rechter_ellbogen',
  15: 'linkes_handgelenk',
  16: 'rechtes_handgelenk',
  23: 'linke_huefte',
  24: 'rechte_huefte',
  25: 'linkes_knie',
  26: 'rechtes_knie',
  27: 'linker_knoechel',
  28: 'rechter_knoechel',
};

/// Baut ein Bild aus der flachen Liste [x, y, visibility] je MediaPipe-Punkt.
/// x und y sind relativ (0–1) und werden mit [width]/[height] auf Pixel skaliert, damit Winkel nicht verzerrt sind (08 Abschnitt 3).
PoseFrame fromMediaPipe(List<double> flat, double width, double height) {
  final points = <String, PosePoint>{};
  for (final MapEntry(key: i, value: name) in mediapipeIndex.entries) {
    if (flat.length < (i + 1) * 3) continue;
    points[name] = PosePoint(flat[i * 3] * width, flat[i * 3 + 1] * height, flat[i * 3 + 2]);
  }
  return PoseFrame(points);
}
