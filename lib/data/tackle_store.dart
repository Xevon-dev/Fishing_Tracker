import '../models/tackle_set.dart';
import 'package:flutter/foundation.dart';

class TackleStore extends ChangeNotifier {
  TackleStore._();

  static final TackleStore instance = TackleStore._();

  final List<TackleSet> _items = [];

  List<TackleSet> get items => List.unmodifiable(_items);

  void add(TackleSet tackleSet) {
    _items.add(tackleSet);
    notifyListeners();
  }

  void update(int index, TackleSet tackleSet) {
    _items[index] = tackleSet;
    notifyListeners();
  }

  void removeAt(int index) {
    _items.removeAt(index);
    notifyListeners();
  }
}
