import 'dart:async';

import '../models/daily_record.dart';
import '../models/designation.dart';
import '../models/employee.dart';
import 'epgs_repository.dart';

/// In-memory [EpgsRepository] with the same seed data as Firestore.
/// Used by widget tests and for previewing the UI without Firebase.
class InMemoryEpgsRepository implements EpgsRepository {
  InMemoryEpgsRepository({
    List<Employee> employees = const [],
    List<Designation> designations = const [
      Designation(id: 'seed-0', name: 'Pump Technician', sortOrder: 0),
      Designation(id: 'seed-1', name: 'Helper', sortOrder: 1),
      Designation(id: 'seed-2', name: 'Driver', sortOrder: 2),
    ],
    List<DailyRecord> records = const [],
  }) : _employees = [...employees],
       _designations = [...designations],
       _records = [...records];

  final List<Employee> _employees;
  final List<Designation> _designations;
  final List<DailyRecord> _records;

  final _employeesController = StreamController<List<Employee>>.broadcast();
  final _designationsController =
      StreamController<List<Designation>>.broadcast();
  final _recordsController = StreamController<List<DailyRecord>>.broadcast();

  int _idCounter = 0;
  String _nextId() =>
      'mem-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  List<Employee> get _sortedEmployees =>
      [..._employees]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  List<Designation> get _sortedDesignations => [..._designations]
    ..sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0
          ? byOrder
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  void _emitRecords() => _recordsController.add(List.of(_records));

  @override
  Stream<List<Employee>> watchEmployees() async* {
    yield _sortedEmployees;
    yield* _employeesController.stream;
  }

  @override
  Stream<List<Designation>> watchDesignations() async* {
    yield _sortedDesignations;
    yield* _designationsController.stream;
  }

  @override
  Stream<List<DailyRecord>> watchRecordsForDate(String dateKey) async* {
    List<DailyRecord> forDate() =>
        _records.where((r) => r.dateKey == dateKey).toList()..sort(
          (a, b) => a.employeeName.toLowerCase().compareTo(
            b.employeeName.toLowerCase(),
          ),
        );
    yield forDate();
    yield* _recordsController.stream.map((_) => forDate());
  }

  @override
  Stream<Map<String, int>> watchRecordCountsForMonth(String monthKey) async* {
    Map<String, int> counts() {
      final result = <String, int>{};
      for (final r in _records) {
        if (r.dateKey.startsWith(monthKey)) {
          result[r.dateKey] = (result[r.dateKey] ?? 0) + 1;
        }
      }
      return result;
    }

    yield counts();
    yield* _recordsController.stream.map((_) => counts());
  }

  @override
  Future<void> addEmployee(
    String name, {
    Designation? designation,
    String? assignedWork,
  }) async {
    String? clean(String? value) {
      final trimmed = value?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }

    _employees.add(
      Employee(
        id: _nextId(),
        name: name.trim(),
        designationId: designation?.id,
        designationName: designation?.name,
        assignedWork: clean(assignedWork),
      ),
    );
    _employeesController.add(_sortedEmployees);
  }

  @override
  Future<void> updateEmployee(Employee employee) async {
    final i = _employees.indexWhere((e) => e.id == employee.id);
    if (i >= 0) _employees[i] = employee;
    _employeesController.add(_sortedEmployees);
  }

  @override
  Future<void> deleteEmployee(String employeeId) async {
    _employees.removeWhere((e) => e.id == employeeId);
    _employeesController.add(_sortedEmployees);
  }

  @override
  Future<void> addDesignation(String name) async {
    _designations.add(
      Designation(
        id: _nextId(),
        name: name.trim(),
        sortOrder: _designations.length,
      ),
    );
    _designationsController.add(_sortedDesignations);
  }

  @override
  Future<void> deleteDesignation(String designationId) async {
    _designations.removeWhere((d) => d.id == designationId);
    _designationsController.add(_sortedDesignations);
  }

  @override
  Future<void> upsertRecord(DailyRecord record) async {
    final i = _records.indexWhere(
      (r) => r.dateKey == record.dateKey && r.employeeId == record.employeeId,
    );
    if (i >= 0) {
      _records[i] = record;
    } else {
      _records.add(record);
    }
    _emitRecords();
  }

  /// Current records, for assertions in tests.
  List<DailyRecord> get recordsSnapshot => List.of(_records);

  /// Current employees, for assertions in tests.
  List<Employee> get employeesSnapshot => _sortedEmployees;

  Future<void> dispose() async {
    await _employeesController.close();
    await _designationsController.close();
    await _recordsController.close();
  }
}
