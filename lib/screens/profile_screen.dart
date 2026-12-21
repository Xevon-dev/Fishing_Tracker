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

class _TackleSetCard extends StatelessWidget {
  final TackleSet tackleSet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TackleSetCard({
    required this.tackleSet,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tackleSet.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const Divider(),
            ...tackleSet.parameters.map(
              (parameter) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${parameter.name}: ${parameter.value}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
  final List<_ParameterControllers> _parameters = [];

  @override
  void initState() {
    super.initState();
    final tackleSet = widget.initialTackleSet;
    _nameController = TextEditingController(text: tackleSet?.name ?? '');

    for (final parameter in tackleSet?.parameters ?? <TackleParameter>[]) {
      _parameters.add(
        _ParameterControllers(
          name: parameter.name,
          value: parameter.value,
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
      _parameters.add(_ParameterControllers());
    });
  }

  void _removeParameter(int index) {
    final parameter = _parameters.removeAt(index);
    parameter.dispose();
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

    final parameters = _parameters
        .map(
          (parameter) => TackleParameter(
            name: parameter.name.text.trim(),
            value: parameter.value.text.trim(),
          ),
        )
        .where((parameter) => parameter.name.isNotEmpty)
        .toList();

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
            decoration: const InputDecoration(
              labelText: 'Назва комплекту-вудки',
              hintText: 'Наприклад, Карпова вудка №1',
              border: OutlineInputBorder(),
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
          ..._parameters.asMap().entries.map(
                (entry) => _ParameterFields(
                  controllers: entry.value,
                  onRemove: () => _removeParameter(entry.key),
                ),
              ),
          OutlinedButton.icon(
            onPressed: _addParameter,
            icon: const Icon(Icons.add),
            label: const Text('Додати параметр'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _save,
            child: const Text('Зберегти комплект'),
          ),
        ],
      ),
    );
  }
}

class _ParameterControllers {
  final TextEditingController name;
  final TextEditingController value;

  _ParameterControllers({String name = '', String value = ''})
      : name = TextEditingController(text: name),
        value = TextEditingController(text: value);

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

class _ParameterFields extends StatelessWidget {
  final _ParameterControllers controllers;
  final VoidCallback onRemove;

  const _ParameterFields({
    required this.controllers,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: controllers.name,
              decoration: const InputDecoration(
                labelText: 'Назва',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controllers.value,
              decoration: const InputDecoration(
                labelText: 'Значення',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
    );
  }
}
