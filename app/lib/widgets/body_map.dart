import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:xml/xml.dart';

import '../api/models.dart';
import '../theme.dart';

/// Körpermodell aus app/assets/body (eigene Zeichnung, tools/bodygen.py).
/// Jede Muskelfläche trägt ihre Auswahl-ID (specs/05-api.md, F2).
class BodyModel {
  final String view; // vorne | hinten
  final Size size;
  final List<Path> silhouette;
  final List<(String, Path)> muscles;
  final List<Path> deco;
  BodyModel(this.view, this.size, this.silhouette, this.muscles, this.deco);

  Iterable<String> get muscleIds => muscles.map((m) => m.$1);

  factory BodyModel.parse(String svg) {
    final root = XmlDocument.parse(svg).rootElement;
    final vb = (root.getAttribute('viewBox') ?? '0 0 200 440').split(' ').map(double.parse).toList();
    List<XmlElement> paths(String group) =>
        root.findAllElements('g').where((g) => g.getAttribute('id') == group).expand((g) => g.findElements('path')).toList();
    return BodyModel(
      root.getAttribute('data-ansicht') ?? '',
      Size(vb[2], vb[3]),
      [for (final p in paths('silhouette')) parseSvgPathData(p.getAttribute('d')!)],
      [for (final p in paths('muskeln')) (p.getAttribute('id')!, parseSvgPathData(p.getAttribute('d')!))],
      [for (final p in paths('deko')) parseSvgPathData(p.getAttribute('d')!)],
    );
  }

  /// Muskel-ID an einem Punkt in viewBox-Koordinaten. Die zuletzt gezeichnete Fläche liegt oben.
  String? hit(Offset p) {
    for (final (id, path) in muscles.reversed) {
      if (path.contains(p)) return id;
    }
    return null;
  }

  static (BodyModel, BodyModel)? _cache;

  /// Lädt Vorder- und Rückansicht einmal aus den Assets.
  static Future<(BodyModel, BodyModel)> load([AssetBundle? bundle]) async {
    if (_cache != null) return _cache!;
    final b = bundle ?? rootBundle;
    final front = BodyModel.parse(await b.loadString('assets/body/body_front.svg'));
    final back = BodyModel.parse(await b.loadString('assets/body/body_back.svg'));
    return _cache = (front, back);
  }
}

/// Markiert die Zielmuskeln einer Übung (IDs ohne Seite) auf beiden Körperseiten.
Set<String> targetSelection(Iterable<String> muscles) => {for (final m in muscles) ...[m, '${m}_links', '${m}_rechts']};

/// Fester Platzhalter, solange das Körpermodell lädt (kein animierter Indikator).
class BodyMapLoading extends StatelessWidget {
  final Object? error;
  const BodyMapLoading({super.key, this.error});
  @override
  Widget build(BuildContext context) => Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: BodyColors.background, borderRadius: BorderRadius.circular(16)),
        child: Text(error == null ? 'Körpermodell wird geladen …' : 'Körpermodell konnte nicht geladen werden.',
            style: const TextStyle(fontSize: 12, color: Colors.white70)),
      );
}

/// Farben wie die Vorlage: dunkler Grund, graue Muskeln, weiße Kontur.
class BodyColors {
  static const background = Color(0xFF111111);
  static const body = Color(0xFF1C1C1C);
  static const muscle = Color(0xFF6B6B6B);
  static const line = Color(0xFFFFFFFF);
  static const selected = MW.primary;
}

