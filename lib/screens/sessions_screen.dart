import 'package:material_ui/material_ui.dart';

import '../data/active_fishing_store.dart';
import 'active_fishing_screen.dart';

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ActiveFishingStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final sessions = store.finishedSessions;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Мої сесії',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (sessions.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Завершених риболовель ще немає'),
                ),
              )
            else
              ...sessions.map(
                (record) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(record.session.waterName),
                    subtitle: Text(
                      '${record.tackleSets.length} комплектів · '
                      '${record.catches.length} уловів',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ActiveFishingScreen(
                          session: record.session,
                          tackleSets: record.tackleSets,
                          waterPolygons: record.waterPolygons,
                          historicalRecord: record,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
