import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/neighbor_note.dart';

class NeighborPointPickerScreen extends StatefulWidget {
  final LatLng myPoint;
  final List<Polygon<String>> waterPolygons;
  final Color neighborColor;
  final List<NeighborNote> existingNotes;
  final double initialZoom;

  const NeighborPointPickerScreen({
    super.key,
    required this.myPoint,
    required this.waterPolygons,
    required this.neighborColor,
    required this.existingNotes,
    this.initialZoom = 15,
  });

  @override
  State<NeighborPointPickerScreen> createState() =>
      _NeighborPointPickerScreenState();
}

class _NeighborPointPickerScreenState extends State<NeighborPointPickerScreen> {
  LatLng? _neighborPoint;
  final _nameController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _saveNote() {
    final point = _neighborPoint;
    final name = _nameController.text.trim();
    if (point == null || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Виберіть точку та введіть назву')),
      );
      return;
    }

    Navigator.pop(
      context,
      NeighborNote(
        id: DateTime.now().toIso8601String(),
        neighborName: name,
        text: _noteController.text.trim(),
        latitude: point.latitude,
        longitude: point.longitude,
        createdAt: DateTime.now(),
      ),
    );
  }

  bool _isInsideWater(LatLng point) {
    return widget.waterPolygons.any(
      (polygon) => _isInsidePolygon(point, polygon.points),
    );
  }

  bool _isInsidePolygon(LatLng point, List<LatLng> polygon) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final first = polygon[i];
      final second = polygon[j];
      final intersects =
          ((first.latitude > point.latitude) !=
                  (second.latitude > point.latitude)) &&
              (point.longitude <
                  (second.longitude - first.longitude) *
                          (point.latitude - first.latitude) /
                          (second.latitude - first.latitude) +
                      first.longitude);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  @override
  Widget build(BuildContext context) {
    final greenPolygons = widget.waterPolygons
        .map(
          (polygon) => Polygon<String>(
            points: polygon.points,
            holePointsList: polygon.holePointsList,
            color: Colors.green.withAlpha(150),
            borderColor: Colors.green.shade900,
            borderStrokeWidth: 2,
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Точка сусіда')),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: widget.myPoint,
              initialZoom: widget.initialZoom,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
              onTap: (_, point) {
                if (_isInsideWater(point)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Точку сусіда не можна ставити у водоймі'),
                    ),
                  );
                  return;
                }
                setState(() => _neighborPoint = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.fishtracker',
              ),
              PolygonLayer<String>(polygons: greenPolygons),
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.myPoint,
                    width: 60,
                    height: 62,
                    alignment: Alignment.topCenter,
                    child: const Column(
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
                        Icon(Icons.location_pin, color: Colors.red, size: 38),
                      ],
                    ),
                  ),
                  ...widget.existingNotes.asMap().entries.map((entry) {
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
                      width: 110,
                      height: 64,
                      alignment: Alignment.topCenter,
                      child: Column(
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
                    );
                  }),
                  if (_neighborPoint != null)
                    Marker(
                      point: _neighborPoint!,
                      width: 100,
                      height: 60,
                       alignment: Alignment.topCenter,
                      child: Column(
                        children: [
                          Icon(Icons.location_pin, color: widget.neighborColor, size: 38),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.36,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    Text(
                      _neighborPoint == null
                          ? 'Виберіть точку для сусіда'
                          : 'Дані сусіда',
                    ),
                    if (_neighborPoint != null) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Назва сусіда',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Нотатка',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _neighborPoint == null ? null : _saveNote,
                        child: const Text('Підтвердити сусіда'),
                      ),
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
