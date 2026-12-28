import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/event_detail/event_detail_screen.dart';

class _StubPortalApi implements StudentPortalApi {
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
  ) async => const [];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 1,
      'title': 'Foundation Day',
      'event_type': 'Institutional',
      'points': 10,
      'event_date': '2026-12-12T08:00:00',
      'location': 'SMCT Gymnasium, Gate 2',
      'is_active': true,
    },
    {
      'id': 2,
      'title': 'Career Fair 2026',
      'event_type': 'Academic',
      'points': 5,
      'event_date': '2026-12-15T09:00:00',
      'location': 'Covered Court',
      'is_active': true,
    },
  ];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      const [];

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
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('Event detail fits $size with enlarged text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: const EventDetailScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Foundation Day 2026\nGrand Opening'), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);
      }
    });
  }

  testWidgets('Event detail renders dummy event fields and back returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const EventDetailScreen(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    for (final text in [
      'Required',
      'Institutional',
      'Foundation Day 2026\nGrand Opening',
      'Tap in',
      '7:30 AM',
      'Late after 8:00',
      'Tap out',
      '11:30 AM',
      'Closes at 12:00',
      'Saturday, 12 December',
      'Date',
      'SMCT Gymnasium, Gate 2',
      'Venue',
      'Official SMCT uniform',
      'What to wear',
      'Office of Student Affairs',
      'Organizer',
      'Register',
    ]) {
      expect(find.text(text), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('Tapping event cards on Home and Events opens EventDetailScreen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: _StubPortalApi(),
          now: DateTime(2026, 12, 12, 7, 38),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Home tab: hero event card opens EventDetailScreen.
    await tester.tap(find.text('Foundation Day'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailScreen), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailScreen), findsNothing);

    // Home tab: coming-up event row opens EventDetailScreen.
    await tester.tap(find.text('Career Fair 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    // Events tab: tapping an event card opens EventDetailScreen.
    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Career Fair 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailScreen), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailScreen), findsNothing);
  });
}
