import 'attendance_status.dart';

/// One employee's designation + attendance for one day.
///
/// [employeeName] and [designationName] are snapshots taken at save time so
/// history stays correct even if the employee/designation is later renamed
/// or removed.
class DailyRecord {
  const DailyRecord({
    required this.dateKey,
    required this.employeeId,
    required this.employeeName,
    this.designationId,
    this.designationName,
    this.assignedWork,
    this.status,
  });

  /// Local calendar day, `yyyy-MM-dd`.
  final String dateKey;
  final String employeeId;
  final String employeeName;
  final String? designationId;
  final String? designationName;

  /// Work assigned for this day only, edited in Daily Entry.
  final String? assignedWork;
  final AttendanceStatus? status;

  bool get isMarked => status != null;
  bool get isComplete =>
      status != null &&
      status != AttendanceStatus.absent &&
      designationId != null;

  DailyRecord copyWith({
    String? designationId,
    String? designationName,
    bool clearDesignation = false,
    String? assignedWork,
    bool clearAssignment = false,
    AttendanceStatus? status,
    bool clearStatus = false,
  }) {
    return DailyRecord(
      dateKey: dateKey,
      employeeId: employeeId,
      employeeName: employeeName,
      designationId: clearDesignation
          ? null
          : (designationId ?? this.designationId),
      designationName: clearDesignation
          ? null
          : (designationName ?? this.designationName),
      assignedWork: clearAssignment
          ? null
          : (assignedWork ?? this.assignedWork),
      status: clearStatus ? null : (status ?? this.status),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DailyRecord &&
      other.dateKey == dateKey &&
      other.employeeId == employeeId &&
      other.employeeName == employeeName &&
      other.designationId == designationId &&
      other.designationName == designationName &&
      other.assignedWork == assignedWork &&
      other.status == status;

  @override
  int get hashCode => Object.hash(
    dateKey,
    employeeId,
    employeeName,
    designationId,
    designationName,
    assignedWork,
    status,
  );
}
