import 'movement.dart';

/// Android, iOS und Tests: noch keine Haltungserkennung (08, TODO ML Kit).
PoseSource createPoseSource() => UnavailablePoseSource();
