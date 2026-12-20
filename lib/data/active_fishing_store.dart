import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/active_fishing_session.dart';
import '../models/fishing_session_record.dart';
import '../models/catch_record.dart';
import '../models/neighbor_note.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';

class ActiveFishingStore extends ChangeNotifier {
  ActiveFishingStore._();

  static final ActiveFishingStore instance = ActiveFishingStore._();

  ActiveFishingSession? session;
  List<TackleSet> tackleSets = [];
  List<Polygon<String>> waterPolygons = [];
  final List<TackleCast> casts = [];
  final List<CatchRecord> catches = [];
  final List<NeighborNote> neighborNotes = [];
  final List<FishingSessionRecord> finishedSessions = [];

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
    catches.clear();
    neighborNotes.clear();
    notifyListeners();
  }

  void addCast(TackleCast cast) {
    casts.add(cast);
    notifyListeners();
  }

  void addCatch(CatchRecord catchRecord) {
    catches.add(catchRecord);
    notifyListeners();
  }

  void addNeighborNote(NeighborNote note) {
    neighborNotes.add(note);
    notifyListeners();
  }

  void updateNeighborNote(NeighborNote note) {
    final index = neighborNotes.indexWhere((item) => item.id == note.id);
    if (index == -1) return;
    neighborNotes[index] = note;
    notifyListeners();
  }

  void removeNeighborNote(String id) {
    neighborNotes.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void addTackleSet(TackleSet tackleSet) {
    if (tackleSets.any((item) => item.id == tackleSet.id)) return;
    tackleSets = [...tackleSets, tackleSet];
    session?.tackleSetIds.add(tackleSet.id);
    notifyListeners();
  }

  void updateTackleSet(TackleSet tackleSet) {
    tackleSets = tackleSets
        .map((item) => item.id == tackleSet.id ? tackleSet : item)
        .toList(growable: false);
    notifyListeners();
  }

  void finish() {
    final currentSession = session;
    if (currentSession == null) return;

    currentSession.endedAt = DateTime.now();
    finishedSessions.insert(
      0,
      FishingSessionRecord(
        session: currentSession,
        tackleSets: List.unmodifiable(tackleSets),
        waterPolygons: List.unmodifiable(waterPolygons),
        casts: List.unmodifiable(casts),
        catches: List.unmodifiable(catches),
        neighborNotes: List.unmodifiable(neighborNotes),
      ),
    );
    session = null;
    notifyListeners();
  }
}
