import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../widgets/body_map.dart' show BodyColors;

/// Platzhalter für das Übungsvideo (03-exercise-schema.md, Feld video). Videos werden später eingefügt.
class VideoPlaceholder extends StatelessWidget {
  final String status; // platzhalter | vorhanden
  final String? url;
  const VideoPlaceholder({super.key, required this.status, this.url});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final vorhanden = status == 'vorhanden' && url != null;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        key: const Key('video_placeholder'),
        decoration: BoxDecoration(color: BodyColors.background, borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(8),
        // Skaliert mit, wenn das Video schmal neben dem Körpermodell steht.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white54, width: 2),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white54, size: 34),
              ),
              const SizedBox(height: 10),
              Text(
                vorhanden ? l.videoUrl(url!) : l.videoSoon,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
              ),
              if (!vorhanden) ...[const SizedBox(height: 2), Text(l.videoLater, style: const TextStyle(fontSize: 11, color: Colors.white54))],
            ],
          ),
        ),
      ),
    );
  }
}
