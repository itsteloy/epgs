import 'package:material_ui/material_ui.dart';

import '../models/attendance_status.dart';
import '../models/daily_record.dart';
import '../services/epgs_repository.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/employee_avatar.dart';

/// Daily Log History: month calendar with record dots, and the selected
/// day's designations/attendance below it. Searchable by employee/designation.
class DailyLogHistoryScreen extends StatefulWidget {
  const DailyLogHistoryScreen({
    super.key,
    required this.repository,
    required this.selectedDate,
    required this.onDateChanged,
    this.onOpenDate,
  });

  final EpgsRepository repository;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  /// Switches the dashboard to Daily Entry on [date] (tap a record row).
  final ValueChanged<DateTime>? onOpenDate;

  @override
  State<DailyLogHistoryScreen> createState() => _DailyLogHistoryScreenState();
}

class _DailyLogHistoryScreenState extends State<DailyLogHistoryScreen> {
  late DateTime _monthAnchor;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _monthAnchor = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      1,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(DailyLogHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateFormatter.isSameDay(oldWidget.selectedDate, widget.selectedDate)) {
      _monthAnchor = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
        1,
      );
    }
  }

  void _shiftMonth(int months) {
    setState(() {
      _monthAnchor = DateTime(
        _monthAnchor.year,
        _monthAnchor.month + months,
        1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // One scrollable page (calendar + search + records) so the layout can
    // never overflow vertically on short screens, large font scales, or
    // wide windows where the calendar would otherwise grow very tall.
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: StreamBuilder<Map<String, int>>(
          stream: widget.repository.watchRecordCountsForMonth(
            DateFormatter.monthKey(_monthAnchor),
          ),
          builder: (context, snap) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _calendar(snap.data ?? const {}),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search employee or designation…',
                    prefixIcon: Icon(
                      Icons.search,
                      color: AppColors.faintText,
                      size: 20,
                    ),
                  ),
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.trim()),
                ),
              ),
              _dayRecords(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar(Map<String, int> counts) {
    final year = _monthAnchor.year;
    final month = _monthAnchor.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // Mon=1..Sun=7
    final leadingBlanks = firstWeekday - 1;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left, color: AppColors.navy),
              ),
              Expanded(
                child: Text(
                  DateFormatter.formatMonth(_monthAnchor),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right, color: AppColors.navy),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var wd = 1; wd <= 7; wd++)
                Expanded(
                  child: Text(
                    DateFormatter.weekdayShort(wd),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.faintText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              childAspectRatio: 1.12,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final date = DateTime(year, month, day);
              final key = DateFormatter.dateKey(date);
              final count = counts[key] ?? 0;
              final selected = DateFormatter.isSameDay(
                date,
                widget.selectedDate,
              );
              final isToday = DateFormatter.isToday(date);

              return InkWell(
                customBorder: const CircleBorder(),
                onTap: () => widget.onDateChanged(date),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final diameter = constraints.maxWidth.clamp(28.0, 40.0);
                    return Center(
                      child: Container(
                        width: diameter,
                        height: diameter,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? AppColors.blue : Colors.transparent,
                          border: !selected && isToday
                              ? Border.all(color: AppColors.blue, width: 1.4)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? Colors.white
                                    : isToday
                                    ? AppColors.blue
                                    : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: count > 0
                                    ? (selected ? Colors.white : AppColors.blue)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _dayRecords() {
    return StreamBuilder<List<DailyRecord>>(
      stream: widget.repository.watchRecordsForDate(
        DateFormatter.dateKey(widget.selectedDate),
      ),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          );
        }
        if (snap.hasError) {
          return AppEmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load records',
            message: '${snap.error}',
          );
        }
        final all = snap.data ?? const <DailyRecord>[];
        final q = _searchQuery.toLowerCase();
        final records = q.isEmpty
            ? all
            : all
                  .where(
                    (r) =>
                        r.employeeName.toLowerCase().contains(q) ||
                        (r.designationName?.toLowerCase().contains(q) ??
                            false) ||
                        (r.assignedWork?.toLowerCase().contains(q) ?? false),
                  )
                  .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      DateFormatter.formatFull(widget.selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${records.length} record${records.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            if (records.isEmpty)
              AppEmptyState(
                icon: Icons.event_busy_outlined,
                title: q.isEmpty ? 'No records this day' : 'No matches',
                message: q.isEmpty
                    ? 'Designations and attendance for this date have not been logged yet.'
                    : 'No employee or designation matches “$_searchQuery”.',
                actionLabel: q.isEmpty && widget.onOpenDate != null
                    ? 'Open Daily Entry'
                    : null,
                onAction: q.isEmpty
                    ? () => widget.onOpenDate?.call(widget.selectedDate)
                    : null,
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                itemCount: records.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _recordRow(records[i]),
              ),
          ],
        );
      },
    );
  }

  Widget _recordRow(DailyRecord record) {
    final (fg, bg) = switch (record.status) {
      AttendanceStatus.present => (AppColors.present, AppColors.presentBg),
      AttendanceStatus.late => (AppColors.late, AppColors.lateBg),
      AttendanceStatus.absent => (AppColors.absent, AppColors.absentBg),
      null => (AppColors.faintText, const Color(0xFFEDF2F7)),
    };
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: widget.onOpenDate == null
          ? null
          : () => widget.onOpenDate!(widget.selectedDate),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            EmployeeAvatar(name: record.employeeName, radius: 19),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.employeeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      record.designationName ?? 'No designation',
                      if (record.assignedWork != null) record.assignedWork!,
                    ].join('  •  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                record.status?.label ?? 'Unmarked',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
