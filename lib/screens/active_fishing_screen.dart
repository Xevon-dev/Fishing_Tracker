import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/active_fishing_store.dart';
import '../models/active_fishing_session.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';
import '../widgets/cast_tackle_sheet.dart';

class ActiveFishingScreen extends StatelessWidget {
  final ActiveFishingSession session;
  final List<TackleSet> tackleSets;
  final List<Polygon<String>> waterPolygons;
  final bool showScaffold;

  const ActiveFishingScreen({
    super.key,
    required this.session,
    required this.tackleSets,
    this.waterPolygons = const [],
    this.showScaffold = true,
  });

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
          Text(
            'Точка: ${session.latitude.toStringAsFixed(5)}, '
            '${session.longitude.toStringAsFixed(5)}',
          ),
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
            'Комплекти-вудки',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...tackleSets.map(
            (tackleSet) {
              final casts = ActiveFishingStore.instance.casts
                  .where((item) => item.tackleSetId == tackleSet.id)
                  .toList();
              final TackleCast? cast = casts.isEmpty ? null : casts.first;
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
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _openCastSheet(context, tackleSet),
                          icon: const Icon(Icons.near_me_outlined),
                          label: const Text('Закинути цей комплект'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () {},
            child: const Text('Завершити риболовлю'),
          ),
        ],
      ),
    );

    if (!showScaffold) return content;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Активна риболовля'),
      ),
      body: content,
    );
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

  Future<void> _openPointPreview(BuildContext context) async {
    final greenPolygons = waterPolygons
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
      builder: (context) => FractionallySizedBox(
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
                  initialZoom: 15,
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
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 40,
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
            ),
          ],
        ),
      ),
    );
  }
}
