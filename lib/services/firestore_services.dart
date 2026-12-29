import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../models/designation.dart';
import '../models/employee.dart';
import 'epgs_repository.dart';

/// Firestore-backed [EpgsRepository] for project `employee-performance-grading`.
///
/// Collections:
/// - `employees/{id}` — `{name, createdAt, updatedAt}`
/// - `designations/{id}` — `{name, sortOrder, createdAt}`
/// - `daily_records/{dateKey}_{employeeId}` — `{date, employeeId, employeeName,
///   designationId, designationName, status, createdAt, updatedAt}`
class FirestoreEpgsRepository implements EpgsRepository {
  FirestoreEpgsRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _seedDesignations = ['Pump Technician', 'Helper', 'Driver'];

  CollectionReference<Map<String, dynamic>> get _employees =>
      _db.collection('employees');
  CollectionReference<Map<String, dynamic>> get _designations =>
      _db.collection('designations');
  CollectionReference<Map<String, dynamic>> get _records =>
      _db.collection('daily_records');

  bool _seedChecked = false;

  Future<void> _seedDesignationsIfEmpty() async {
    if (_seedChecked) return;
    _seedChecked = true;
    final existing = await _designations.limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final batch = _db.batch();
    for (var i = 0; i < _seedDesignations.length; i++) {
      batch.set(_designations.doc(), {
        'name': _seedDesignations[i],
        'sortOrder': i,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  @override
  Stream<List<Employee>> watchEmployees() {
    return _employees
        .orderBy('name')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => Employee(
                  id: doc.id,
                  name: (doc.data()['name'] as String? ?? '').trim(),
                  designationId: doc.data()['designationId'] as String?,
                  designationName: doc.data()['designationName'] as String?,
                  assignedWork: doc.data()['assignedWork'] as String?,
                ),
              )
              .where((e) => e.name.isNotEmpty)
              .toList(),
        );
  }

  @override
  Stream<List<Designation>> watchDesignations() {
    // Fire-and-forget seed on first listen (single-user app).
    unawaitedSeed();
    return _designations.snapshots().map((snap) {
      final list =
          snap.docs
              .map(
                (doc) => Designation(
                  id: doc.id,
                  name: (doc.data()['name'] as String? ?? '').trim(),
                  sortOrder: (doc.data()['sortOrder'] as num? ?? 0).toInt(),
                ),
              )
              .where((d) => d.name.isNotEmpty)
              .toList()
            ..sort((a, b) {
              final byOrder = a.sortOrder.compareTo(b.sortOrder);
              return byOrder != 0
                  ? byOrder
                  : a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
      return list;
    });
  }

  void unawaitedSeed() {
    _seedDesignationsIfEmpty().catchError((Object _) {});
  }

  @override
  Stream<List<DailyRecord>> watchRecordsForDate(String dateKey) {
    return _records.where('date', isEqualTo: dateKey).snapshots().map((snap) {
      final list = snap.docs.map(_recordFromDoc).toList()
        ..sort(
          (a, b) => a.employeeName.toLowerCase().compareTo(
            b.employeeName.toLowerCase(),
          ),
        );
      return list;
    });
  }

  @override
  Stream<Map<String, int>> watchRecordCountsForMonth(String monthKey) {
    return _records
        .where('date', isGreaterThanOrEqualTo: '$monthKey-01')
        .where('date', isLessThanOrEqualTo: '$monthKey-31')
        .snapshots()
        .map((snap) {
          final counts = <String, int>{};
          for (final doc in snap.docs) {
            final date = doc.data()['date'] as String?;
            if (date != null) counts[date] = (counts[date] ?? 0) + 1;
          }
          return counts;
        });
  }

  DailyRecord _recordFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return DailyRecord(
      dateKey: data['date'] as String? ?? '',
      employeeId: data['employeeId'] as String? ?? '',
      employeeName: data['employeeName'] as String? ?? '',
      designationId: data['designationId'] as String?,
      designationName: data['designationName'] as String?,
      assignedWork: data['assignedWork'] as String?,
      status: AttendanceStatus.fromKey(data['status'] as String?),
    );
  }

  @override
  Future<void> addEmployee(
    String name, {
    Designation? designation,
    String? assignedWork,
  }) async {
    await _employees.add({
      'name': name.trim(),
      'designationId': designation?.id,
      'designationName': designation?.name,
      'assignedWork': _emptyToNull(assignedWork),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateEmployee(Employee employee) async {
    await _employees.doc(employee.id).update({
      'name': employee.name.trim(),
      'designationId': employee.designationId,
      'designationName': employee.designationName,
      'assignedWork': _emptyToNull(employee.assignedWork),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  Future<void> deleteEmployee(String employeeId) async {
    await _employees.doc(employeeId).delete();
  }

  @override
  Future<void> addDesignation(String name) async {
    final existing = await _designations.get();
    await _designations.add({
      'name': name.trim(),
      'sortOrder': existing.docs.length,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteDesignation(String designationId) async {
    await _designations.doc(designationId).delete();
  }

  @override
  Future<void> upsertRecord(DailyRecord record) async {
    final ref = _records.doc('${record.dateKey}_${record.employeeId}');
    await ref.set({
      'date': record.dateKey,
      'employeeId': record.employeeId,
      'employeeName': record.employeeName,
      'designationId': record.designationId,
      'designationName': record.designationName,
      'assignedWork': record.assignedWork,
      'status': record.status?.key,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
