import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/active_fishing_session.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';

class ActiveFishingStore extends ChangeNotifier {
  ActiveFishingStore._();

  static final ActiveFishingStore instance = ActiveFishingStore._();

  ActiveFishingSession? session;
  List<TackleSet> tackleSets = [];
  List<Polygon<String>> waterPolygons = [];
  final List<TackleCast> casts = [];

  bool get hasActiveFishing => session?.isActive ?? false;

  void start(
    ActiveFishingSession newSession,
    List<TackleSet> selectedTackleSets,
    List<Polygon<String>> selectedWaterPolygons,
  ) {
    session = newSession;
    tackleSets = List.unmodifiable(selectedTackleSets);
    waterPolygons = List.unmodifiable(selectedWaterPolygons);
    casts.clear();
    notifyListeners();
  }

  void addCast(TackleCast cast) {
    casts.add(cast);
    notifyListeners();
  }

  void finish() {
    session?.endedAt = DateTime.now();
    notifyListeners();
  }
}
