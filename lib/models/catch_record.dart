class CatchRecord {
  final String id;
  final String tackleSetId;
  final String tackleCastId;
  final DateTime caughtAt;
  final String? fishName;
  final double? weightKg;
  final String note;
  final bool fishEscaped;

  const CatchRecord({
    required this.id,
    required this.tackleSetId,
    required this.tackleCastId,
    required this.caughtAt,
    this.fishName,
    this.weightKg,
    this.note = '',
    this.fishEscaped = false,
  });
}
