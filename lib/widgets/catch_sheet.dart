import 'package:material_ui/material_ui.dart';

import '../models/catch_record.dart';
import '../models/tackle_set.dart';

class CatchSheet extends StatefulWidget {
  final TackleSet tackleSet;
  final String tackleCastId;
  final Future<void> Function(CatchRecord) onConfirmed;

  const CatchSheet({
    super.key,
    required this.tackleSet,
    required this.tackleCastId,
    required this.onConfirmed,
  });

  @override
  State<CatchSheet> createState() => _CatchSheetState();
}

class _CatchSheetState extends State<CatchSheet> {
  final _fishController = TextEditingController();
  final _weightController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _fishController.dispose();
    _weightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save(CatchRecord record) async {
    setState(() => _isSaving = true);
    try {
      await widget.onConfirmed(record);
      if (mounted) Navigator.of(context).pop();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося зберегти улов: $exception')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirm() async {
    final fishName = _fishController.text.trim();
    if (fishName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть вид риби')),
      );
      return;
    }

    final weight = double.tryParse(
      _weightController.text.trim().replaceAll(',', '.'),
    );

    await _save(
      CatchRecord(
        id: DateTime.now().toIso8601String(),
        tackleSetId: widget.tackleSet.id,
        tackleCastId: widget.tackleCastId,
        caughtAt: DateTime.now(),
        fishName: fishName,
        weightKg: weight,
        note: _noteController.text.trim(),
      ),
    );
  }

  Future<void> _fishEscaped() async {
    await _save(
      CatchRecord(
        id: DateTime.now().toIso8601String(),
        tackleSetId: widget.tackleSet.id,
        tackleCastId: widget.tackleCastId,
        caughtAt: DateTime.now(),
        note: _noteController.text.trim(),
        fishEscaped: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text('Клюнуло — ${widget.tackleSet.name}',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(controller: _fishController, decoration: const InputDecoration(labelText: 'Вид риби', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Вага, кг', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(controller: _noteController, maxLines: 3, decoration: const InputDecoration(labelText: 'Нотатка', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isSaving ? null : _confirm,
            child: Text(_isSaving ? 'Збереження...' : 'Підтвердити клювання'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _isSaving ? null : _fishEscaped,
            child: const Text('Зійшла риба'),
          ),
        ],
      ),
    );
  }
}
