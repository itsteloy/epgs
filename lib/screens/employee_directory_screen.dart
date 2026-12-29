import 'package:material_ui/material_ui.dart';

import '../models/designation.dart';
import '../models/employee.dart';
import '../services/epgs_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/employee_avatar.dart';
import '../widgets/employee_form_dialog.dart';
import '../widgets/name_form_dialog.dart';

/// Minimal Phase-1 directory: add/edit/remove employees and maintain the
/// designation list used by Daily Entry.
class EmployeeDirectoryScreen extends StatefulWidget {
  const EmployeeDirectoryScreen({super.key, required this.repository});

  final EpgsRepository repository;

  @override
  State<EmployeeDirectoryScreen> createState() =>
      _EmployeeDirectoryScreenState();
}

class _EmployeeDirectoryScreenState extends State<EmployeeDirectoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Designation>> _loadDesignations() async {
    try {
      return await widget.repository.watchDesignations().first;
    } catch (_) {
      return const [];
    }
  }

  Designation? _designationById(List<Designation> designations, String? id) {
    for (final d in designations) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> _addEmployee() async {
    final designations = await _loadDesignations();
    if (!mounted) return;
    final result = await showEmployeeFormDialog(
      context,
      title: 'Add employee',
      confirmLabel: 'Add',
      designations: designations,
    );
    if (result != null && mounted) {
      await widget.repository.addEmployee(
        result.name,
        designation: _designationById(designations, result.designationId),
        assignedWork: result.assignedWork,
      );
    }
  }

  Future<void> _editEmployee(Employee employee) async {
    final designations = await _loadDesignations();
    if (!mounted) return;
    final result = await showEmployeeFormDialog(
      context,
      title: 'Edit employee',
      confirmLabel: 'Save',
      designations: designations,
      initialName: employee.name,
      initialDesignationId: employee.designationId,
      initialDesignationName: employee.designationName,
      initialAssignedWork: employee.assignedWork,
    );
    if (result != null && mounted) {
      await widget.repository.updateEmployee(
        employee.copyWith(
          name: result.name,
          designationId: result.designationId,
          designationName: result.designationName,
          clearDesignation: result.designationId == null,
          assignedWork: result.assignedWork,
          clearAssignedWork: result.assignedWork == null,
        ),
      );
    }
  }

  Future<void> _deleteEmployee(Employee employee) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove employee?',
      message:
          '${employee.name} will be removed from the directory. '
          'Past daily records stay in History.',
      confirmLabel: 'Remove',
    );
    if (confirmed && mounted) {
      await widget.repository.deleteEmployee(employee.id);
    }
  }

  Future<void> _addDesignation() async {
    final name = await showNameFormDialog(
      context,
      title: 'Add designation',
      hint: 'e.g. Plumber',
      confirmLabel: 'Add',
    );
    if (name != null && mounted) await widget.repository.addDesignation(name);
  }

  Future<void> _deleteDesignation(Designation designation) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove designation?',
      message:
          '${designation.name} will no longer be selectable. '
          'Past records keep the designation name.',
      confirmLabel: 'Remove',
    );
    if (confirmed && mounted) {
      await widget.repository.deleteDesignation(designation.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionHeader(
                title: 'Employees',
                action: FilledButton.icon(
                  onPressed: _addEmployee,
                  icon: const Icon(Icons.person_add_alt_1, size: 18),
                  label: const Text('Add employee'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search employees…',
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColors.faintText,
                    size: 20,
                  ),
                ),
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim()),
              ),
              const SizedBox(height: 14),
              StreamBuilder<List<Employee>>(
                stream: widget.repository.watchEmployees(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.blue),
                      ),
                    );
                  }
                  if (snap.hasError) {
                    return AppEmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Could not load employees',
                      message: '${snap.error}',
                    );
                  }
                  final employees = snap.data ?? const <Employee>[];
                  final q = _searchQuery.toLowerCase();
                  final visible = q.isEmpty
                      ? employees
                      : employees
                            .where((e) => e.name.toLowerCase().contains(q))
                            .toList();
                  if (employees.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.people_outline,
                      title: 'No employees yet',
                      message: 'Tap “Add employee” to build your team list.',
                      actionLabel: 'Add employee',
                      onAction: _addEmployee,
                    );
                  }
                  if (visible.isEmpty) {
                    return const AppEmptyState(
                      icon: Icons.search_off,
                      title: 'No matches',
                      message: 'No employee matches your search.',
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _employeeRow(visible[i]),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              _sectionHeader(
                title: 'Designations',
                action: OutlinedButton.icon(
                  onPressed: _addDesignation,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<Designation>>(
                stream: widget.repository.watchDesignations(),
                builder: (context, snap) {
                  final designations = snap.data ?? const <Designation>[];
                  if (designations.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No designations yet.',
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                    );
                  }
                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < designations.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: AppColors.cardBorder,
                            ),
                          ListTile(
                            leading: const Icon(
                              Icons.badge_outlined,
                              color: AppColors.blue,
                              size: 20,
                            ),
                            title: Text(
                              designations[i].name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Remove designation',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.absent,
                                size: 20,
                              ),
                              onPressed: () =>
                                  _deleteDesignation(designations[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader({required String title, required Widget action}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
        action,
      ],
    );
  }

  Widget _employeeRow(Employee employee) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          EmployeeAvatar(name: employee.name, radius: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employee.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                if (employee.designationName != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blue.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      employee.designationName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blue,
                      ),
                    ),
                  )
                else
                  const Text(
                    'No designation set',
                    style: TextStyle(fontSize: 12, color: AppColors.faintText),
                  ),
                if (employee.assignedWork != null) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.work_outline,
                        size: 13,
                        color: AppColors.faintText,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          employee.assignedWork!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit employee',
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.mutedText,
              size: 20,
            ),
            onPressed: () => _editEmployee(employee),
          ),
          IconButton(
            tooltip: 'Remove employee',
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.absent,
              size: 20,
            ),
            onPressed: () => _deleteEmployee(employee),
          ),
        ],
      ),
    );
  }
}
