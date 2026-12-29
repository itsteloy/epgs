import 'package:material_ui/material_ui.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../models/employee.dart';
import '../theme/app_theme.dart';
import 'attendance_selector.dart';
import 'employee_avatar.dart';

/// One employee row on the Daily Entry screen.
///
/// The designation is the employee's standing assignment from the Employees
/// tab, shown read-only here. Attendance marking auto-saves a snapshot of
/// it into the daily record (absent days save no designation).
class EmployeeDailyCard extends StatelessWidget {
  const EmployeeDailyCard({
    super.key,
    required this.employee,
    required this.record,
    required this.isSaving,
    required this.onStatusChanged,
  });

  final Employee employee;
  final DailyRecord? record;
  final bool isSaving;
  final ValueChanged<AttendanceStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final status = record?.status;
    final isAbsent = status == AttendanceStatus.absent;
    final isComplete = record?.isComplete ?? false;
    final hasDesignation =
        !isAbsent && (employee.designationName?.trim().isNotEmpty ?? false);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EmployeeAvatar(name: employee.name),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  employee.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              _trailingIndicator(isSaving, isComplete),
            ],
          ),
          const SizedBox(height: 14),
          _designationRow(isAbsent, hasDesignation),
          if (!isAbsent && employee.assignedWork != null) ...[
            const SizedBox(height: 9),
            _assignmentRow(),
          ],
          const SizedBox(height: 10),
          AttendanceSelector(value: status, onChanged: onStatusChanged),
        ],
      ),
    );
  }

  Widget _designationRow(bool isAbsent, bool hasDesignation) {
    final label = isAbsent
        ? 'Absent — no designation'
        : (hasDesignation
              ? employee.designationName!
              : 'No designation assigned');
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.badge_outlined,
            size: 18,
            color: hasDesignation ? AppColors.blue : AppColors.faintText,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: hasDesignation ? FontWeight.w600 : FontWeight.w400,
                color: hasDesignation ? AppColors.navy : AppColors.mutedText,
              ),
            ),
          ),
          if (!isAbsent && !hasDesignation)
            const Tooltip(
              message: 'Set this employee\'s designation in the Employees tab',
              child: Icon(Icons.info_outline, size: 17, color: AppColors.late),
            ),
        ],
      ),
    );
  }

  /// "Work assigned" line from the employee profile.
  Widget _assignmentRow() {
    final label = employee.assignedWork!;
    return Row(
      children: [
        const Icon(Icons.work_outline, size: 16, color: AppColors.blue),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _trailingIndicator(bool saving, bool complete) {
    if (saving) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
      );
    }
    if (complete) {
      return const Tooltip(
        message: 'Saved',
        child: Icon(Icons.check_circle, size: 20, color: AppColors.present),
      );
    }
    return const Tooltip(
      message: 'Incomplete',
      child: Icon(Icons.help_outline, size: 20, color: AppColors.late),
    );
  }
}
