import 'package:flutter_map/flutter_map.dart';

import 'active_fishing_session.dart';
import 'catch_record.dart';
import 'neighbor_note.dart';
import 'tackle_cast.dart';
import 'tackle_set.dart';

class FishingSessionRecord {
  final ActiveFishingSession session;
  final List<TackleSet> tackleSets;
  final List<Polygon<String>> waterPolygons;
  final List<TackleCast> casts;
  final List<CatchRecord> catches;
  final List<NeighborNote> neighborNotes;
  final Map<String, String> sessionTackleIds;

  const FishingSessionRecord({
    required this.session,
    required this.tackleSets,
    required this.waterPolygons,
    required this.casts,
    required this.catches,
    required this.neighborNotes,
    this.sessionTackleIds = const {},
  });
}
