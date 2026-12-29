import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:employee_performance_grading_system/main.dart';
import 'package:employee_performance_grading_system/models/attendance_status.dart';
import 'package:employee_performance_grading_system/models/daily_record.dart';
import 'package:employee_performance_grading_system/models/employee.dart';
import 'package:employee_performance_grading_system/services/in_memory_epgs_repository.dart';
import 'package:employee_performance_grading_system/utils/date_formatter.dart';
import 'package:employee_performance_grading_system/utils/sequential_id.dart';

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
  id: '001',
  name: 'Juan Dela Cruz',
  designationId: '001',
  designationName: 'Pump Technician',
);
const _maria = Employee(
  id: '002',
  name: 'Maria Santos',
  designationId: '002',
  designationName: 'Helper',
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

    test('sequential ids are zero-padded and grow past 999', () {
      expect(sequentialDocId(1), '001');
      expect(sequentialDocId(42), '042');
      expect(sequentialDocId(1000), '1000');
      expect(
        maxSequentialValue(['001', 'aB3xK9', '010', '2026-01-01_001']),
        10,
      );
      expect(maxSequentialValue(const []), 0);
    });

    test('in-memory repo allocates sequential ids, never reuses', () async {
      final repo = InMemoryEpgsRepository(employees: const [_juan]);
      addTearDown(repo.dispose);

      await repo.addEmployee('Ana Reyes');
      expect(
        repo.employeesSnapshot.singleWhere((e) => e.name == 'Ana Reyes').id,
        '002',
      );

      await repo.deleteEmployee('002');
      await repo.addEmployee('Ben Cruz');
      expect(
        repo.employeesSnapshot.singleWhere((e) => e.name == 'Ben Cruz').id,
        '003',
      );

      // Seed designations are 001-003, so the next one is 004.
      await repo.addDesignation('Plumber');
      final designations = await repo.watchDesignations().first;
      expect(designations.singleWhere((d) => d.name == 'Plumber').id, '004');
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
    'daily entry: auto-loads employees, per-day work modal, attendance '
    'auto-saves profile designation snapshot, Absent clears it',
    (tester) async {
      final repo = InMemoryEpgsRepository(employees: const [_juan, _maria]);
      await pumpAtSize(tester, const Size(390, 844), repository: repo);

      await tester.tap(find.text('Enter Dashboard'));
      await tester.pumpAndSettle();
      // All Employees-tab profiles load automatically, designation-only.
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
      expect(find.text('Maria Santos'), findsOneWidget);
      expect(
        find.text('Pump Technician · No work assigned — tap to add'),
        findsOneWidget,
      );
      expect(
        find.text('Helper · No work assigned — tap to add'),
        findsOneWidget,
      );
      // Designation is absolute here: no picker in Daily Entry.
      expect(find.byType(DropdownButtonFormField<String?>), findsNothing);

      final today = DateFormatter.dateKey(DateTime.now());
      DailyRecord recordFor(String id) =>
          repo.recordsSnapshot.singleWhere((r) => r.employeeId == id);

      // Tap Juan's card -> work modal for that day only.
      await tester.tap(find.text('Juan Dela Cruz'));
      await tester.pumpAndSettle();
      expect(find.text('Work assigned'), findsWidgets);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Pump installation',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(recordFor('001').assignedWork, 'Pump installation');
      expect(recordFor('001').status, isNull);
      expect(recordFor('001').designationName, 'Pump Technician');
      // Profile untouched: work lives on the day's record only.
      expect(repo.employeesSnapshot.singleWhere((e) => e.id == '001'), _juan);
      expect(find.text('Pump Technician · Pump installation'), findsOneWidget);

      // Juan: Present (must preserve the edited work). Maria: Late.
      await tester.tap(find.text('Present').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Late').last);
      await tester.pumpAndSettle();

      expect(recordFor('001').dateKey, today);
      expect(recordFor('001').status, AttendanceStatus.present);
      expect(recordFor('001').designationName, 'Pump Technician');
      expect(recordFor('001').assignedWork, 'Pump installation');
      expect(recordFor('002').status, AttendanceStatus.late);
      expect(recordFor('002').designationName, 'Helper');
      expect(recordFor('002').assignedWork, isNull);

      // Juan: Absent clears the designation snapshot.
      await tester.tap(find.text('Absent').first);
      await tester.pumpAndSettle();

      expect(recordFor('001').status, AttendanceStatus.absent);
      expect(recordFor('001').designationId, isNull);
      expect(recordFor('001').designationName, isNull);
      expect(recordFor('001').assignedWork, isNull);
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
    // Work assigned is no longer set from the Employees tab.
    expect(find.text('Work assigned (optional)'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Employee name'),
      'Ana Reyes',
    );

    // Pick "Driver" in the form's designation dropdown.
    await tester.tap(find.text('No designation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Driver').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Reyes'), findsOneWidget);
    expect(repo.employeesSnapshot.single.designationId, '003');
    expect(repo.employeesSnapshot.single.designationName, 'Driver');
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
      // Work assigned is edited per-day in Daily Entry, not here.
      expect(find.text('Work assigned (optional)'), findsNothing);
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
          designationId: '001',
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
