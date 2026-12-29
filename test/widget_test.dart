import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:employee_performance_grading_system/main.dart';
import 'package:employee_performance_grading_system/models/attendance_status.dart';
import 'package:employee_performance_grading_system/models/daily_record.dart';
import 'package:employee_performance_grading_system/models/employee.dart';
import 'package:employee_performance_grading_system/services/in_memory_epgs_repository.dart';
import 'package:employee_performance_grading_system/utils/date_formatter.dart';

Future<void> pumpAtSize(
  WidgetTester tester,
  Size size, {
  InMemoryEpgsRepository? repository,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  addTearDown(tester.view.resetDevicePixelRatio);
  // UniqueKey forces a fresh Navigator/tree for each pumped size.
  await tester.pumpWidget(
    MyApp(key: UniqueKey(), repository: repository ?? InMemoryEpgsRepository()),
  );
  await tester.pumpAndSettle();
}

const _juan = Employee(
  id: 'emp-1',
  name: 'Juan Dela Cruz',
  designationId: 'seed-0',
  designationName: 'Pump Technician',
  assignedWork: 'Pump installation',
);
const _maria = Employee(
  id: 'emp-2',
  name: 'Maria Santos',
  designationId: 'seed-1',
  designationName: 'Helper',
  assignedWork: 'Maintenance',
);

void main() {
  group('date + model units', () {
    test('dateKey zero-pads local date', () {
      expect(DateFormatter.dateKey(DateTime(2026, 12, 5)), '2026-12-05');
      expect(DateFormatter.monthKey(DateTime(2026, 12, 5)), '2026-12');
    });

    test('employee initials', () {
      expect(_juan.initials, 'JC');
      expect(const Employee(id: 'x', name: 'Maria').initials, 'M');
    });
  });

  testWidgets('front page renders the mockup content', (tester) async {
    await pumpAtSize(tester, const Size(390, 844));

    expect(find.text('Employee\nPerformance\nSystem'), findsOneWidget);
    expect(find.text('DAILY DESIGNATION & GRADING'), findsOneWidget);
    expect(find.text('MDSPII \u2022 OPERATIONS DIVISION'), findsOneWidget);
    expect(find.text('Operations Head Portal'), findsOneWidget);
    expect(find.text('Enter Dashboard'), findsOneWidget);
    expect(
      find.text('Tap to view today\'s workforce assignments and grading logs'),
      findsOneWidget,
    );
    expect(find.byType(Image), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Enter Dashboard opens Daily Entry (empty state)', (
    tester,
  ) async {
    await pumpAtSize(tester, const Size(390, 844));

    await tester.tap(find.text('Enter Dashboard'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Daily Entry'), findsOneWidget);
    expect(find.text('No employees yet'), findsOneWidget);
    expect(find.text('Add employee'), findsWidgets);
  });

  testWidgets(
    'daily entry: attendance auto-saves with profile designation snapshot, '
    'Absent clears it',
    (tester) async {
      final repo = InMemoryEpgsRepository(employees: const [_juan, _maria]);
      await pumpAtSize(tester, const Size(390, 844), repository: repo);

      await tester.tap(find.text('Enter Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
      expect(find.text('Maria Santos'), findsOneWidget);
      // Designations come read-only from the employee profiles.
      expect(find.text('Pump Technician'), findsOneWidget);
      expect(find.text('Helper'), findsOneWidget);
      // Work assigned from the profiles.
      expect(find.text('Pump installation'), findsOneWidget);
      expect(find.text('Maintenance'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String?>), findsNothing);

      // Juan: Present. Maria: Late.
      await tester.tap(find.text('Present').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Late').last);
      await tester.pumpAndSettle();

      final today = DateFormatter.dateKey(DateTime.now());
      DailyRecord recordFor(String id) =>
          repo.recordsSnapshot.singleWhere((r) => r.employeeId == id);

      expect(recordFor('emp-1').dateKey, today);
      expect(recordFor('emp-1').status, AttendanceStatus.present);
      expect(recordFor('emp-1').designationName, 'Pump Technician');
      expect(recordFor('emp-1').assignedWork, 'Pump installation');
      expect(recordFor('emp-2').status, AttendanceStatus.late);
      expect(recordFor('emp-2').designationName, 'Helper');

      // Juan: Absent clears the designation snapshot.
      await tester.tap(find.text('Absent').first);
      await tester.pumpAndSettle();

      expect(recordFor('emp-1').status, AttendanceStatus.absent);
      expect(recordFor('emp-1').designationId, isNull);
      expect(recordFor('emp-1').designationName, isNull);
      expect(recordFor('emp-1').assignedWork, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('employees tab: add employee appears in directory', (
    tester,
  ) async {
    final repo = InMemoryEpgsRepository();
    await pumpAtSize(tester, const Size(390, 844), repository: repo);

    await tester.tap(find.text('Enter Dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Employees'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add employee').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Employee name'),
      'Ana Reyes',
    );

    // Pick "Driver" in the form's designation dropdown.
    await tester.tap(find.text('No designation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Driver').last);
    await tester.pumpAndSettle();

    // Work assigned.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. Pump installation'),
      'Water well drilling',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Reyes'), findsOneWidget);
    expect(repo.employeesSnapshot.single.designationId, 'seed-2');
    expect(repo.employeesSnapshot.single.designationName, 'Driver');
    expect(repo.employeesSnapshot.single.assignedWork, 'Water well drilling');
    expect(repo.recordsSnapshot, isEmpty);
  });

  testWidgets(
    'edit employee dialog does not overflow when the keyboard is up',
    (tester) async {
      final repo = InMemoryEpgsRepository(employees: const [_juan]);
      await pumpAtSize(tester, const Size(390, 844), repository: repo);

      await tester.tap(find.text('Enter Dashboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Employees'));
      await tester.pumpAndSettle();

      // Simulate the on-screen keyboard eating 420px of the height.
      tester.view.viewInsets = const FakeViewPadding(bottom: 420);
      addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
      await tester.pump();

      await tester.tap(find.byTooltip('Edit employee'));
      await tester.pumpAndSettle();

      expect(find.text('Edit employee'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('history tab shows the current month calendar', (tester) async {
    final repo = InMemoryEpgsRepository(
      employees: const [_juan],
      records: [
        DailyRecord(
          dateKey: DateFormatter.dateKey(DateTime.now()),
          employeeId: _juan.id,
          employeeName: _juan.name,
          designationId: 'seed-0',
          designationName: 'Pump Technician',
          status: AttendanceStatus.present,
        ),
      ],
    );
    await pumpAtSize(tester, const Size(390, 844), repository: repo);

    await tester.tap(find.text('Enter Dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(
      find.text(DateFormatter.formatMonth(DateTime.now())),
      findsOneWidget,
    );
    expect(find.text('Juan Dela Cruz'), findsOneWidget);
    expect(find.text('Pump Technician'), findsOneWidget);
  });

  testWidgets('no layout overflow at common screen sizes', (tester) async {
    final repo = InMemoryEpgsRepository(employees: const [_juan, _maria]);
    for (final size in [
      const Size(320, 568),
      const Size(390, 640),
      const Size(390, 844),
      const Size(800, 600),
      const Size(800, 1200),
      const Size(1280, 800),
    ]) {
      await pumpAtSize(tester, size, repository: repo);
      expect(
        tester.takeException(),
        isNull,
        reason: 'front page overflow at $size',
      );
      await tester.tap(find.text('Enter Dashboard'));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'daily entry overflow at $size',
      );

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'history overflow at $size',
      );

      await tester.tap(find.text('Employees'));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'employees overflow at $size',
      );
    }
  });
}