class _BodyPainter extends CustomPainter {
  final BodyModel model;
  final Set<String> selected;
  _BodyPainter(this.model, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / model.size.width, size.height / model.size.height);
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = BodyColors.line
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (final p in model.silhouette) {
      canvas.drawPath(p, fill..color = BodyColors.body);
      canvas.drawPath(p, stroke..strokeWidth = 1.6);
    }
    for (final (id, p) in model.muscles) {
      canvas.drawPath(p, fill..color = selected.contains(id) ? BodyColors.selected : BodyColors.muscle);
      canvas.drawPath(p, stroke..strokeWidth = 1.3);
    }
    for (final p in model.deco) {
      canvas.drawPath(p, stroke..strokeWidth = 1.1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.model != model || !setEquals(old.selected, selected);
}

bool setEquals(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

/// Vorder- und Rückansicht nebeneinander. Ohne [onToggle] nur Anzeige (z. B. Zielmuskeln einer Übung).
class BodyMap extends StatelessWidget {
  final (BodyModel, BodyModel) models;
  final Set<String> selected;
  final ValueChanged<String>? onToggle;
  const BodyMap({super.key, required this.models, required this.selected, this.onToggle});

  Widget _figure(BodyModel m) {
    final (left, right) = m.view == 'vorne' ? ('rechts', 'links') : ('links', 'rechts');
    return Expanded(
      child: Column(children: [
        Text(m.view == 'vorne' ? 'Vorne' : 'Hinten',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: m.size.width / m.size.height,
          child: LayoutBuilder(
            builder: (context, c) => GestureDetector(
              key: Key('bodymap_${m.view}'),
              behavior: HitTestBehavior.opaque,
              onTapUp: onToggle == null
                  ? null
                  : (d) {
                      final p = Offset(d.localPosition.dx / c.maxWidth * m.size.width, d.localPosition.dy / c.maxHeight * m.size.height);
                      final id = m.hit(p);
                      if (id != null) onToggle!(id);
                    },
              child: CustomPaint(size: Size(c.maxWidth, c.maxHeight), painter: _BodyPainter(m, selected)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(left, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          Text(right, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(color: BodyColors.background, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _figure(models.$1),
          const SizedBox(width: 12),
          _figure(models.$2),
        ]),
      );
}

/// F2 als Körpermodell (Screen 10): Muskeln antippen, gewählte als Chips, „Weiß nicht genau“ (A-14), Ganzkörper (A-15).
class BodyMapQuestion extends StatelessWidget {
  final (BodyModel, BodyModel) models;
  final List<AnswerOption> options;
  final Set<String> value;
  final ValueChanged<Set<String>> onChanged;
  final bool busy;
  const BodyMapQuestion(
      {super.key, required this.models, required this.options, required this.value, required this.onChanged, this.busy = false});

  static const ganzkoerper = 'ganzkoerper';

  void _toggle(String id) {
    if (busy) return;
    final next = {...value};
    if (next.contains(id)) {
      next.remove(id);
    } else if (id == ganzkoerper) {
      next
        ..clear()
        ..add(id);
    } else {
      next
        ..remove(ganzkoerper)
        ..add(id);
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final labels = {for (final o in options) o.value: o.label};
    final areas = options.where((o) => o.value.startsWith('bereich:')).toList();
    final hasAll = labels.containsKey(ganzkoerper);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BodyMap(models: models, selected: value, onToggle: _toggle),
      const SizedBox(height: MW.gap),
      if (value.isNotEmpty)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final id in value)
            InputChip(
              key: Key('chip_$id'),
              label: Text(labels[id] ?? id),
              onDeleted: busy ? null : () => _toggle(id),
              deleteIcon: Icon(Icons.close, size: 16, key: Key('chip_del_$id')),
              deleteButtonTooltipMessage: 'Entfernen',
              backgroundColor: MW.primarySoft,
              side: BorderSide.none,
            ),
        ])
      else
        const Text('Noch nichts ausgewählt.', style: MW.small),
      const SizedBox(height: MW.gap),
      if (hasAll) ...[
        OptionTile(
          key: const Key('bm_ganzkoerper'),
          label: labels[ganzkoerper]!,
          checkbox: true,
          selected: value.contains(ganzkoerper),
          onTap: busy ? null : () => _toggle(ganzkoerper),
        ),
        const SizedBox(height: MW.gap),
      ],
      if (areas.isNotEmpty) ...[
        const Text('Weiß nicht genau? Wähle einen Bereich:', style: MW.label),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final a in areas)
            FilterChip(
              key: Key('bm_${a.value}'),
              label: Text(a.label.replaceAll(' (weiß nicht genau)', '')),
              selected: value.contains(a.value),
              onSelected: busy ? null : (_) => _toggle(a.value),
              selectedColor: MW.primarySoft,
              showCheckmark: false,
            ),
        ]),
        const SizedBox(height: MW.gap),
      ],
    ]);
  }
}
