import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вибір водойми'),
      ),
      body: FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(49.8397, 24.0297),
          initialZoom: 8,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.fishtracker',
          ),
          ExpandableAttributionLayer(
            expandedBuilder: (context) => const Text(
              '© OpenStreetMap contributors',
            ),
          ),
        ],
      ),
    );
  }
}
