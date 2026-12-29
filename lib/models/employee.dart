class Employee {
  const Employee({
    required this.id,
    required this.name,
    this.designationId,
    this.designationName,
    this.assignedWork,
  });

  final String id;
  final String name;

  /// The employee's standing designation, chosen in the Employees tab.
  /// Copied into each daily record as a snapshot when attendance is saved.
  final String? designationId;
  final String? designationName;

  /// Work assigned to the employee (e.g. installation, maintenance).
  final String? assignedWork;

  /// Up to two initials, e.g. "Juan Dela Cruz" -> "JD".
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Employee copyWith({
    String? name,
    String? designationId,
    String? designationName,
    bool clearDesignation = false,
    String? assignedWork,
    bool clearAssignedWork = false,
  }) => Employee(
    id: id,
    name: name ?? this.name,
    designationId: clearDesignation
        ? null
        : (designationId ?? this.designationId),
    designationName: clearDesignation
        ? null
        : (designationName ?? this.designationName),
    assignedWork: clearAssignedWork
        ? null
        : (assignedWork ?? this.assignedWork),
  );

  @override
  bool operator ==(Object other) =>
      other is Employee &&
      other.id == id &&
      other.name == name &&
      other.designationId == designationId &&
      other.designationName == designationName &&
      other.assignedWork == assignedWork;

  @override
  int get hashCode =>
      Object.hash(id, name, designationId, designationName, assignedWork);
}
