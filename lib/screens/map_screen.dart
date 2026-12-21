import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/services.dart';

import '../data/tackle_store.dart';
import '../data/active_fishing_store.dart';
import '../models/tackle_set.dart';
import 'active_fishing_screen.dart';
import 'profile_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LayerHitNotifier<String> _hitNotifier = ValueNotifier(null);
  final TextEditingController _waterNameController =
      TextEditingController();

  List<Polygon<String>> _polygons = [];
  String? _selectedWaterId;
  String? _selectedWaterName;
  LatLng? _fishingPoint;
  List<TackleSet> _selectedTackleSets = [];
  bool _isWaterConfirmed = false;
  bool _isLoading = false;
  bool _watersVisible = false;
  double _currentZoom = 8;

  @override
  void dispose() {
    _waterNameController.dispose();
    super.dispose();
  }

  Future<void> _loadWaterBodies() async {
    if (_watersVisible || _isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final jsonString = await rootBundle.loadString(
        'assets/geojson/water_bodies_lviv.geojson',
      );
      final geoJson = jsonDecode(jsonString) as Map<String, dynamic>;
      final features = geoJson['features'] as List<dynamic>;
      final polygons = <Polygon<String>>[];

      for (final feature in features) {
        final featureMap = feature as Map<String, dynamic>;
        final geometry = featureMap['geometry'] as Map<String, dynamic>?;
        if (geometry == null) continue;

        final properties =
            (featureMap['properties'] as Map<String, dynamic>?) ?? {};
        final waterId = '${properties['@id'] ?? polygons.length}';
        final name = '${properties['name:uk'] ?? properties['name'] ?? ''}';
        final type = geometry['type'];
        final coordinates = geometry['coordinates'];

        if (type == 'Polygon') {
          _addPolygon(
            polygons,
            coordinates as List<dynamic>,
            waterId,
            name,
          );
        } else if (type == 'MultiPolygon') {
          for (final polygonCoordinates in coordinates as List<dynamic>) {
            _addPolygon(
              polygons,
              polygonCoordinates as List<dynamic>,
              waterId,
              name,
            );
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _polygons = polygons;
        _watersVisible = true;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не вдалося завантажити водойми')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _addPolygon(
    List<Polygon<String>> polygons,
    List<dynamic> rings,
    String waterId,
    String name,
  ) {
    if (rings.isEmpty) return;

    List<LatLng> convertRing(dynamic ring) {
      return (ring as List<dynamic>)
          .map((point) {
            final coordinates = point as List<dynamic>;
            return LatLng(
              (coordinates[1] as num).toDouble(),
              (coordinates[0] as num).toDouble(),
            );
          })
          .toList();
    }

    final outerRing = convertRing(rings.first);
    if (outerRing.length < 3) return;

    final holes = rings.length > 1
        ? rings.skip(1).map(convertRing).toList()
        : <List<LatLng>>[];

    polygons.add(
      Polygon<String>(
        points: outerRing,
        holePointsList: holes,
        color: _selectedWaterId == waterId
            ? Colors.green.withAlpha(180)
            : Colors.blue.withAlpha(90),
        borderColor: _selectedWaterId == waterId
            ? Colors.green.shade900
            : Colors.blue.shade700,
        borderStrokeWidth: _selectedWaterId == waterId ? 3 : 1,
        hitValue: '$waterId|$name',
      ),
    );
  }

  void _selectWater() {
    final hitValues = _hitNotifier.value?.hitValues;
    if (hitValues == null || hitValues.isEmpty) return;

    final selected = hitValues.first.split('|');
    setState(() {
      _selectedWaterId = selected.first;
      _isWaterConfirmed = false;
      _fishingPoint = null;
      _selectedWaterName = selected.length > 1 && selected[1].isNotEmpty
          ? selected[1]
          : 'Водойма без назви';
      _waterNameController.text = _selectedWaterName!;
      _polygons = _polygons.map((polygon) {
        final isSelected = polygon.hitValue?.startsWith('$_selectedWaterId|') ?? false;
        return Polygon<String>(
          points: polygon.points,
          holePointsList: polygon.holePointsList,
          hitValue: polygon.hitValue,
          color: isSelected
              ? Colors.green.withAlpha(180)
              : Colors.blue.withAlpha(90),
          borderColor: isSelected ? Colors.green.shade900 : Colors.blue.shade700,
          borderStrokeWidth: isSelected ? 3 : 1,
        );
      }).toList();
    });
  }

  void _confirmWater() {
    final waterName = _waterNameController.text.trim();
    if (waterName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть назву водойми')),
      );
      return;
    }

    setState(() {
      _selectedWaterName = waterName;
      _isWaterConfirmed = true;
      _fishingPoint = null;
    });
  }

  void _selectFishingPoint(LatLng point) {
    if (!_isWaterConfirmed) return;

    setState(() {
      _fishingPoint = point;
      _selectedTackleSets = [];
    });
  }

  Future<void> _startFishing() async {
    if (_selectedWaterName == null ||
        _fishingPoint == null ||
        _selectedTackleSets.isEmpty) {
      return;
    }

    final selectedWaterPolygons = _polygons
        .where(
          (polygon) =>
              polygon.hitValue?.startsWith('$_selectedWaterId|') ?? false,
        )
        .toList();

    try {
      await ActiveFishingStore.instance.start(
        _selectedWaterName!,
        _fishingPoint!.latitude,
        _fishingPoint!.longitude,
        _selectedTackleSets,
        selectedWaterPolygons,
        zoom: _currentZoom,
      );
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося створити сесію: $exception')),
      );
      return;
    }

    if (!mounted) return;
    final store = ActiveFishingStore.instance;
    final session = store.session;
    if (session == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ActiveFishingScreen(
          session: session,
          tackleSets: store.tackleSets,
          waterPolygons: store.waterPolygons,
        ),
      ),
    );
  }

  Future<void> _chooseTackleSet() async {
    final tackleStore = TackleStore.instance;

    if (tackleStore.items.isEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Мої снасті')),
            body: const ProfileScreen(),
          ),
        ),
      );

      if (!mounted || tackleStore.items.isEmpty) return;
    }

    final selected = await showModalBottomSheet<List<TackleSet>>(
      context: context,
      builder: (context) {
        final selectedIds = <String>{
          ..._selectedTackleSets.map((tackleSet) => tackleSet.id),
        };

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Оберіть комплекти-вудки',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...tackleStore.items.map(
                    (tackleSet) => CheckboxListTile(
                      value: selectedIds.contains(tackleSet.id),
                      secondary: const Icon(Icons.phishing),
                      title: Text(tackleSet.name),
                      subtitle: Text(
                        '${tackleSet.parameters.length} параметрів',
                      ),
                      onChanged: (value) {
                        setSheetState(() {
                          if (value == true) {
                            selectedIds.add(tackleSet.id);
                          } else {
                            selectedIds.remove(tackleSet.id);
                          }
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(
                                    title: const Text('Мої комплекти'),
                                  ),
                                  body: const ProfileScreen(),
                                ),
                              ),
                            );
                            setSheetState(() {});
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Додати ще комплект'),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: selectedIds.isEmpty
                              ? null
                              : () {
                                  Navigator.pop(
                                    context,
                                    tackleStore.items
                                        .where(
                                          (tackleSet) =>
                                              selectedIds.contains(
                                                tackleSet.id,
                                              ),
                                        )
                                        .toList(),
                                  );
                                },
                          child: const Text('Підтвердити комплекти'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (selected != null) {
      setState(() {
        _selectedTackleSets = selected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вибір водойми'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: LatLng(49.8397, 24.0297),
              initialZoom: 8,
              onPositionChanged: (camera, _) {
                _currentZoom = camera.zoom;
              },
              onTap: (tapPosition, point) => _selectFishingPoint(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.fishtracker',
              ),
              if (_watersVisible)
                GestureDetector(
                  onTap: _isWaterConfirmed ? null : _selectWater,
                  child: PolygonLayer<String>(
                    hitNotifier: _hitNotifier,
                    polygons: _polygons,
                  ),
                ),
              if (_fishingPoint != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _fishingPoint!,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_pin,
                        color: Colors.red,
                        size: 42,
                      ),
                    ),
                  ],
                ),
              ExpandableAttributionLayer(
                expandedBuilder: (context) => const Text(
                  '© OpenStreetMap contributors',
                ),
              ),
            ],
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _loadWaterBodies,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.water),
              label: Text(
                _isLoading
                    ? 'Завантаження водойм...'
                    : _watersVisible
                        ? 'Водойми показані'
                        : 'Показати водойми',
              ),
            ),
          ),
          if (_selectedWaterName != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: _waterNameController,
                        enabled: !_isWaterConfirmed,
                        decoration: const InputDecoration(
                          labelText: 'Назва водойми для риболовлі',
                          hintText: 'Введіть назву водойми',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!_isWaterConfirmed)
                        ElevatedButton(
                          onPressed: _confirmWater,
                          child: const Text('Обрати водойму'),
                        )
                      else if (_fishingPoint == null)
                        const Text('Оберіть точку біля водойми на карті')
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Точка вибрана: '
                              '${_fishingPoint!.latitude.toStringAsFixed(5)}, '
                              '${_fishingPoint!.longitude.toStringAsFixed(5)}',
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: _chooseTackleSet,
                              child: Text(
                                _selectedTackleSets.isEmpty
                                    ? 'Додати комплекти-вудки'
                                    : 'Змінити комплекти-вудки',
                              ),
                            ),
                            if (_selectedTackleSets.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Text('Вибрані комплекти:'),
                              ..._selectedTackleSets.map(
                                (tackleSet) => Text('• ${tackleSet.name}'),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _startFishing,
                                  child: const Text('Розпочати риболовлю'),
                                ),
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
