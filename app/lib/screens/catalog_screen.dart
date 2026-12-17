import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_card.dart' show ExerciseMedia, isTodo;

/// Was „Diese Übung machen“ gerade bewirkt (specs/02-dialog.md, Abschnitt 2d). Entscheiden tut das Regelwerk.
enum CatalogAction { startFree, choose, notCandidate, busy }

/// Ermittelt die Aktion aus der laufenden Sitzung: frei starten nur ohne laufende Sitzung,
/// in der Auswahl nur Kandidaten (R-07), sonst nichts.
CatalogAction catalogAction(SessionView? v, String exerciseId) {
  if (v == null || v.state == 'ende') return CatalogAction.startFree;
  if (v.state == 'auswahl') {
    return v.candidates.any((c) => c.id == exerciseId) ? CatalogAction.choose : CatalogAction.notCandidate;
  }
  return CatalogAction.busy;
}

/// Übungskatalog (Tab „Übungen“): alle Übungen ansehen und eine selbst wählen (R-17).
class CatalogScreen extends StatefulWidget {
  final ApiClient api;

  /// Aktuelle Sitzung im Tab „Sitzung“, null ohne Sitzung.
  final SessionView? Function() session;
  final ValueChanged<String> onStartFree;
  final ValueChanged<String> onChoose;
  const CatalogScreen({super.key, required this.api, required this.session, required this.onStartFree, required this.onChoose});
  @override
  State<CatalogScreen> createState() => CatalogScreenState();
}

class CatalogScreenState extends State<CatalogScreen> {
  List<Exercise>? _all;
  Catalog _catalog = Catalog.empty;
  String? _error;
  String? _lang;
  String _query = '';
  String? _area;
  bool _noEquipment = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'de';
    if (code == _lang) return;
    _lang = code;
    widget.api.language = code;
    _load();
  }

  Future<void> _load() async {
    try {
      final ex = await widget.api.exercises();
      Catalog c = Catalog.empty;
      try {
        c = await widget.api.catalog();
      } on ApiException {
        // ohne Katalog werden IDs angezeigt
      }
      if (!mounted) return;
      setState(() {
        _all = ex.where((e) => !e.platzhalter).toList();
        _catalog = c;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = apiError(context.l10n, e));
    }
  }

  List<Exercise> get _visible {
    final q = _query.trim().toLowerCase();
    return (_all ?? []).where((e) {
      if (_area != null && e.bereich != _area) return false;
      if (_noEquipment && e.geraete.isNotEmpty) return false;
      if (q.isEmpty) return true;
      final text = [e.name, ...e.muskeln.map(_catalog.muskel), ...e.geraete.map(_catalog.geraet)].join(' ').toLowerCase();
      return text.contains(q);
    }).toList();
  }

  /// Öffnet die Detailansicht einer Übung, z. B. aus dem KI-Chat (02-dialog.md, Abschnitt 2f).
  Future<void> openById(String id) async {
    if (_all == null) await _load();
    final e = _all?.where((e) => e.id == id).firstOrNull;
    if (e != null && mounted) _open(e);
  }

  void _open(Exercise e) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(
          exercise: e,
          catalog: _catalog,
          action: catalogAction(widget.session(), e.id),
          onStartFree: () => widget.onStartFree(e.id),
          onChoose: () => widget.onChoose(e.id),
        ),
      ));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final areas = {for (final e in _all ?? <Exercise>[]) e.bereich};
    final visible = _visible;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: MW.pad, children: [
        Text(l.catalogTitle, style: MW.h1),
        const SizedBox(height: 6),
        Text(l.catalogIntro, style: MW.small),
        const SizedBox(height: MW.gap),
        if (_error != null) ...[
          MwCard.danger(child: Text(_error!, style: const TextStyle(fontSize: 14, color: MW.danger))),
          const SizedBox(height: MW.gap),
        ],
        TextField(
          key: const Key('catalog_search'),
          decoration: InputDecoration(hintText: l.catalogSearch, prefixIcon: const Icon(Icons.search), isDense: true),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: MW.gap),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChip(
            key: const Key('area_all'),
            label: Text(l.catalogAll),
            selected: _area == null,
            onSelected: (_) => setState(() => _area = null),
          ),
          for (final a in _catalog.bereiche.keys.where(areas.contains))
            ChoiceChip(
              key: Key('area_$a'),
              label: Text(_catalog.bereiche[a]!),
              selected: _area == a,
              onSelected: (_) => setState(() => _area = _area == a ? null : a),
            ),
          FilterChip(
            key: const Key('filter_no_equipment'),
            label: Text(l.catalogNoEquipment),
            selected: _noEquipment,
            onSelected: (v) => setState(() => _noEquipment = v),
          ),
        ]),
        const SizedBox(height: MW.gap),
        if (_all == null && _error == null)
          const Center(child: CircularProgressIndicator(color: MW.primary))
        else if (visible.isEmpty)
          Text(l.catalogEmpty, style: MW.small)
        else
          for (final e in visible) ...[
            _tile(l, e),
            const SizedBox(height: 8),
          ],
      ]),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: MW.bg, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MW.muted)),
      );

  Widget _tile(AppLocalizations l, Exercise e) => Material(
        color: MW.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('catalog_${e.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(e),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFECEDF0)), boxShadow: MW.shadow, color: MW.surface),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: MW.accentSoft, borderRadius: BorderRadius.circular(12)),
                child: Icon(e.geraete.isEmpty ? Icons.self_improvement : Icons.fitness_center, color: MW.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: MW.ink)),
                  if (e.muskeln.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(e.muskeln.map(_catalog.muskel).join(', '), style: MW.small, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    if (e.geraete.isEmpty)
                      _chip(l.noEquipment)
                    else
                      for (final g in e.geraete) _chip(_catalog.geraet(g)),
                  ]),
                ]),
              ),
              const Icon(Icons.chevron_right, color: MW.muted),
            ]),
          ),
        ),
      );
}

