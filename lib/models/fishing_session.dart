import 'fishing_event.dart';
import 'lake.dart';
import 'rod.dart';




class FishingSession {
  final String id;
  String? userId;
  final Lake lake;
  final DateTime startedAt;
  DateTime? endedAt;
  String? note;
  final List<Rod> rods;
  final List<FishingEvent> events;

  FishingSession({
    required this.id,
    required this.lake,
    required this.startedAt,
    required this.rods,
    this.userId,
    this.endedAt,
    this.note,
    List<FishingEvent>? events,
  }) : events = events ?? [];

  bool get isActive => endedAt == null;
}

