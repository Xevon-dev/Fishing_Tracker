import 'package:flutter/foundation.dart';

import '../models/tackle_set.dart';
import '../services/fishing_api.dart';

class TackleStore extends ChangeNotifier {
  TackleStore._();

  static final TackleStore instance = TackleStore._();

  final FishingApi _api = FishingApi.instance;

  List<TackleSet> _items = [];
  bool loading = false;
  String? error;

  List<TackleSet> get items => List.unmodifiable(_items);

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      _items = await _api.fetchTackleSets();
      error = null;
    } catch (exception) {
      error = exception.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<TackleSet> add({
    required String name,
    required List<TackleParameter> parameters,
  }) async {
    try {
      final created = await _api.createTackleSet(
        name: name,
        parameters: parameters,
      );
      _items = [..._items, created];
      error = null;
      notifyListeners();
      return created;
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<TackleSet> update(TackleSet tackleSet) async {
    try {
      final updated = await _api.updateTackleSet(tackleSet);
      _items = _items
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      error = null;
      notifyListeners();
      return updated;
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> remove(String id) async {
    try {
      await _api.deleteTackleSet(id);
      _items = _items.where((item) => item.id != id).toList();
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  void clear() {
    _items = [];
    error = null;
    loading = false;
    notifyListeners();
  }
}
