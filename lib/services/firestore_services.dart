import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../models/designation.dart';
import '../models/employee.dart';
import '../utils/sequential_id.dart';
import 'epgs_repository.dart';

/// Firestore-backed [EpgsRepository] for project `employee-performance-grading`.
///
/// Collections:
/// - `employees/{id}` — `{name, designationId, designationName, createdAt,
///   updatedAt}`
/// - `designations/{id}` — `{name, sortOrder, createdAt}`
/// - `daily_records/{id}` — `{date, employeeId, employeeName,
///   designationId, designationName, assignedWork, status, createdAt,
///   updatedAt}`
/// - `_counters/{collection}` — `{value}`: last sequential ID issued per
///   collection. New documents get zero-padded sequential IDs (`001`, …)
///   allocated transactionally from these counters; legacy random/composite
///   document IDs are left untouched and keep working.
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
  CollectionReference<Map<String, dynamic>> get _counters =>
      _db.collection('_counters');

  bool _seedChecked = false;

  Future<void> _seedDesignationsIfEmpty() async {
    if (_seedChecked) return;
    _seedChecked = true;
    final existing = await _designations.limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final counterSnap = await _counters.doc('designations').get();
    final existingCounter = counterSnap.exists
        ? ((counterSnap.data()?['value'] as num?)?.toInt() ?? 0)
        : 0;
    final batch = _db.batch();
    for (var i = 0; i < _seedDesignations.length; i++) {
      batch.set(_designations.doc(sequentialDocId(i + 1)), {
        'name': _seedDesignations[i],
        'sortOrder': i,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    batch.set(_counters.doc('designations'), {
      'value': existingCounter > _seedDesignations.length
          ? existingCounter
          : _seedDesignations.length,
    });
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

  /// Highest existing all-numeric document ID in [collection] (0 if none).
  /// Used only to initialize a missing counter document, so legacy random
  /// IDs are ignored and a deleted counter cannot reissue a live ID.
  Future<int> _maxSequentialValue(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    final snap = await collection.get();
    return maxSequentialValue(snap.docs.map((doc) => doc.id));
  }

  /// Allocates the next zero-padded sequential ID for [collectionName] and
  /// creates the document in the same transaction as the counter increment.
  /// Numbers are monotonic: deleted IDs are never reused.
  Future<String> _createSequentialDoc({
    required String collectionName,
    required CollectionReference<Map<String, dynamic>> collection,
    required Map<String, dynamic> Function(String id) buildData,
  }) async {
    final counterRef = _counters.doc(collectionName);
    final counterSnap = await counterRef.get();
    final base = counterSnap.exists
        ? ((counterSnap.data()?['value'] as num?)?.toInt() ?? 0)
        : await _maxSequentialValue(collection);

    var createdId = '';
    await _db.runTransaction((txn) async {
      final snap = await txn.get(counterRef);
      final current = snap.exists
          ? ((snap.data()?['value'] as num?)?.toInt() ?? 0)
          : base;
      final next = current + 1;
      createdId = sequentialDocId(next);
      txn.set(counterRef, {'value': next}, SetOptions(merge: true));
      txn.set(collection.doc(createdId), buildData(createdId));
    });
    return createdId;
  }

  @override
  Future<void> addEmployee(String name, {Designation? designation}) async {
    await _createSequentialDoc(
      collectionName: 'employees',
      collection: _employees,
      buildData: (_) => {
        'name': name.trim(),
        'designationId': designation?.id,
        'designationName': designation?.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }

  @override
  Future<void> updateEmployee(Employee employee) async {
    await _employees.doc(employee.id).update({
      'name': employee.name.trim(),
      'designationId': employee.designationId,
      'designationName': employee.designationName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteEmployee(String employeeId) async {
    await _employees.doc(employeeId).delete();
  }

  @override
  Future<void> addDesignation(String name) async {
    final existing = await _designations.get();
    await _createSequentialDoc(
      collectionName: 'designations',
      collection: _designations,
      buildData: (_) => {
        'name': name.trim(),
        'sortOrder': existing.docs.length,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  @override
  Future<void> deleteDesignation(String designationId) async {
    await _designations.doc(designationId).delete();
  }

  @override
  Future<void> upsertRecord(DailyRecord record) async {
    final data = <String, dynamic>{
      'date': record.dateKey,
      'employeeId': record.employeeId,
      'employeeName': record.employeeName,
      'designationId': record.designationId,
      'designationName': record.designationName,
      'assignedWork': record.assignedWork,
      'status': record.status?.key,
    };

    // One record per employee per day is identified by its fields, not by
    // its document ID, so legacy composite-ID documents are found and
    // updated in place (keeping their ID and createdAt).
    final existing = await _records
        .where('date', isEqualTo: record.dateKey)
        .where('employeeId', isEqualTo: record.employeeId)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    await _createSequentialDoc(
      collectionName: 'daily_records',
      collection: _records,
      buildData: (_) => {
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );
  }
}
