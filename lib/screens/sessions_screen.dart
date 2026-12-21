import 'package:material_ui/material_ui.dart';

import '../data/active_fishing_store.dart';
import '../models/fishing_session_record.dart';
import 'active_fishing_screen.dart';

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    FishingSessionRecord record,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Видалити сесію?'),
        content: Text(
          'Сесія «${record.session.waterName}» та всі її закиди, улови й нотатки буде видалено без можливості відновлення.',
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
      await ActiveFishingStore.instance.deleteSession(record.session.id);
    } catch (exception) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося видалити сесію: $exception')),
      );
    }
  }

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
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Видалити сесію',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _confirmDelete(context, record),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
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
