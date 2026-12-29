import 'package:material_ui/material_ui.dart';

import '../models/attendance_status.dart';
import '../theme/app_theme.dart';

/// Present / Late / Absent segmented selector with soft status tints.
class AttendanceSelector extends StatelessWidget {
  const AttendanceSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final AttendanceStatus? value;
  final ValueChanged<AttendanceStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5FA),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (final status in AttendanceStatus.values)
            Expanded(child: _segment(context, status)),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, AttendanceStatus status) {
    final selected = value == status;
    final (fg, bg) = switch (status) {
      AttendanceStatus.present => (AppColors.present, AppColors.presentBg),
      AttendanceStatus.late => (AppColors.late, AppColors.lateBg),
      AttendanceStatus.absent => (AppColors.absent, AppColors.absentBg),
    };
    final icon = switch (status) {
      AttendanceStatus.present => Icons.check,
      AttendanceStatus.late => Icons.schedule,
      AttendanceStatus.absent => Icons.close,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        selected: selected,
        button: true,
        label: status.label,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onChanged(status),
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: selected ? bg : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? fg : AppColors.faintText,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    status.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? fg : AppColors.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
