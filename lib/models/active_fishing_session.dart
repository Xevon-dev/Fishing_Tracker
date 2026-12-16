class ActiveFishingSession {
  final String id;
  final String waterName;
  final double latitude;
  final double longitude;
  final List<String> tackleSetIds;
  final DateTime startedAt;
  DateTime? endedAt;

  ActiveFishingSession({
    required this.id,
    required this.waterName,
    required this.latitude,
    required this.longitude,
    required this.tackleSetIds,
    required this.startedAt,
    this.endedAt,
  });

  bool get isActive => endedAt == null;
}
