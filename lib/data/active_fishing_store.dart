import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/active_fishing_session.dart';
import '../models/catch_record.dart';
import '../models/fishing_session_record.dart';
import '../models/neighbor_note.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';
import '../services/fishing_api.dart';
import 'tackle_store.dart';

class ActiveFishingStore extends ChangeNotifier {
  ActiveFishingStore._() {
    TackleStore.instance.addListener(_syncTackleSetsFromTackleStore);
  }

  static final ActiveFishingStore instance = ActiveFishingStore._();

  final FishingApi _api = FishingApi.instance;

  ActiveFishingSession? session;
  List<TackleSet> tackleSets = [];
  List<Polygon<String>> waterPolygons = [];
  final List<TackleCast> casts = [];
  final List<CatchRecord> catches = [];
  final List<NeighborNote> neighborNotes = [];
  final List<FishingSessionRecord> finishedSessions = [];

  Map<String, String> _sessionTackleIds = {};

  bool loading = false;
  String? error;

  bool get hasActiveFishing => session?.isActive ?? false;

  void _syncTackleSetsFromTackleStore() {
    if (tackleSets.isEmpty) return;
    final byId = {
      for (final item in TackleStore.instance.items) item.id: item,
    };
    var changed = false;
    final updated = tackleSets.map((item) {
      final fresh = byId[item.id];
      if (fresh != null && !identical(fresh, item)) {
        changed = true;
        return fresh;
      }
      return item;
    }).toList(growable: false);
    if (!changed) return;
    tackleSets = updated;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final records = await _api.fetchSessions();

      finishedSessions
        ..clear()
        ..addAll(records.where((record) => !record.session.isActive));

      FishingSessionRecord? active;
      for (final record in records) {
        if (record.session.isActive) {
          active = record;
          break;
        }
      }

      if (active == null) {
        _resetActive();
      } else {
        session = active.session;
        tackleSets = List.unmodifiable(active.tackleSets);
        waterPolygons = List.unmodifiable(active.waterPolygons);
        casts
          ..clear()
          ..addAll(active.casts);
        catches
          ..clear()
          ..addAll(active.catches);
        neighborNotes
          ..clear()
          ..addAll(active.neighborNotes);
        _sessionTackleIds = Map.of(active.sessionTackleIds);
      }
      error = null;
    } catch (exception) {
      error = exception.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> start(
    String waterName,
    double latitude,
    double longitude,
    List<TackleSet> selectedTackleSets,
    List<Polygon<String>> selectedWaterPolygons, {
    double zoom = 18,
  }) async {
    try {
      final created = await _api.createSession(
        waterName: waterName,
        latitude: latitude,
        longitude: longitude,
        mapZoom: zoom,
        startedAt: DateTime.now(),
        waterPolygons: selectedWaterPolygons,
        tackleSetIds: selectedTackleSets
            .map((tackleSet) => tackleSet.id)
            .toList(),
      );

      session = created.session;
      tackleSets = List.unmodifiable(selectedTackleSets);
      waterPolygons = List.unmodifiable(selectedWaterPolygons);
      _sessionTackleIds = created.sessionTackleIds;
      casts.clear();
      catches.clear();
      neighborNotes.clear();
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addCast(TackleCast cast) async {
    final currentSession = session;
    final sessionTackleId = _sessionTackleIds[cast.tackleSetId];
    if (currentSession == null || sessionTackleId == null) {
      throw Exception('Немає активної сесії для цього комплекту');
    }

    try {
      final id = await _api.createCast(
        sessionTackleId: sessionTackleId,
        directionHour: cast.directionHour,
        latitude: cast.latitude,
        longitude: cast.longitude,
        castAt: cast.castAt,
        parameterSnapshot: cast.parameterSnapshot,
      );
      casts.add(
        TackleCast(
          id: id,
          tackleSetId: cast.tackleSetId,
          directionHour: cast.directionHour,
          latitude: cast.latitude,
          longitude: cast.longitude,
          castAt: cast.castAt,
          parameterSnapshot: cast.parameterSnapshot,
        ),
      );
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addCatch(CatchRecord catchRecord) async {
    final sessionTackleId = _sessionTackleIds[catchRecord.tackleSetId];
    if (sessionTackleId == null) {
      throw Exception('Немає активної сесії для цього комплекту');
    }

    try {
      final id = await _api.createCatch(
        sessionTackleId: sessionTackleId,
        tackleCastId: catchRecord.tackleCastId,
        caughtAt: catchRecord.caughtAt,
        fishName: catchRecord.fishName,
        weightKg: catchRecord.weightKg,
        note: catchRecord.note,
        fishEscaped: catchRecord.fishEscaped,
      );
      catches.add(
        CatchRecord(
          id: id,
          tackleSetId: catchRecord.tackleSetId,
          tackleCastId: catchRecord.tackleCastId,
          caughtAt: catchRecord.caughtAt,
          fishName: catchRecord.fishName,
          weightKg: catchRecord.weightKg,
          note: catchRecord.note,
          fishEscaped: catchRecord.fishEscaped,
        ),
      );
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addNeighborNote(NeighborNote note) async {
    final currentSession = session;
    if (currentSession == null) {
      throw Exception('Немає активної сесії');
    }

    try {
      final saved = await _api.createNeighborNote(
        sessionId: currentSession.id,
        neighborName: note.neighborName,
        note: note.text,
        latitude: note.latitude,
        longitude: note.longitude,
      );
      neighborNotes.add(saved);
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateNeighborNote(NeighborNote note) async {
    try {
      final saved = await _api.updateNeighborNote(note);
      final index = neighborNotes.indexWhere((item) => item.id == saved.id);
      if (index != -1) {
        neighborNotes[index] = saved;
      }
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeNeighborNote(String id) async {
    try {
      await _api.deleteNeighborNote(id);
      neighborNotes.removeWhere((item) => item.id == id);
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addTackleSet(TackleSet tackleSet) async {
    final currentSession = session;
    if (currentSession == null) {
      throw Exception('Немає активної сесії');
    }
    if (tackleSets.any((item) => item.id == tackleSet.id)) return;

    try {
      await _api.addSessionTackle(
        sessionId: currentSession.id,
        tackleSetId: tackleSet.id,
      );
      tackleSets = [...tackleSets, tackleSet];
      if (!currentSession.tackleSetIds.contains(tackleSet.id)) {
        currentSession.tackleSetIds.add(tackleSet.id);
      }
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateTackleSet(TackleSet tackleSet) async {
    try {
      final updated = await TackleStore.instance.update(tackleSet);
      tackleSets = tackleSets
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> finish() async {
    final currentSession = session;
    if (currentSession == null) return;

    try {
      final endedAt = DateTime.now();
      await _api.finishSession(
        sessionId: currentSession.id,
        endedAt: endedAt,
      );
      currentSession.endedAt = endedAt;
      finishedSessions.insert(
        0,
        FishingSessionRecord(
          session: currentSession,
          tackleSets: List.unmodifiable(tackleSets),
          waterPolygons: List.unmodifiable(waterPolygons),
          casts: List.unmodifiable(casts),
          catches: List.unmodifiable(catches),
          neighborNotes: List.unmodifiable(neighborNotes),
          sessionTackleIds: Map.unmodifiable(_sessionTackleIds),
        ),
      );
      _resetActive();
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteSession(String id) async {
    try {
      await _api.deleteSession(id);
      if (session?.id == id) {
        _resetActive();
      }
      finishedSessions.removeWhere((record) => record.session.id == id);
      error = null;
      notifyListeners();
    } catch (exception) {
      error = exception.toString();
      notifyListeners();
      rethrow;
    }
  }

  void clear() {
    _resetActive();
    finishedSessions.clear();
    error = null;
    loading = false;
    notifyListeners();
  }

  void _resetActive() {
    session = null;
    tackleSets = [];
    waterPolygons = [];
    casts.clear();
    catches.clear();
    neighborNotes.clear();
    _sessionTackleIds = {};
  }
}
