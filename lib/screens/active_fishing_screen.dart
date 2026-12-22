import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/active_fishing_store.dart';
import '../data/tackle_store.dart';
import '../models/active_fishing_session.dart';
import '../models/catch_record.dart';
import '../models/fishing_session_record.dart';
import '../models/neighbor_note.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';
import '../widgets/catch_sheet.dart';
import '../widgets/cast_tackle_sheet.dart';
import 'neighbor_point_picker_screen.dart';
import 'tackle_details_screen.dart';

class ActiveFishingScreen extends StatelessWidget {
  final ActiveFishingSession session;
  final List<TackleSet> tackleSets;
  final List<Polygon<String>> waterPolygons;
  final bool showScaffold;
  final FishingSessionRecord? historicalRecord;
  final VoidCallback? onFinished;

  const ActiveFishingScreen({
    super.key,
    required this.session,
    required this.tackleSets,
    this.waterPolygons = const [],
    this.showScaffold = true,
    this.historicalRecord,
    this.onFinished,
  });

  List<TackleSet> get _displayTackleSets => historicalRecord?.tackleSets ??
      ActiveFishingStore.instance.tackleSets;
  List<Polygon<String>> get _displayWaterPolygons =>
      historicalRecord?.waterPolygons ??
      ActiveFishingStore.instance.waterPolygons;
  List<TackleCast> get _displayCasts => historicalRecord?.casts ?? ActiveFishingStore.instance.casts;
  List<CatchRecord> get _displayCatches => historicalRecord?.catches ?? ActiveFishingStore.instance.catches;
  List<NeighborNote> get _displayNeighborNotes => historicalRecord?.neighborNotes ?? ActiveFishingStore.instance.neighborNotes;

