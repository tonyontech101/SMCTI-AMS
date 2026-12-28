import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';

class _FakeAlertsApi implements StudentPortalApi {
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
  ) async => [
    {
      'event_title': 'Foundation Day',
      'event_type': 'Campus',
      'attended_at': '2026-12-12T07:42:00',
      'status': 'present',
      'points': 10,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async => [
    Announcement(
      type: 'change',
      title: 'Career Fair moved to Tuesday, 15 December',
      message: '9:00 AM at the Covered Court',
      eventTitle: 'Career Fair 2026',
      publishedAt: DateTime(2026, 12, 12, 8, 2),
    ),
    Announcement(
      type: 'reminder',
      title: 'Foundation Day in 1 hour',
      message: 'SMCT Gymnasium, Gate 2',
      eventTitle: 'Foundation Day',
      publishedAt: DateTime(2026, 12, 12, 6, 30),
    ),
    Announcement(
      type: 'change',
      title: 'Research Colloquium added',
      message: 'Thu 17 Dec, 1:00 PM, AVR Hall',
      eventTitle: 'Research Colloquium',
      publishedAt: DateTime(2026, 12, 11, 16, 15),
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
    testWidgets('Alerts screen fits $size and supports enlarged text', (
      tester,
    ) async {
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
                api: _FakeAlertsApi(),
                now: DateTime(2026, 12, 12, 8, 5),
                initialTab: 2,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Mark all read'), findsOneWidget);
        expect(find.byType(SvgPicture), findsWidgets);
      }
    });
  }

  testWidgets(
    'Alerts renders custom SVGs, groups New vs Earlier, filters categories, and marks all read',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _FakeAlertsApi(),
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New'), findsOneWidget);
      expect(find.text('Earlier'), findsOneWidget);
      expect(
        find.text('Career Fair moved to Tuesday, 15 December'),
        findsOneWidget,
      );
      expect(find.text("You're checked in"), findsOneWidget);
      expect(find.text('Foundation Day in 1 hour'), findsOneWidget);
      expect(find.text('Research Colloquium added'), findsOneWidget);
      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));
      expect(find.byType(SvgPicture), findsWidgets);

      // Filter by Memos
      await tester.tap(find.text('Memos'));
      await tester.pumpAndSettle();
      expect(
        find.text('Career Fair moved to Tuesday, 15 December'),
        findsOneWidget,
      );
      expect(find.text("You're checked in"), findsNothing);

      // Filter by Reminders
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(find.text('Foundation Day in 1 hour'), findsOneWidget);
      expect(find.text('Research Colloquium added'), findsNothing);

      // Filter by Attendance (scroll horizontal chips if needed)
      await tester.ensureVisible(find.text('Attendance'));
      await tester.tap(find.text('Attendance'));
      await tester.pumpAndSettle();
      expect(find.text("You're checked in"), findsOneWidget);

      // Back to All and Mark all read
      await tester.ensureVisible(find.text('All'));
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mark-all-read-button')));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsNothing);
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    },
  );

  testWidgets('Alerts shows dummy static entries when announcements are empty', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: _EmptyAnnouncementsApi(),
          now: DateTime(2026, 12, 12, 8, 5),
          initialTab: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Student Affairs, 8:02 AM'), findsOneWidget);
    expect(
      find.text('Career Fair moved to Tuesday, 15 December'),
      findsOneWidget,
    );
    expect(find.text("You're checked in"), findsOneWidget);
    expect(find.text('Foundation Day in 1 hour'), findsOneWidget);
    expect(find.text('Research Colloquium added'), findsOneWidget);
    expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));
  });
}

class _EmptyAnnouncementsApi extends _FakeAlertsApi {
  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      const [];
}
