import 'package:material_ui/material_ui.dart';

import '../data/tackle_store.dart';
import '../models/tackle_set.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  final String? username;
  final Future<void> Function()? onLogout;

  const ProfileScreen({super.key, this.username, this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TackleStore _tackleStore = TackleStore.instance;
  String _username = 'рибалко';

  @override
  void initState() {
    super.initState();
    if (widget.username != null && widget.username!.isNotEmpty) {
      _username = widget.username!;
    } else {
      _loadUsername();
    }
  }

  Future<void> _loadUsername() async {
    final username = await ApiService().getUsername();
    if (!mounted || username == null || username.isEmpty) return;
    setState(() => _username = username);
  }

  Future<void> _addTackleSet() async {
    final result = await Navigator.of(context).push<TackleSet>(
      MaterialPageRoute(
        builder: (_) => const TackleSetEditorScreen(),
      ),
    );

    if (result == null) return;
    try {
      await _tackleStore.add(
        name: result.name,
        parameters: result.parameters,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Комплект збережено')),
      );
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _editTackleSet(int index) async {
    final result = await Navigator.of(context).push<TackleSet>(
      MaterialPageRoute(
        builder: (_) => TackleSetEditorScreen(
          initialTackleSet: _tackleStore.items[index],
        ),
      ),
    );

    if (result == null) return;
    try {
      await _tackleStore.update(result);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Комплект збережено')),
      );
    } catch (exception) {
      _showError(exception);
    }
  }

  Future<void> _deleteTackleSet(int index) async {
    final tackleSet = _tackleStore.items[index];
    try {
      await _tackleStore.remove(tackleSet.id);
    } catch (exception) {
      _showError(exception);
    }
  }

  void _showError(Object exception) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(exception.toString())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tackleStore,
      builder: (context, _) {
        final tackleSets = _tackleStore.items;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Профіль: $_username',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            if (_tackleStore.error != null) ...[
              Text(
                'Помилка збереження: ${_tackleStore.error}',
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: _addTackleSet,
              icon: const Icon(Icons.add),
              label: const Text('Додати комплект снастей'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Мої комплекти',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_tackleStore.loading && tackleSets.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (tackleSets.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Комплектів снастей ще немає'),
                ),
              )
            else
              ...tackleSets.asMap().entries.map(
                (entry) => _TackleSetCard(
                  tackleSet: entry.value,
                  onEdit: () => _editTackleSet(entry.key),
                  onDelete: () => _deleteTackleSet(entry.key),
                ),
              ),
            if (widget.onLogout != null) ...[
              const SizedBox(height: 24),
              const Divider(),
              OutlinedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Вийти'),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TackleSetCard extends StatefulWidget {
  final TackleSet tackleSet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TackleSetCard({
    required this.tackleSet,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_TackleSetCard> createState() => _TackleSetCardState();
}

class _TackleSetCardState extends State<_TackleSetCard> {
  bool _expanded = false;

  Map<String, List<String>> _groupedParameters() {
    final grouped = <String, List<String>>{};
    for (final parameter in widget.tackleSet.parameters) {
      final name = parameter.name.trim();
      if (name.isEmpty) continue;
      grouped.putIfAbsent(name, () => []).add(parameter.value.trim());
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupedParameters();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  tooltip: _expanded
                      ? 'Згорнути параметри'
                      : 'Показати параметри',
                  icon: AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down),
                  ),
                ),
                Expanded(
                  child: Text(
                    widget.tackleSet.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: widget.onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            if (_expanded) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (grouped.isEmpty)
                      const Text(
                        'Параметрів немає',
                        style: TextStyle(color: Colors.white54),
                      )
                    else
                      ...grouped.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${entry.key}: '
                            '${entry.value.where((value) => value.isNotEmpty).join(', ')}',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

const Color _rowColor = Color(0xFF242424);

class TackleSetEditorScreen extends StatefulWidget {
  final TackleSet? initialTackleSet;

  const TackleSetEditorScreen({
    super.key,
    this.initialTackleSet,
  });

  @override
  State<TackleSetEditorScreen> createState() => _TackleSetEditorScreenState();
}

class _TackleSetEditorScreenState extends State<TackleSetEditorScreen> {
  late final TextEditingController _nameController;
  final List<_ParameterGroupControllers> _parameters = [];

  @override
  void initState() {
    super.initState();
    final tackleSet = widget.initialTackleSet;
    _nameController = TextEditingController(text: tackleSet?.name ?? '');

    final grouped = <String, List<String>>{};
    for (final parameter in tackleSet?.parameters ?? <TackleParameter>[]) {
      final name = parameter.name.trim();
      if (name.isEmpty) continue;
      grouped.putIfAbsent(name, () => []).add(parameter.value);
    }
    for (final entry in grouped.entries) {
      _parameters.add(
        _ParameterGroupControllers(
          name: entry.key,
          values: entry.value.isEmpty ? [''] : entry.value,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final parameter in _parameters) {
      parameter.dispose();
    }
    super.dispose();
  }

  void _addParameter() {
    setState(() {
      _parameters.add(_ParameterGroupControllers());
    });
  }

  void _removeParameter(int index) {
    final parameter = _parameters.removeAt(index);
    parameter.dispose();
    setState(() {});
  }

  void _addValue(int index) {
    setState(() {
      _parameters[index].values.add(TextEditingController());
    });
  }

  void _removeValue(int parameterIndex, int valueIndex) {
    final values = _parameters[parameterIndex].values;
    final value = values.removeAt(valueIndex);
    value.dispose();
    setState(() {});
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введіть назву комплекту')),
      );
      return;
    }

    final parameters = <TackleParameter>[];
    for (final parameter in _parameters) {
      final parameterName = parameter.name.text.trim();
      if (parameterName.isEmpty) continue;
      final values = parameter.values
          .map((controller) => controller.text.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
      if (values.isEmpty) {
        parameters.add(
          TackleParameter(name: parameterName, value: ''),
        );
      } else {
        for (final value in values) {
          parameters.add(
            TackleParameter(name: parameterName, value: value),
          );
        }
      }
    }

    Navigator.of(context).pop(
      TackleSet(
        id: widget.initialTackleSet?.id ?? '',
        name: name,
        parameters: parameters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialTackleSet == null
              ? 'Новий комплект'
              : 'Редагувати комплект',
        ),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Назва комплекту-вудки',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Параметри комплекту',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (_parameters.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Параметрів ще немає.',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ..._parameters.asMap().entries.map(
            (entry) => _ParameterGroupCard(
              key: ObjectKey(entry.value),
              controllers: entry.value,
              onRemove: () => _removeParameter(entry.key),
              onAddValue: () => _addValue(entry.key),
              onRemoveValue: (valueIndex) =>
                  _removeValue(entry.key, valueIndex),
            ),
          ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _addParameter,
            icon: const Icon(Icons.add),
            label: const Text('Додати параметр'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              child: const Text('Зберегти комплект'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParameterGroupCard extends StatefulWidget {
  final _ParameterGroupControllers controllers;
  final VoidCallback onRemove;
  final VoidCallback onAddValue;
  final ValueChanged<int> onRemoveValue;

  const _ParameterGroupCard({
    super.key,
    required this.controllers,
    required this.onRemove,
    required this.onAddValue,
    required this.onRemoveValue,
  });

  @override
  State<_ParameterGroupCard> createState() => _ParameterGroupCardState();
}

class _ParameterGroupCardState extends State<_ParameterGroupCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.controllers.name.text.trim().isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final controllers = widget.controllers;
    final parameterName = controllers.name.text.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _rowColor,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: _expanded
            ? Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 6, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controllers.name,
                            decoration: const InputDecoration(
                              labelText: 'Назва',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _expanded = false),
                          tooltip: 'Згорнути параметр',
                          icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        ),
                        IconButton(
                          onPressed: widget.onRemove,
                          tooltip: 'Видалити параметр',
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    ...controllers.values.asMap().entries.map(
                      (entry) => Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: entry.value,
                              decoration: const InputDecoration(
                                labelText: 'Значення',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => widget.onRemoveValue(entry.key),
                            tooltip: 'Видалити значення',
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: widget.onAddValue,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Додати значення'),
                      ),
                    ),
                  ],
                ),
              )
            : InkWell(
                onTap: () => setState(() => _expanded = true),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          parameterName.isEmpty
                              ? 'Новий параметр'
                              : parameterName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _ParameterGroupControllers {
  final TextEditingController name;
  final List<TextEditingController> values;

  _ParameterGroupControllers({
    String name = '',
    List<String> values = const [''],
  })  : name = TextEditingController(text: name),
        values = values
            .map((value) => TextEditingController(text: value))
            .toList();

  void dispose() {
    name.dispose();
    for (final value in values) {
      value.dispose();
    }
  }
}
