import 'package:app/movement/mediapipe.dart';
import 'package:app/movement/movement.dart';
import 'package:flutter_test/flutter_test.dart';

/// 33 MediaPipe-Punkte als flache Liste [x, y, visibility, ...], alle auf (0,0) mit Sicherheit 0.
List<double> empty() => List<double>.filled(33 * 3, 0);

void setPoint(List<double> flat, int i, double x, double y, double v) {
  flat[i * 3] = x;
  flat[i * 3 + 1] = y;
  flat[i * 3 + 2] = v;
}

void main() {
  test('Abbildung der Indizes auf Punktnamen (08 Abschnitt 3)', () {
    expect(mediapipeIndex, {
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
    });
    expect(fromMediaPipe(empty(), 640, 480).points.keys.toSet(), mediapipeIndex.values.toSet());
  });

  test('Seiten werden nicht getauscht, Sicherheit aus visibility', () {
    final flat = empty();
    setPoint(flat, 11, 0.7, 0.3, 0.9); // linke Schulter der Person
    setPoint(flat, 12, 0.3, 0.3, 0.4);
    final f = fromMediaPipe(flat, 1, 1);
    expect(f.points['linke_schulter']!.x, 0.7);
    expect(f.points['linke_schulter']!.confidence, 0.9);
    expect(f.points['rechte_schulter']!.confidence, 0.4);
  });

  test('Koordinaten werden auf die Bildgröße skaliert, sonst wären Winkel verzerrt', () {
    // Im 2:1-Bild: Ohren bei x = 0,25 / 0,75, Nase 0,25 tiefer → in Pixeln gleichschenklig rechtwinklig.
    final flat = empty();
    setPoint(flat, 7, 0.25, 0.25, 1);
    setPoint(flat, 0, 0.5, 0.75, 1);
    setPoint(flat, 8, 0.75, 0.25, 1);
    final f = fromMediaPipe(flat, 200, 100);
    expect(f.points['nase']!.x, 100);
    expect(f.points['nase']!.y, 75);
    expect(angleAt(f, 'linkes_ohr', 'nase', 'rechtes_ohr', 0.5), closeTo(90, 0.01));
  });

  test('Zu kurze Liste: fehlende Punkte werden weggelassen, nicht geraten', () {
    final f = fromMediaPipe(List<double>.filled(12 * 3, 0.5), 1, 1); // Punkte 0–11
    expect(f.points.containsKey('linke_schulter'), isTrue);
    expect(f.points.containsKey('rechte_schulter'), isFalse);
    expect(f.points.containsKey('rechter_knoechel'), isFalse);
  });

  test('Ohne Web läuft die Auswertung nicht (Android/iOS vorerst nicht verfügbar)', () {
    expect(createPoseSource().available, isFalse);
  });
}
