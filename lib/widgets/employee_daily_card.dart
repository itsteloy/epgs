import 'package:material_ui/material_ui.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../models/employee.dart';
import '../theme/app_theme.dart';
import 'attendance_selector.dart';
import 'employee_avatar.dart'; // for AppCard

/// One compact employee row on the Daily Entry screen.
///
/// The designation is the employee's standing assignment from the Employees
/// tab, shown read-only here. Work assigned is per-day: it comes from this
/// day's record, and tapping the name/subtitle area ([onWorkTap]) opens the
/// editor for it. Absent days save neither. Attendance and work edits
/// auto-save a snapshot into the daily record.
class EmployeeDailyCard extends StatelessWidget {
  const EmployeeDailyCard({
    super.key,
    required this.employee,
    required this.record,
    required this.isSaving,
    required this.onStatusChanged,
    this.onWorkTap,
  });

  final Employee employee;
  final DailyRecord? record;
  final bool isSaving;
  final ValueChanged<AttendanceStatus> onStatusChanged;

  /// Opens the per-day work-assigned editor. Null/absent = not tappable.
  final VoidCallback? onWorkTap;

  @override
  Widget build(BuildContext context) {
    final status = record?.status;
    final isAbsent = status == AttendanceStatus.absent;
    final isComplete = record?.isComplete ?? false;
    final hasDesignation =
        !isAbsent && (employee.designationName?.trim().isNotEmpty ?? false);
    final canEditWork = !isAbsent && onWorkTap != null;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  button: canEditWork,
                  label: canEditWork
                      ? 'Edit work assigned for ${employee.name}'
                      : null,
                  child: InkWell(
                    onTap: canEditWork ? onWorkTap : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _subtitle(isAbsent, hasDesignation, canEditWork),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _trailingIndicator(isSaving, isComplete),
            ],
          ),
          const SizedBox(height: 8),
          AttendanceSelector(value: status, onChanged: onStatusChanged),
        ],
      ),
    );
  }

  /// Designation (absolute, from the profile) · that day's work assigned
  /// (from the record). Absent days show neither; a missing designation
  /// keeps the Employees-tab hint, and missing work invites a tap to add it.
  Widget _subtitle(bool isAbsent, bool hasDesignation, bool canEditWork) {
    final workLabel = isAbsent ? '' : (record?.assignedWork?.trim() ?? '');
    final hasWork = workLabel.isNotEmpty;

    final Widget label;
    if (isAbsent) {
      label = const Text(
        'Absent — no designation',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: AppColors.mutedText,
        ),
      );
    } else {
      final designationSpan = TextSpan(
        text: hasDesignation
            ? employee.designationName!
            : 'No designation assigned',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: hasDesignation ? FontWeight.w600 : FontWeight.w500,
          color: hasDesignation ? AppColors.navy : AppColors.mutedText,
        ),
      );
      final workSpan = TextSpan(
        text: hasWork ? workLabel : 'No work assigned — tap to add',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: hasWork ? AppColors.mutedText : AppColors.faintText,
        ),
      );
      label = Text.rich(
        TextSpan(
          children: [
            designationSpan,
            const TextSpan(
              text: ' · ',
              style: TextStyle(fontSize: 12.5, color: AppColors.faintText),
            ),
            workSpan,
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final showWarning = !isAbsent && !hasDesignation;
    if (!showWarning && !canEditWork) return label;
    return Row(
      children: [
        Expanded(child: label),
        if (canEditWork) ...[
          const SizedBox(width: 6),
          const Icon(Icons.edit_outlined, size: 13, color: AppColors.faintText),
        ],
        if (showWarning) ...[
          const SizedBox(width: 6),
          const Tooltip(
            message: 'Set this employee\'s designation in the Employees tab',
            child: Icon(Icons.info_outline, size: 14, color: AppColors.late),
          ),
        ],
      ],
    );
  }

  Widget _trailingIndicator(bool saving, bool complete) {
    if (saving) {
      return const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
      );
    }
    if (complete) {
      return const Tooltip(
        message: 'Saved',
        child: Icon(Icons.check_circle, size: 18, color: AppColors.present),
      );
    }
    return const Tooltip(
      message: 'Incomplete',
      child: Icon(Icons.help_outline, size: 18, color: AppColors.late),
    );
  }
}