  String _dateTime(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$day.$month.${value.year} $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final content = AnimatedBuilder(
      animation: ActiveFishingStore.instance,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            session.waterName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text('Початок: ${_dateTime(session.startedAt)}'),
          if (session.endedAt != null)
            Text('Завершення: ${_dateTime(session.endedAt!)}'),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _openPointPreview(context),
              tooltip: 'Показати точку на карті',
              icon: const Icon(Icons.map_outlined),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
             'Комплекти',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ..._displayTackleSets.map(
            (tackleSet) {
              final casts = _displayCasts
                  .where((item) => item.tackleSetId == tackleSet.id)
                  .toList();
              final TackleCast? cast = casts.isEmpty ? null : casts.last;
              final catches = _displayCatches
                  .where((item) => item.tackleSetId == tackleSet.id)
                  .toList();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.phishing),
                        title: Text(tackleSet.name),
                        subtitle: Text(
                          cast == null
                              ? 'Не закинута'
                              : 'Закинута на ${cast.directionHour} год.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TackleDetailsScreen(
                              tackleSet: tackleSet,
                              casts: casts,
                              catches: catches,
                            ),
                          ),
                        ),
                      ),
                      if (historicalRecord == null) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _openCatchSheet(context, tackleSet),
                            icon: const Icon(Icons.set_meal_outlined),
                            label: const Text('Клюнуло'),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _openCastSheet(context, tackleSet),
                            icon: const Icon(Icons.near_me_outlined),
                            label: Text(
                              cast == null
                                  ? 'Закинути цей комплект'
                                  : 'Перезакинути цей комплект',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          if (historicalRecord == null) ...[
            OutlinedButton.icon(
              onPressed: () => _addTackleToSession(context),
              icon: const Icon(Icons.add),
              label: const Text('Додати комплект до сесії'),
            ),
            OutlinedButton(
              onPressed: () => _finishFishing(context),
              child: const Text('Завершити риболовлю'),
            ),
          ],
        ],
      ),
    );

    if (!showScaffold) {
      return Column(
        children: [
          Expanded(child: content),
          if (historicalRecord == null)
            _neighborNotesBar(context),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          historicalRecord == null ? 'Активна риболовля' : 'Сесія',
        ),
        actions: [
          if (historicalRecord != null)
            IconButton(
              tooltip: 'Видалити сесію',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteHistoricalSession(context),
            ),
        ],
      ),
      body: content,
      bottomNavigationBar: historicalRecord == null
          ? _neighborNotesBar(context)
          : null,
    );
  }

  Widget _neighborNotesBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.centerLeft,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: ElevatedButton.icon(
            onPressed: () => _openNeighborNoteSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Нотатки про сусідів'),
          ),
        ),
      ),
    );
  }

  Future<void> _openNeighborNoteSheet(BuildContext context) async {
    const neighborColors = [
      Colors.blue,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.amber,
    ];
    final color = neighborColors[
      _displayNeighborNotes.length % neighborColors.length
    ];

    final note = await Navigator.of(context).push<NeighborNote>(
      MaterialPageRoute(
        builder: (_) => NeighborPointPickerScreen(
          myPoint: LatLng(session.latitude, session.longitude),
          waterPolygons: _displayWaterPolygons,
          neighborColor: color,
          existingNotes: _displayNeighborNotes,
          initialZoom: session.mapZoom,
        ),
      ),
    );
    if (!context.mounted || note == null) return;
    try {
      await ActiveFishingStore.instance.addNeighborNote(note);
    } catch (exception) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося зберегти сусіда: $exception')),
      );
    }
  }

  Future<void> _openCastSheet(
    BuildContext context,
    TackleSet tackleSet,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.65,
        child: CastTackleSheet(
          tackleSet: tackleSet,
          latitude: session.latitude,
          longitude: session.longitude,
          onCastConfirmed: ActiveFishingStore.instance.addCast,
        ),
      ),
    );
  }

  Future<void> _openCatchSheet(
    BuildContext context,
    TackleSet tackleSet,
  ) async {
    final casts = _displayCasts
        .where((item) => item.tackleSetId == tackleSet.id)
        .toList();
    if (casts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Спочатку закиньте цей комплект')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.75,
        child: CatchSheet(
          tackleSet: tackleSet,
          tackleCastId: casts.last.id,
          onConfirmed: ActiveFishingStore.instance.addCatch,
        ),
      ),
    );
  }

  Future<void> _addTackleToSession(BuildContext context) async {
    final currentIds = _displayTackleSets.map((item) => item.id).toSet();
    final available = TackleStore.instance.items
        .where((item) => !currentIds.contains(item.id))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Немає нових комплектів для додавання')),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Додати комплект до сесії',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            ...available.map(
              (tackleSet) => ListTile(
                leading: const Icon(Icons.phishing),
                title: Text(tackleSet.name),
                onTap: () async {
                  try {
                    await ActiveFishingStore.instance.addTackleSet(tackleSet);
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (exception) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Не вдалося додати комплект: $exception'),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteHistoricalSession(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Видалити сесію?'),
        content: Text(
          'Сесію «${session.waterName}» та всі її закиди, улови й нотатки буде видалено без можливості відновлення.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;

    try {
      await ActiveFishingStore.instance.deleteSession(session.id);
    } catch (exception) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося видалити сесію: $exception')),
      );
      return;
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _finishFishing(BuildContext context) async {
    final shouldFinish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Завершити риболовлю?'),
        content: const Text(
          'Після підтвердження сесія стане завершеною. Усі закиди та улови залишаться в історії.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Підтвердити'),
          ),
        ],
      ),
    );

    if (shouldFinish != true) return;
    try {
      await ActiveFishingStore.instance.finish();
    } catch (exception) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося завершити сесію: $exception')),
      );
      return;
    }
    if (onFinished != null && context.mounted) {
      onFinished!();
    } else if (showScaffold && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openPointPreview(BuildContext context) async {
    final greenPolygons = _displayWaterPolygons
        .map(
          (polygon) => Polygon<String>(
            points: polygon.points,
            holePointsList: polygon.holePointsList,
            color: Colors.green.withAlpha(160),
            borderColor: Colors.green.shade900,
            borderStrokeWidth: 2,
          ),
        )
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AnimatedBuilder(
        animation: ActiveFishingStore.instance,
        builder: (context, _) => FractionallySizedBox(
          heightFactor: 0.5,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Text(
                session.waterName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(session.latitude, session.longitude),
                  initialZoom: session.mapZoom,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.fishtracker',
                  ),
                  PolygonLayer<String>(polygons: greenPolygons),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(session.latitude, session.longitude),
                        width: 70,
                        height: 62,
                         alignment: Alignment.topCenter,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Я',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                shadows: [
                                  Shadow(color: Colors.white, blurRadius: 3),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.location_pin,
                              color: Colors.red,
                              size: 40,
                            ),
                          ],
                        ),
                      ),
                      ..._displayNeighborNotes
                          .asMap()
                          .entries
                          .map((entry) {
                        const colors = [
                          Colors.blue,
                          Colors.orange,
                          Colors.purple,
                          Colors.teal,
                          Colors.pink,
                          Colors.amber,
                        ];
                        final note = entry.value;
                        return Marker(
                          point: LatLng(note.latitude, note.longitude),
                          width: 100,
                          height: 64,
                           alignment: Alignment.topCenter,
                          child: GestureDetector(
                            onTap: () => _showNeighborNote(context, note),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  note.neighborName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                    shadows: [
                                      Shadow(color: Colors.white, blurRadius: 3),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.location_pin,
                                  color: colors[entry.key % colors.length],
                                  size: 38,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Future<void> _showNeighborNote(
    BuildContext context,
    NeighborNote note,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _NeighborNoteEditDialog(note: note),
    );
  }
}

class _NeighborNoteEditDialog extends StatefulWidget {
  final NeighborNote note;

  const _NeighborNoteEditDialog({required this.note});

  @override
  State<_NeighborNoteEditDialog> createState() =>
      _NeighborNoteEditDialogState();
}

class _NeighborNoteEditDialogState extends State<_NeighborNoteEditDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _textController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.note.neighborName);
    _textController = TextEditingController(text: widget.note.text);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ActiveFishingStore.instance.updateNeighborNote(
        NeighborNote(
          id: widget.note.id,
          neighborName: _nameController.text.trim(),
          text: _textController.text.trim(),
          latitude: widget.note.latitude,
          longitude: widget.note.longitude,
          createdAt: widget.note.createdAt,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (exception) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося зберегти нотатку: $exception')),
      );
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ActiveFishingStore.instance.removeNeighborNote(widget.note.id);
      if (mounted) Navigator.pop(context);
    } catch (exception) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося видалити нотатку: $exception')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Редагувати нотатку'),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.35,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                enabled: !_saving,
                decoration: const InputDecoration(labelText: 'Назва сусіда'),
              ),
              TextField(
                controller: _textController,
                enabled: !_saving,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Нотатка'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : _delete,
          child: const Text('Видалити'),
        ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Скасувати'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Збереження...' : 'Зберегти'),
        ),
      ],
    );
  }
}
