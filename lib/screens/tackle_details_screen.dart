import 'package:material_ui/material_ui.dart';

import '../data/active_fishing_store.dart';
import '../models/catch_record.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';
import 'profile_screen.dart';

class TackleDetailsScreen extends StatefulWidget {
  final TackleSet tackleSet;
  final List<TackleCast> casts;
  final List<CatchRecord> catches;

  const TackleDetailsScreen({super.key, required this.tackleSet, required this.casts, required this.catches});

  @override
  State<TackleDetailsScreen> createState() => _TackleDetailsScreenState();
}

class _TackleDetailsScreenState extends State<TackleDetailsScreen> {
  late TackleSet _tackleSet;

  @override
  void initState() {
    super.initState();
    _tackleSet = widget.tackleSet;
  }

  Future<void> _editTackleSet() async {
    final result = await Navigator.of(context).push<TackleSet>(
      MaterialPageRoute(
        builder: (_) => TackleSetEditorScreen(initialTackleSet: _tackleSet),
      ),
    );
    if (result == null) return;
    try {
      await ActiveFishingStore.instance.updateTackleSet(result);
      if (mounted) setState(() => _tackleSet = result);
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося зберегти комплект: $exception')),
      );
    }
  }

  String _time(DateTime value) => '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  List<Widget> _parameterWidgets(List<TackleParameter> parameters) {
    final grouped = <String, List<String>>{};
    for (final parameter in parameters) {
      final name = parameter.name.trim();
      if (name.isEmpty) continue;
      grouped.putIfAbsent(name, () => []).add(parameter.value.trim());
    }
    return grouped.entries
        .map(
          (entry) => ListTile(
            dense: true,
            title: Text(entry.key),
            trailing: Text(
              entry.value.where((value) => value.isNotEmpty).join(', '),
            ),
          ),
        )
        .toList();
  }

  List<Widget> _catchWidgetsForCast(TackleCast cast) {
    final items = widget.catches
        .where((item) => item.tackleCastId == cast.id)
        .toList();
    if (items.isEmpty) {
      return [const ListTile(dense: true, title: Text('Уловів під час цього закиду немає'))];
    }

    return items
        .map(
          (item) => ListTile(
            dense: true,
            leading: Icon(item.fishEscaped ? Icons.waves : Icons.set_meal_outlined),
            title: Text(item.fishEscaped ? 'Зійшла риба' : (item.fishName ?? 'Улов')),
            subtitle: Text(
              '${_time(item.caughtAt)}'
              '${item.weightKg == null ? '' : ' · ${item.weightKg} кг'}'
              '${item.note.isEmpty ? '' : '\n${item.note}'}',
            ),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tackleSet.name),
        actions: [
          IconButton(onPressed: _editTackleSet, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Параметри комплекту', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._parameterWidgets(_tackleSet.parameters),
          const SizedBox(height: 20),
          const Text('Історія закидів', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (widget.casts.isEmpty) const Text('Закидів ще немає'),
          ...widget.casts.map(
            (cast) => ExpansionTile(
              leading: const Icon(Icons.near_me_outlined),
              title: Text('${_time(cast.castAt)} – ${cast.directionHour} год.'),
              subtitle: const Text('Закид комплекту'),
              children: [
                if (cast.parameterSnapshot.isEmpty)
                  const ListTile(title: Text('Параметрів не було'))
                else
                  ..._parameterWidgets(cast.parameterSnapshot),
                const Divider(),
                const ListTile(
                  dense: true,
                  title: Text(
                    'Улови під час цього закиду',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ..._catchWidgetsForCast(cast),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Улови', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (widget.catches.isEmpty) const Text('Уловів ще немає'),
          ...widget.catches.map((item) {
            TackleCast? cast;
            for (final candidate in widget.casts) {
              if (candidate.id == item.tackleCastId) {
                cast = candidate;
                break;
              }
            }
            final castLabel = cast == null ? '' : ' · ${cast.directionHour} год.';
            return Card(
              child: ListTile(
                leading: Icon(item.fishEscaped ? Icons.waves : Icons.set_meal_outlined),
                title: Text(item.fishEscaped ? 'Зійшла риба' : (item.fishName ?? 'Улов')),
                subtitle: Text(
                  '${_time(item.caughtAt)}$castLabel'
                  '${item.weightKg == null ? '' : ' · ${item.weightKg} кг'}'
                  '${item.note.isEmpty ? '' : '\n${item.note}'}',
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
