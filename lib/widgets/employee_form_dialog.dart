import 'package:material_ui/material_ui.dart';

import '../models/designation.dart';
import '../theme/app_theme.dart';

/// Result of the employee form: name + chosen standing designation.
/// Work assigned is set per day in Daily Entry, not here.
class EmployeeFormResult {
  const EmployeeFormResult({
    required this.name,
    required this.designationId,
    required this.designationName,
  });

  final String name;
  final String? designationId;
  final String? designationName;
}

/// Add/edit employee dialog: name field + designation dropdown.
/// Designation is optional ("No designation" when none is picked).
Future<EmployeeFormResult?> showEmployeeFormDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required List<Designation> designations,
  String initialName = '',
  String? initialDesignationId,
  String? initialDesignationName,
}) {
  return showDialog<EmployeeFormResult>(
    context: context,
    builder: (_) => _EmployeeFormDialog(
      title: title,
      confirmLabel: confirmLabel,
      designations: designations,
      initialName: initialName,
      initialDesignationId: initialDesignationId,
      initialDesignationName: initialDesignationName,
    ),
  );
}

class _EmployeeFormDialog extends StatefulWidget {
  const _EmployeeFormDialog({
    required this.title,
    required this.confirmLabel,
    required this.designations,
    required this.initialName,
    required this.initialDesignationId,
    required this.initialDesignationName,
  });

  final String title;
  final String confirmLabel;
  final List<Designation> designations;
  final String initialName;
  final String? initialDesignationId;
  final String? initialDesignationName;

  @override
  State<_EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<_EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String? _designationId;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName;
    _designationId = widget.initialDesignationId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Designation? get _selectedDesignation {
    for (final d in widget.designations) {
      if (d.id == _designationId) return d;
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final designation = _selectedDesignation;
    Navigator.of(context).pop(
      EmployeeFormResult(
        name: _nameController.text.trim(),
        designationId: designation?.id,
        designationName: designation?.name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // If the employee's saved designation was deleted from the list, keep
    // showing its snapshot name as a selectable entry.
    final items = [...widget.designations];
    final hasOrphan =
        _designationId != null &&
        _selectedDesignation == null &&
        widget.initialDesignationName != null;
    if (hasOrphan) {
      items.insert(
        0,
        Designation(
          id: _designationId!,
          name: widget.initialDesignationName!,
          sortOrder: -1,
        ),
      );
    }

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        widget.title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      // Scrollable so the dialog never overflows when the keyboard is up
      // or the screen is short.
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Employee name'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                initialValue: _designationId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Designation',
                  prefixIcon: Icon(
                    Icons.badge_outlined,
                    color: AppColors.blue,
                    size: 20,
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'No designation',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final d in items)
                    DropdownMenuItem<String?>(
                      value: d.id,
                      child: Text(d.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _designationId = value),
              ),
              const SizedBox(height: 6),
              const Text(
                'Shown automatically in Daily Entry. Work assigned is '
                'set per day in Daily Entry.',
                style: TextStyle(fontSize: 12, color: AppColors.faintText),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.mutedText),
          ),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
