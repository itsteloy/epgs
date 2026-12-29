import 'package:material_ui/material_ui.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../models/employee.dart';
import '../services/epgs_repository.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/employee_daily_card.dart';
import '../widgets/employee_avatar.dart';
import '../widgets/work_assigned_dialog.dart';

enum _EntryFilter { all, present, late, absent, unmarked }

/// Quick Daily Entry: every employee from the Employees tab, auto-loaded.
/// Designation is read-only from the profile; work assigned is per-day and
/// edited by tapping a card. Attendance + work auto-save on each change.
class DailyEntryScreen extends StatefulWidget {
  const DailyEntryScreen({
    super.key,
    required this.repository,
    required this.date,
    required this.onDateChanged,
    this.onAddEmployeeRequest,
  });

  final EpgsRepository repository;
  final DateTime date;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback? onAddEmployeeRequest;

  @override
  State<DailyEntryScreen> createState() => _DailyEntryScreenState();
}

class _DailyEntryScreenState extends State<DailyEntryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  _EntryFilter _filter = _EntryFilter.all;
  final Set<String> _savingIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isToday => DateFormatter.isToday(widget.date);

  void _shiftDay(int days) {
    final next = widget.date.add(Duration(days: days));
    if (next.isAfter(DateFormatter.today())) return;
    widget.onDateChanged(next);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.date,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateFormatter.today(),
    );
    if (picked != null && mounted) widget.onDateChanged(picked);
  }

  Future<void> _save(DailyRecord record) async {
    setState(() => _savingIds.add(record.employeeId));
    try {
      await widget.repository.upsertRecord(record);
    } finally {
      if (mounted) setState(() => _savingIds.remove(record.employeeId));
    }
  }

  /// Builds the record to save for [employee] on the selected day.
  ///
  /// Designation is absolute here: always snapshotted from the employee's
  /// standing assignment in the Employees tab. Work assigned is per-day:
  /// it comes from the existing record for this date unless [updateWork]
  /// replaces it (null then clears it). Absent days save neither.
  DailyRecord _buildRecord(
    Employee employee,
    DailyRecord? existing, {
    AttendanceStatus? status,
    String? assignedWork,
    bool updateWork = false,
  }) {
    final effectiveStatus = status ?? existing?.status;
    final isAbsent = effectiveStatus == AttendanceStatus.absent;
    return DailyRecord(
      dateKey: DateFormatter.dateKey(widget.date),
      employeeId: employee.id,
      employeeName: employee.name,
      designationId: isAbsent ? null : employee.designationId,
      designationName: isAbsent ? null : employee.designationName,
      assignedWork: isAbsent
          ? null
          : (updateWork ? assignedWork : existing?.assignedWork),
      status: effectiveStatus,
    );
  }

  void _onStatusChanged(
    Employee employee,
    DailyRecord? existing,
    AttendanceStatus status,
  ) {
    _save(_buildRecord(employee, existing, status: status));
  }

  /// Tapping a card opens the per-day work-assigned editor. Saving keeps
  /// the current attendance status (including unmarked) and the absolute
  /// designation snapshot; an empty save clears that day's work.
  Future<void> _editWorkAssigned(
    Employee employee,
    DailyRecord? existing,
  ) async {
    if (existing?.status == AttendanceStatus.absent) return;
    final result = await showWorkAssignedDialog(
      context,
      employeeName: employee.name,
      designationName: employee.designationName,
      initialValue: existing?.assignedWork ?? '',
    );
    if (result == null || !mounted) return;
    final trimmed = result.trim();
    _save(
      _buildRecord(
        employee,
        existing,
        assignedWork: trimmed.isEmpty ? null : trimmed,
        updateWork: true,
      ),
    );
  }

  bool _matchesFilter(DailyRecord? record) {
    return switch (_filter) {
      _EntryFilter.all => true,
      _EntryFilter.present => record?.status == AttendanceStatus.present,
      _EntryFilter.late => record?.status == AttendanceStatus.late,
      _EntryFilter.absent => record?.status == AttendanceStatus.absent,
      _EntryFilter.unmarked => record?.status == null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _dateHeader(),
            ),
            Expanded(
              child: StreamBuilder<List<Employee>>(
                stream: widget.repository.watchEmployees(),
                builder: (context, empSnap) {
                  if (empSnap.connectionState == ConnectionState.waiting &&
                      !empSnap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.blue),
                    );
                  }
                  if (empSnap.hasError) return _errorState(empSnap.error);
                  final employees = empSnap.data ?? const <Employee>[];
                  if (employees.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.person_add_alt_1_outlined,
                      title: 'No employees yet',
                      message:
                          'Add your team in the Employees tab, then you can assign '
                          'designations and mark attendance here each day.',
                      actionLabel: widget.onAddEmployeeRequest == null
                          ? null
                          : 'Add employee',
                      onAction: widget.onAddEmployeeRequest,
                    );
                  }
                  return StreamBuilder<List<DailyRecord>>(
                    stream: widget.repository.watchRecordsForDate(
                      DateFormatter.dateKey(widget.date),
                    ),
                    builder: (context, recSnap) {
                      final records = recSnap.data ?? const <DailyRecord>[];
                      final byEmployee = {
                        for (final r in records) r.employeeId: r,
                      };
                      final filtered = employees.where((e) {
                        final matchesSearch =
                            _searchQuery.isEmpty ||
                            e.name.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            );
                        return matchesSearch &&
                            _matchesFilter(byEmployee[e.id]);
                      }).toList();

                      return Column(
                        children: [
                          _summaryChips(employees, byEmployee),
                          _searchField(),
                          Expanded(
                            child: filtered.isEmpty
                                ? const AppEmptyState(
                                    icon: Icons.search_off,
                                    title: 'No employees match',
                                    message:
                                        'Try a different search or filter.',
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      4,
                                      20,
                                      24,
                                    ),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, i) {
                                      final employee = filtered[i];
                                      final record = byEmployee[employee.id];
                                      return EmployeeDailyCard(
                                        key: ValueKey(employee.id),
                                        employee: employee,
                                        record: record,
                                        isSaving: _savingIds.contains(
                                          employee.id,
                                        ),
                                        onStatusChanged: (s) =>
                                            _onStatusChanged(
                                              employee,
                                              record,
                                              s,
                                            ),
                                        onWorkTap: () =>
                                            _editWorkAssigned(employee, record),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState(Object? error) {
    return AppEmptyState(
      icon: Icons.cloud_off_outlined,
      title: 'Could not load employees',
      message: 'Check your connection / Firestore rules.\n$error',
    );
  }

  Widget _dateHeader() {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous day',
            onPressed: () => _shiftDay(-1),
            icon: const Icon(Icons.chevron_left, color: AppColors.navy),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            DateFormatter.formatFull(widget.date),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 18,
                          color: AppColors.blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _isToday ? 'Today' : 'Tap to change date',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isToday ? AppColors.blue : AppColors.faintText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next day',
            onPressed: _isToday ? null : () => _shiftDay(1),
            icon: Icon(
              Icons.chevron_right,
              color: _isToday ? AppColors.cardBorder : AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryChips(
    List<Employee> employees,
    Map<String, DailyRecord> byEmployee,
  ) {
    int countFor(AttendanceStatus? status) =>
        employees.where((e) => byEmployee[e.id]?.status == status).length;

    Widget chip(
      _EntryFilter filter,
      String label,
      int count,
      Color color,
      Color bg,
    ) {
      final selected = _filter == filter;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () =>
              setState(() => _filter = selected ? _EntryFilter.all : filter),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? bg : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? color : AppColors.cardBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '$label  $count',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? color : AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
        children: [
          chip(
            _EntryFilter.present,
            'Present',
            countFor(AttendanceStatus.present),
            AppColors.present,
            AppColors.presentBg,
          ),
          chip(
            _EntryFilter.late,
            'Late',
            countFor(AttendanceStatus.late),
            AppColors.late,
            AppColors.lateBg,
          ),
          chip(
            _EntryFilter.absent,
            'Absent',
            countFor(AttendanceStatus.absent),
            AppColors.absent,
            AppColors.absentBg,
          ),
          chip(
            _EntryFilter.unmarked,
            'Unmarked',
            countFor(null),
            AppColors.faintText,
            const Color(0xFFEDF2F7),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: TextField(
        controller: _searchController,
        decoration: const InputDecoration(
          hintText: 'Search employee…',
          prefixIcon: Icon(Icons.search, color: AppColors.faintText, size: 20),
        ),
        onChanged: (value) => setState(() => _searchQuery = value.trim()),
      ),
    );
  }
}
