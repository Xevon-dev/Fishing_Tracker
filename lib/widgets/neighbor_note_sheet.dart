import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

import '../models/neighbor_note.dart';

class NeighborNoteSheet extends StatefulWidget {
  final LatLng neighborPoint;
  final ValueChanged<NeighborNote> onSaved;

  const NeighborNoteSheet({
    super.key,
    required this.neighborPoint,
    required this.onSaved,
  });

  @override
  State<NeighborNoteSheet> createState() => _NeighborNoteSheetState();
}

class _NeighborNoteSheetState extends State<NeighborNoteSheet> {
  final _textController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final text = _textController.text.trim();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть назву сусіда')),
      );
      return;
    }
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть текст нотатки')),
      );
      return;
    }

    widget.onSaved(
      NeighborNote(
        id: DateTime.now().toIso8601String(),
        neighborName: name,
        text: text,
        latitude: widget.neighborPoint.latitude,
        longitude: widget.neighborPoint.longitude,
        createdAt: DateTime.now(),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        shrinkWrap: true,
        children: [
          Text(
            'Нотатка для сусідів',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Text(
            'Точка сусіда: ${widget.neighborPoint.latitude.toStringAsFixed(5)}, '
            '${widget.neighborPoint.longitude.toStringAsFixed(5)}',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Назва сусіда',
              hintText: 'Наприклад, Сусід зліва',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Нотатка',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _save,
            child: const Text('Зберегти нотатку'),
          ),
        ],
      ),
    );
  }
}
