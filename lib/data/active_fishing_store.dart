import 'package:flutter/foundation.dart';

import '../models/active_fishing_session.dart';
import '../models/tackle_set.dart';

class ActiveFishingStore extends ChangeNotifier {
  ActiveFishingStore._();

  static final ActiveFishingStore instance = ActiveFishingStore._();

  ActiveFishingSession? session;
  List<TackleSet> tackleSets = [];

  bool get hasActiveFishing => session?.isActive ?? false;

  void start(
    ActiveFishingSession newSession,
    List<TackleSet> selectedTackleSets,
  ) {
    session = newSession;
    tackleSets = List.unmodifiable(selectedTackleSets);
    notifyListeners();
  }

  void finish() {
    session?.endedAt = DateTime.now();
    notifyListeners();
  }
}
