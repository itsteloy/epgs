import '../models/daily_record.dart';
import '../models/designation.dart';
import '../models/employee.dart';

/// Data access for the Operations Head workspace.
///
/// Implemented by [FirestoreEpgsRepository] in production and an in-memory
/// fake in tests, so widgets never talk to Firebase directly.
abstract class EpgsRepository {
  /// All employees, sorted by name.
  Stream<List<Employee>> watchEmployees();

  /// All designations, sorted by [Designation.sortOrder] then name.
  Stream<List<Designation>> watchDesignations();

  /// Records for one day (`yyyy-MM-dd`), sorted by employee name.
  Stream<List<DailyRecord>> watchRecordsForDate(String dateKey);

  /// Number of records per day for a month (`yyyy-MM`): `{dateKey: count}`.
  /// Used to dot the history calendar.
  Stream<Map<String, int>> watchRecordCountsForMonth(String monthKey);

  /// [designation] is the employee's standing designation chosen in the
  /// Employees tab (null for "No designation").
  Future<void> addEmployee(
    String name, {
    Designation? designation,
    String? assignedWork,
  });
  Future<void> updateEmployee(Employee employee);

  /// Deletes the employee profile. Past daily records keep their name
  /// snapshot and remain in history.
  Future<void> deleteEmployee(String employeeId);

  Future<void> addDesignation(String name);
  Future<void> deleteDesignation(String designationId);

  /// Creates or updates one employee's record for a day (auto-save target).
  Future<void> upsertRecord(DailyRecord record);
}
