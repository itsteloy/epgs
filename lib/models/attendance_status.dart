/// Daily attendance marked by the Operations Head for each employee.
enum AttendanceStatus {
  present('present', 'Present'),
  late('late', 'Late'),
  absent('absent', 'Absent');

  const AttendanceStatus(this.key, this.label);

  /// Stored value in Firestore.
  final String key;
  final String label;

  static AttendanceStatus? fromKey(String? key) {
    for (final status in AttendanceStatus.values) {
      if (status.key == key) return status;
    }
    return null;
  }
}
