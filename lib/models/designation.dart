class Designation {
  const Designation({required this.id, required this.name, this.sortOrder = 0});

  final String id;
  final String name;
  final int sortOrder;

  @override
  bool operator ==(Object other) =>
      other is Designation &&
      other.id == id &&
      other.name == name &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(id, name, sortOrder);
}
