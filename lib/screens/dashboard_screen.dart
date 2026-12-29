import 'package:material_ui/material_ui.dart';

import '../services/epgs_repository.dart';
import '../utils/date_formatter.dart';
import 'daily_entry_screen.dart';
import 'daily_log_history_screen.dart';
import 'employee_directory_screen.dart';

/// Operations Head workspace shell: Daily Entry · History · Employees.
/// Bottom navigation on phones, navigation rail on wider screens.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.repository});

  final EpgsRepository repository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;
  late DateTime _entryDate;

  static const _titles = ['Daily Entry', 'History', 'Employees'];
  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.today_outlined),
      selectedIcon: Icon(Icons.today),
      label: 'Daily Entry',
    ),
    NavigationDestination(
      icon: Icon(Icons.calendar_month_outlined),
      selectedIcon: Icon(Icons.calendar_month),
      label: 'History',
    ),
    NavigationDestination(
      icon: Icon(Icons.people_outline),
      selectedIcon: Icon(Icons.people),
      label: 'Employees',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entryDate = DateFormatter.today();
  }

  void _openDate(DateTime date) {
    setState(() {
      _entryDate = date;
      _index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DailyEntryScreen(
        repository: widget.repository,
        date: _entryDate,
        onDateChanged: (date) => setState(() => _entryDate = date),
        onAddEmployeeRequest: () => setState(() => _index = 2),
      ),
      DailyLogHistoryScreen(
        repository: widget.repository,
        selectedDate: _entryDate,
        onDateChanged: (date) => setState(() => _entryDate = date),
        onOpenDate: _openDate,
      ),
      EmployeeDirectoryScreen(repository: widget.repository),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_index]),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: const Color(0xFFE3EDF6)),
            ),
          ),
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      destinations: _destinations
                          .map(
                            (d) => NavigationRailDestination(
                              icon: d.icon,
                              selectedIcon: d.selectedIcon,
                              label: Text(d.label),
                            ),
                          )
                          .toList(),
                    ),
                    const VerticalDivider(width: 1, color: Color(0xFFE3EDF6)),
                    Expanded(
                      child: IndexedStack(index: _index, children: pages),
                    ),
                  ],
                )
              : IndexedStack(index: _index, children: pages),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: _destinations,
                ),
        );
      },
    );
  }
}
