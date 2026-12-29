import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Per-day work-assignment editor for one Daily Entry card.
///
/// Resolves with the trimmed work text on Save (empty string = clear the
/// day's work), or null when cancelled. The employee's designation is shown
/// read-only as context — it is set in the Employees tab, never here.
Future<String?> showWorkAssignedDialog(
  BuildContext context, {
  required String employeeName,
  String? designationName,
  String initialValue = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _WorkAssignedDialog(
      employeeName: employeeName,
      designationName: designationName,
      initialValue: initialValue,
    ),
  );
}

class _WorkAssignedDialog extends StatefulWidget {
  const _WorkAssignedDialog({
    required this.employeeName,
    required this.designationName,
    required this.initialValue,
  });

  final String employeeName;
  final String? designationName;
  final String initialValue;

  @override
  State<_WorkAssignedDialog> createState() => _WorkAssignedDialogState();
}

class _WorkAssignedDialogState extends State<_WorkAssignedDialog> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialValue;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final designation = widget.designationName?.trim();
    final contextLine = (designation == null || designation.isEmpty)
        ? widget.employeeName
        : '${widget.employeeName} · $designation';

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Work assigned',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      // Scrollable so the dialog never overflows when the keyboard is up
      // or the screen is short.
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              contextLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Work assigned',
                hintText: 'e.g. Pump installation',
                prefixIcon: Icon(
                  Icons.work_outline,
                  color: AppColors.blue,
                  size: 20,
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 6),
            const Text(
              'Applies to this day only.',
              style: TextStyle(fontSize: 12, color: AppColors.faintText),
            ),
          ],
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
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
