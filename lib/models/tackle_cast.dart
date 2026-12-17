class TackleCast {
  final String id;
  final String tackleSetId;
  final int directionHour;
  final double latitude;
  final double longitude;
  final DateTime castAt;

  const TackleCast({
    required this.id,
    required this.tackleSetId,
    required this.directionHour,
    required this.latitude,
    required this.longitude,
    required this.castAt,
  });
}