/// Detailansicht einer Übung im Katalog.
class ExerciseDetailScreen extends StatelessWidget {
  final Exercise exercise;
  final Catalog catalog;
  final CatalogAction action;
  final VoidCallback onStartFree;
  final VoidCallback onChoose;
  const ExerciseDetailScreen(
      {super.key, required this.exercise, required this.catalog, required this.action, required this.onStartFree, required this.onChoose});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final e = exercise;
    final steps = e.schritte.where((s) => !isTodo(s.text)).toList();
    final stopRules = e.abbruchregeln.where((r) => !isTodo(r)).toList();
    final note = switch (action) {
      CatalogAction.startFree => l.catalogFreeHint,
      CatalogAction.choose => l.catalogChooseHint,
      CatalogAction.notCandidate => l.catalogNotCandidate,
      CatalogAction.busy => l.catalogBusy,
    };
    final enabled = action == CatalogAction.startFree || action == CatalogAction.choose;
    return Scaffold(
      appBar: AppBar(title: Text(e.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(padding: MW.pad, children: [
            Text(e.name, style: MW.h2),
            const SizedBox(height: 8),
            const Align(alignment: Alignment.centerLeft, child: DraftBadge()),
            const SizedBox(height: MW.gap),
            ExerciseMedia(exercise: e, catalog: catalog),
            const SizedBox(height: MW.gap),
            Text(l.equipmentTitle, style: MW.label),
            const SizedBox(height: 2),
            Text(e.geraete.isEmpty ? l.noEquipment : e.geraete.map(catalog.geraet).join(', '), style: MW.small),
            if (steps.isNotEmpty) ...[
              const SizedBox(height: MW.gap),
              Text(l.stepsTitle, style: MW.label),
              const SizedBox(height: 4),
              for (final (i, s) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${i + 1}. ${s.text}', style: MW.body),
                ),
            ],
            if (!isTodo(e.dosierung)) ...[
              const SizedBox(height: 8),
              MwCard(child: Text(e.dosierung, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.ink))),
            ],
            if (stopRules.isNotEmpty) ...[
              const SizedBox(height: MW.gap),
              MwCard.danger(
                child: Text(l.stopAt(stopRules.join(', ')),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: MW.danger)),
              ),
            ],
            if (!isTodo(e.quelle)) ...[
              const SizedBox(height: MW.gap),
              Text(l.source(e.quelle), style: MW.tiny),
            ],
            const SizedBox(height: MW.gap),
            Text(note, key: const Key('catalog_note'), style: MW.small),
            const SizedBox(height: 8),
            MwButton(
              l.catalogStart,
              key: const Key('catalog_start'),
              onPressed: !enabled
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      action == CatalogAction.startFree ? onStartFree() : onChoose();
                    },
            ),
          ]),
        ),
      ),
    );
  }
}
