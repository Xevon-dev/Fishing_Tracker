import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/active_fishing_session.dart';
import '../models/catch_record.dart';
import '../models/fishing_session_record.dart';
import '../models/neighbor_note.dart';
import '../models/tackle_cast.dart';
import '../models/tackle_set.dart';
import 'api_service.dart';

class CreatedFishingSession {
  final ActiveFishingSession session;
  final Map<String, String> sessionTackleIds;

  const CreatedFishingSession({
    required this.session,
    required this.sessionTackleIds,
  });
}

class FishingApi {
  FishingApi._();

  static final FishingApi instance = FishingApi._();

  final ApiService _api = ApiService();

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  DateTime _toDate(dynamic value) {
    return DateTime.parse(value as String).toLocal();
  }

  String _toId(dynamic value) => '$value';

  double _roundCoordinate(double value) =>
      double.parse(value.toStringAsFixed(6));

  double? _roundWeight(double? value) =>
      value == null ? null : double.parse(value.toStringAsFixed(3));

  List<Map<String, dynamic>> _mapList(dynamic value) {
    return (value as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  TackleSet _tackleSetFromJson(Map<String, dynamic> json) {
    final parameters = _mapList(json['parameters']);
    return TackleSet(
      id: _toId(json['id']),
      name: json['name'] as String? ?? '',
      parameters: parameters
          .map(
            (item) => TackleParameter(
              name: item['name'] as String? ?? '',
              value: item['value'] as String? ?? '',
            ),
          )
          .toList(),
    );
  }

  TackleCast _castFromJson(Map<String, dynamic> json) {
    final snapshot = _mapList(json['parameter_snapshot']);
    return TackleCast(
      id: _toId(json['id']),
      tackleSetId: _toId(json['tackle_set_id']),
      directionHour: (json['direction_hour'] as num?)?.toInt() ?? 12,
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      castAt: _toDate(json['cast_at']),
      parameterSnapshot: snapshot
          .map(
            (item) => TackleParameter(
              name: item['name'] as String? ?? '',
              value: item['value'] as String? ?? '',
            ),
          )
          .toList(),
    );
  }

  CatchRecord _catchFromJson(Map<String, dynamic> json) {
    return CatchRecord(
      id: _toId(json['id']),
      tackleSetId: _toId(json['tackle_set_id']),
      tackleCastId: json['tackle_cast'] == null
          ? ''
          : _toId(json['tackle_cast']),
      caughtAt: _toDate(json['caught_at']),
      fishName: json['fish_name'] as String?,
      weightKg: json['weight_kg'] == null
          ? null
          : _toDouble(json['weight_kg']),
      note: json['note'] as String? ?? '',
      fishEscaped: json['fish_escaped'] as bool? ?? false,
    );
  }

  NeighborNote _neighborNoteFromJson(Map<String, dynamic> json) {
    return NeighborNote(
      id: _toId(json['id']),
      neighborName: json['neighbor_name'] as String? ?? '',
      text: json['note'] as String? ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      createdAt: _toDate(json['created_at']),
    );
  }

  List<Map<String, dynamic>> encodeWaterPolygons(
    List<Polygon<String>> polygons,
  ) {
    return polygons
        .map(
          (polygon) => {
            'points': polygon.points
                .map((point) => [point.latitude, point.longitude])
                .toList(),
            'holes': (polygon.holePointsList ?? [])
                .map(
                  (ring) => ring
                      .map((point) => [point.latitude, point.longitude])
                      .toList(),
                )
                .toList(),
          },
        )
        .toList();
  }

  List<Polygon<String>> decodeWaterPolygons(dynamic value) {
    if (value is! List) return [];

    List<LatLng> decodeRing(dynamic ring) {
      return (ring as List<dynamic>)
          .map(
            (point) => LatLng(
              _toDouble((point as List<dynamic>)[0]),
              _toDouble(point[1]),
            ),
          )
          .toList();
    }

    final polygons = <Polygon<String>>[];
    for (final item in value.whereType<Map<String, dynamic>>()) {
      final points = decodeRing(item['points'] ?? []);
      if (points.length < 3) continue;
      final holes = (item['holes'] as List<dynamic>? ?? [])
          .map(decodeRing)
          .toList();
      polygons.add(
        Polygon<String>(
          points: points,
          holePointsList: holes,
          color: Colors.blue.withAlpha(90),
          borderColor: Colors.blue.shade700,
          borderStrokeWidth: 1,
        ),
      );
    }
    return polygons;
  }

  FishingSessionRecord _sessionRecordFromJson(Map<String, dynamic> json) {
    final sessionTackles = _mapList(json['session_tackles']);
    final tackleSets = <TackleSet>[];
    final sessionTackleIds = <String, String>{};

    for (final item in sessionTackles) {
      final details = item['tackle_set_details'];
      if (details is! Map<String, dynamic>) continue;
      final tackleSet = _tackleSetFromJson(details);
      tackleSets.add(tackleSet);
      sessionTackleIds[tackleSet.id] = _toId(item['id']);
    }

    final session = ActiveFishingSession(
      id: _toId(json['id']),
      waterName: json['water_name'] as String? ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      mapZoom: (json['map_zoom'] as num?)?.toDouble() ?? 15,
      tackleSetIds: tackleSets.map((item) => item.id).toList(),
      startedAt: _toDate(json['started_at']),
      endedAt: json['ended_at'] == null ? null : _toDate(json['ended_at']),
    );

    return FishingSessionRecord(
      session: session,
      tackleSets: tackleSets,
      waterPolygons: decodeWaterPolygons(json['water_polygon']),
      casts: _mapList(json['casts']).map(_castFromJson).toList(),
      catches: _mapList(json['catches']).map(_catchFromJson).toList(),
      neighborNotes: _mapList(
        json['neighbor_notes'],
      ).map(_neighborNoteFromJson).toList(),
      sessionTackleIds: sessionTackleIds,
    );
  }

  Future<List<TackleSet>> fetchTackleSets() async {
    final data = await _api.getTackleSets();
    return data
        .whereType<Map<String, dynamic>>()
        .map(_tackleSetFromJson)
        .toList();
  }

  Future<TackleSet> createTackleSet({
    required String name,
    required List<TackleParameter> parameters,
  }) async {
    final data = await _api.saveTackleSet(
      name: name,
      parameters: parameters
          .map((item) => {'name': item.name, 'value': item.value})
          .toList(),
    );
    return _tackleSetFromJson(data as Map<String, dynamic>);
  }

  Future<TackleSet> updateTackleSet(
    TackleSet tackleSet,
  ) async {
    final data = await _api.saveTackleSet(
      id: tackleSet.id,
      name: tackleSet.name,
      parameters: tackleSet.parameters
          .map((item) => {'name': item.name, 'value': item.value})
          .toList(),
    );
    return _tackleSetFromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteTackleSet(String id) {
    return _api.deleteTackleSet(id);
  }

  Future<List<FishingSessionRecord>> fetchSessions() async {
    final data = await _api.getFishingSessions();
    return data
        .whereType<Map<String, dynamic>>()
        .map(_sessionRecordFromJson)
        .toList();
  }

  Future<void> deleteSession(String id) {
    return _api.deleteFishingSession(id);
  }

  Future<CreatedFishingSession> createSession({
    required String waterName,
    required double latitude,
    required double longitude,
    required double mapZoom,
    required DateTime startedAt,
    required List<Polygon<String>> waterPolygons,
    required List<String> tackleSetIds,
  }) async {
    final data = await _api.createFishingSession({
      'water_name': waterName,
      'latitude': _roundCoordinate(latitude),
      'longitude': _roundCoordinate(longitude),
      'map_zoom': mapZoom,
      'started_at': startedAt.toUtc().toIso8601String(),
      'water_polygon': encodeWaterPolygons(waterPolygons),
    });
    final sessionJson = data as Map<String, dynamic>;
    final sessionId = _toId(sessionJson['id']);

    final sessionTackleIds = <String, String>{};
    try {
      for (final tackleSetId in tackleSetIds) {
        final created = await _api.createSessionTackle({
          'session': int.tryParse(sessionId) ?? sessionId,
          'tackle_set': int.tryParse(tackleSetId) ?? tackleSetId,
        });
        sessionTackleIds[tackleSetId] = _toId(
          (created as Map<String, dynamic>)['id'],
        );
      }
    } catch (_) {
      try {
        await _api.deleteFishingSession(sessionId);
      } catch (_) {
        // Ignore cleanup errors.
      }
      rethrow;
    }

    return CreatedFishingSession(
      session: ActiveFishingSession(
        id: sessionId,
        waterName: waterName,
        latitude: latitude,
        longitude: longitude,
        mapZoom: mapZoom,
        tackleSetIds: List.of(tackleSetIds),
        startedAt: startedAt,
      ),
      sessionTackleIds: sessionTackleIds,
    );
  }

  Future<void> addSessionTackle({
    required String sessionId,
    required String tackleSetId,
  }) {
    return _api.createSessionTackle({
      'session': int.tryParse(sessionId) ?? sessionId,
      'tackle_set': int.tryParse(tackleSetId) ?? tackleSetId,
    });
  }

  Future<void> finishSession({
    required String sessionId,
    required DateTime endedAt,
  }) {
    return _api.updateFishingSession(sessionId, {
      'ended_at': endedAt.toUtc().toIso8601String(),
    });
  }

  Future<String> createCast({
    required String sessionTackleId,
    required int directionHour,
    required double latitude,
    required double longitude,
    required DateTime castAt,
    required List<TackleParameter> parameterSnapshot,
  }) async {
    final data = await _api.createCast({
      'session_tackle': int.tryParse(sessionTackleId) ?? sessionTackleId,
      'direction_hour': directionHour,
      'latitude': _roundCoordinate(latitude),
      'longitude': _roundCoordinate(longitude),
      'cast_at': castAt.toUtc().toIso8601String(),
      'parameter_snapshot': parameterSnapshot
          .map((item) => {'name': item.name, 'value': item.value})
          .toList(),
    });
    return _toId((data as Map<String, dynamic>)['id']);
  }

  Future<String> createCatch({
    required String sessionTackleId,
    required String tackleCastId,
    required DateTime caughtAt,
    String? fishName,
    double? weightKg,
    required String note,
    required bool fishEscaped,
  }) async {
    final data = await _api.createCatch({
      'session_tackle': int.tryParse(sessionTackleId) ?? sessionTackleId,
      'tackle_cast': int.tryParse(tackleCastId) ?? tackleCastId,
      'caught_at': caughtAt.toUtc().toIso8601String(),
      'fish_name': fishName,
      'weight_kg': _roundWeight(weightKg),
      'note': note,
      'fish_escaped': fishEscaped,
    });
    return _toId((data as Map<String, dynamic>)['id']);
  }

  Future<NeighborNote> createNeighborNote({
    required String sessionId,
    required String neighborName,
    required String note,
    required double latitude,
    required double longitude,
  }) async {
    final data = await _api.createNeighborNote({
      'session': int.tryParse(sessionId) ?? sessionId,
      'neighbor_name': neighborName,
      'note': note,
      'latitude': _roundCoordinate(latitude),
      'longitude': _roundCoordinate(longitude),
    });
    return _neighborNoteFromJson(data as Map<String, dynamic>);
  }

  Future<NeighborNote> updateNeighborNote(
    NeighborNote note,
  ) async {
    final data = await _api.updateNeighborNote(note.id, {
      'neighbor_name': note.neighborName,
      'note': note.text,
    });
    return _neighborNoteFromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteNeighborNote(String id) {
    return _api.deleteNeighborNote(id);
  }
}
