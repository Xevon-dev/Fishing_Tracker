class TackleParameter {
  final String name;
  final String value;

  const TackleParameter({
    required this.name,
    required this.value,
  });
}

class TackleSet {
  final String id;
  final String name;
  final List<TackleParameter> parameters;

  const TackleSet({
    required this.id,
    required this.name,
    required this.parameters,
  });
}
