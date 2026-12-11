enum EventType { cast, bite }

class FishingEvent {
  final EventType type;
  final int rodNumber;
  final DateTime time;

  const FishingEvent({
    required this.type,
    required this.rodNumber,
    required this.time,
  });
}