import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';

class _FakeHomeApi implements StudentPortalApi {
  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String lastNamePassword,
  }) async => null;

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 17,
    'total_points': 42,
  };

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 1,
      'title': 'Foundation Day',
      'event_type': 'Campus Celebration',
      'points': 10,
      'event_date': '2026-12-12T08:00:00',
      'location': 'SMCT Gymnasium, Gate 2',
      'is_active': true,
    },
    {
      'id': 2,
      'title': 'Career Fair 2026',
      'event_type': 'Career',
      'points': 5,
      'event_date': '2026-12-15T09:00:00',
      'location': 'Main Auditorium',
      'is_active': true,
    },
    {
      'id': 3,
      'title': 'Research Colloquium',
      'event_type': 'Research',
      'points': 5,
      'event_date': '2026-12-17T13:00:00',
      'location': 'Science Hall',
      'is_active': true,
    },
  ];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async => [
    Announcement(
      type: 'tapout',
      title: 'Missing tap-out',
      message: 'Leadership Summit has no tap-out',
      eventTitle: 'Leadership Summit',
      publishedAt: DateTime(2026, 12, 12, 7, 30),
    ),
  ];

  @override
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  }) async {}
}

void main() {
  const student = Student(
    id: 1,
    studentNo: '2023-01542',
    fullName: 'Dela Cruz, Juan',
    programCode: 'BSCS',
    programName: 'Computer Science',
  );

  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets(
      'Home screen fits $size without Tap ID and supports enlarged text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                  padding: EdgeInsets.only(bottom: size.height > 800 ? 34 : 0),
                ),
                child: DashboardScreen(
                  student: student,
                  api: _FakeHomeApi(),
                  now: DateTime(2026, 12, 12, 7, 38),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Hi, Juan'), findsOneWidget);
          expect(find.text('Tap ID'), findsNothing);
          expect(find.text('Tap ID to check in'), findsNothing);
        }
      },
    );
  }

  testWidgets('Home screen shows live data, switches tabs, and omits Tap ID', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: _FakeHomeApi(),
          now: DateTime(2026, 12, 12, 7, 38),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi, Juan'), findsOneWidget);
    expect(find.text('Saturday, 12 December'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Foundation Day'), findsOneWidget);
    expect(find.text('SMCT Gymnasium, Gate 2'), findsOneWidget);
    expect(find.text('17 of 20 signed'), findsOneWidget);
    expect(find.text('Leadership Summit has no tap-out'), findsOneWidget);
    expect(find.text('Career Fair 2026'), findsNothing);
    expect(find.text('Research Colloquium'), findsNothing);

    // Explicitly verify neither Tap ID control is rendered.
    expect(find.textContaining('Tap ID'), findsNothing);

    expect(find.text('Alerts'), findsNothing);
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Institutional'), findsOneWidget);
    expect(find.textContaining('Tap ID'), findsNothing);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('header-alerts-button')));
    await tester.pumpAndSettle();
    expect(find.text('Missing tap-out'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Hi, Juan'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Dela Cruz, Juan'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(find.textContaining('Tap ID'), findsNothing);
  });

  testWidgets(
    'Home signed count and Profile attendance open the same student activity card',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(student: student, api: _ActivityCardApi()),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> openAndCheck(Finder link) async {
        await tester.ensureVisible(link);
        await tester.tap(link);
        await tester.pumpAndSettle();
        expect(find.text('Activity card'), findsOneWidget);
        expect(
          find.textContaining(student.studentNo, findRichText: true),
          findsOneWidget,
        );
        expect(find.text('Student Assembly'), findsOneWidget);
        expect(
          tester
              .widgetList<Table>(find.byType(Table))
              .map((table) => table.children.length),
          contains(20),
        );
        expect(find.text('07/31'), findsOneWidget);
        expect(find.text('13:04'), findsOneWidget);
        expect(find.text('Signature'), findsOneWidget);
        expect(find.text('✓'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await openAndCheck(find.text('1 of 20 signed'));
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await openAndCheck(find.byKey(const Key('profile-attendance-row')));
      expect(find.byKey(const Key('profile-attendance-row')), findsOneWidget);
    },
  );

  testWidgets('Home shows today only', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: _SingleEventHomeApi(),
          now: DateTime(2026, 12, 12, 7, 38),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Month'), findsNWidgets(2));
    expect(find.text('Checked in at 7:35 AM'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('12 Dec · 7:35 AM'), findsOneWidget);
    expect(find.textContaining('Last check-in:'), findsNothing);
    expect(find.text('Career Fair 2026'), findsNothing);
    expect(find.text('Research Colloquium'), findsNothing);
    expect(find.text('Basketball Finals'), findsNothing);
    expect(find.text('No more upcoming events scheduled yet.'), findsNothing);
  });

  testWidgets('Quiet day keeps calendar and activity card accessible', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: _SingleEventHomeApi(),
          now: DateTime(2026, 12, 13),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No campus events scheduled today.'), findsOneWidget);
    expect(find.text('My activity card'), findsOneWidget);
    expect(find.text('Needs attention'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Nutrition Month'), findsOneWidget);
    expect(find.text('12 Dec · 7:35 AM'), findsOneWidget);
    final demo = find.text('Demo · Missing tap-out');
    await tester.ensureVisible(demo);
    await tester.pumpAndSettle();
    await tester.tap(demo);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This example shows a check-in'),
      findsOneWidget,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View calendar'));
    await tester.tap(find.text('View calendar'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets(
    'Recent activity shows up to three latest check-ins and opens activity card',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _RecentActivityHomeApi(),
            now: DateTime(2026, 12, 13),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recent activity'), findsOneWidget);
      expect(find.textContaining('Last check-in:'), findsNothing);
      expect(find.text('Nutrition Month'), findsOneWidget);
      expect(find.text('12 Dec · 7:35 AM'), findsOneWidget);
      expect(find.text('Buwan ng Wika'), findsOneWidget);
      expect(find.text('28 Aug · 9:15 AM · Late'), findsOneWidget);
      expect(find.text('Student Assembly'), findsOneWidget);
      expect(find.text('31 Jul · 1:04 PM'), findsOneWidget);
      expect(find.text('Orientation Day'), findsNothing);
      expect(find.text('Missed Convocation'), findsNothing);

      final row = find.text('Nutrition Month');
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Activity card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _ActivityCardApi extends _FakeHomeApi {
  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 1,
    'total_points': 1,
  };

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [
    {
      'event_title': 'Student Assembly',
      'attended_at': '2026-07-31T13:04:00',
      'status': 'present',
      'points': 1,
    },
  ];
}

class _RecentActivityHomeApi extends _FakeHomeApi {
  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [];

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [
    {
      'event_title': 'Student Assembly',
      'attended_at': '2026-07-31T13:04:00',
      'status': 'present',
    },
    {
      'event_title': 'Orientation Day',
      'attended_at': '2026-06-15T08:00:00',
      'status': 'present',
    },
    {
      'event_title': 'Nutrition Month',
      'attended_at': '2026-12-12T07:35:00',
      'status': 'present',
    },
    {
      'event_title': 'Missed Convocation',
      'attended_at': '2026-11-10T10:00:00',
      'status': 'absent',
    },
    {
      'event_title': 'Buwan ng Wika',
      'attended_at': '2026-08-28T09:15:00',
      'status': 'late',
    },
  ];
}

class _SingleEventHomeApi extends _FakeHomeApi {
  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [
    {
      'event_id': 101,
      'event_title': 'Nutrition Month',
      'attended_at': '2026-12-12T07:35:00',
      'status': 'present',
    },
  ];
  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 101,
      'title': 'Nutrition Month',
      'event_type': 'Institutional',
      'points': 1,
      'event_date': '2026-12-12T08:00:00',
      'location': 'Wokwi Simulation',
      'is_active': true,
    },
  ];
}
