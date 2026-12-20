import 'package:material_ui/material_ui.dart';

import '../models/fishing_session_record.dart';

class FishingSessionDetailsScreen extends StatelessWidget {
  final FishingSessionRecord record;

  const FishingSessionDetailsScreen({
    super.key,
    required this.record,
  });

  String _time(DateTime value) {
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final session = record.session;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Деталі риболовлі'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Редагувати',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            session.waterName,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Початок: ${_time(session.startedAt)}'),
          if (session.endedAt != null)
            Text('Завершення: ${_time(session.endedAt!)}'),
          const SizedBox(height: 24),
          const Text(
            'Комплекти-вудки',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          ...record.tackleSets.map(
            (tackleSet) => ListTile(
              leading: const Icon(Icons.phishing),
              title: Text(tackleSet.name),
              subtitle: Text(
                '${record.casts.where((cast) => cast.tackleSetId == tackleSet.id).length} закидів · '
                '${record.catches.where((item) => item.tackleSetId == tackleSet.id).length} уловів',
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Загальна історія уловів',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          if (record.catches.isEmpty)
            const Text('Уловів немає')
          else
            ...record.catches.map(
              (item) => ListTile(
                leading: Icon(
                  item.fishEscaped ? Icons.waves : Icons.set_meal_outlined,
                ),
                title: Text(
                  item.fishEscaped
                      ? 'Зійшла риба'
                      : (item.fishName ?? 'Улов'),
                ),
                subtitle: Text(_time(item.caughtAt)),
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Нотатки про сусідів',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          if (record.neighborNotes.isEmpty)
            const Text('Нотаток немає')
          else
            ...record.neighborNotes.map(
              (note) => ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(note.neighborName),
                subtitle: Text(note.text.isEmpty ? 'Без нотатки' : note.text),
              ),
            ),
        ],
      ),
    );
  }
}
