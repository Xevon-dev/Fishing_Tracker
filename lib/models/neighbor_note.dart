class NeighborNote {
  final String id;
  final String neighborName;
  final String text;
  final double latitude;
  final double longitude;
  final DateTime createdAt;

  const NeighborNote({
    required this.id,
    required this.neighborName,
    required this.text,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
  });
}
