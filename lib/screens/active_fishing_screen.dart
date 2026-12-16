import 'package:material_ui/material_ui.dart';

import '../models/active_fishing_session.dart';
import '../models/tackle_set.dart';

class ActiveFishingScreen extends StatelessWidget {
  final ActiveFishingSession session;
  final List<TackleSet> tackleSets;
  final bool showScaffold;

  const ActiveFishingScreen({
    super.key,
    required this.session,
    required this.tackleSets,
    this.showScaffold = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = ListView(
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
            (tackleSet) => Card(
              child: ListTile(
                leading: const Icon(Icons.phishing),
                title: Text(tackleSet.name),
                subtitle: const Text('Не закинута'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {},
            child: const Text('Закинути комплект'),
          ),
          OutlinedButton(
            onPressed: () {},
            child: const Text('Завершити риболовлю'),
          ),
        ],
      );

    if (!showScaffold) return content;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Активна риболовля'),
      ),
      body: content,
    );
  }
}
