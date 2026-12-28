import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';

class _FakeEventsApi implements StudentPortalApi {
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
      'event_title': 'Foundation Day Opening',
      'event_type': 'Institutional',
      'attended_at': '2026-12-12T07:42:00',
      'status': 'present',
      'points': 10,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 1,
      'title': 'Foundation Day Opening',
      'event_type': 'Institutional',
      'points': 10,
      'event_date': '2026-12-12T08:00:00',
      'end_time': '2026-12-12T12:00:00',
      'location': 'SMCT Gymnasium',
      'is_active': true,
      'is_required': true,
    },
    {
      'id': 2,
      'title': 'Career Fair 2026',
      'event_type': 'Academic',
      'points': 5,
      'event_date': '2026-12-15T09:00:00',
      'location': 'Covered Court',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 3,
      'title': 'Basketball Finals',
      'event_type': 'Sports',
      'points': 5,
      'event_date': '2026-12-16T15:00:00',
      'location': 'Gym Court A',
      'is_active': true,
      'is_required': false,
    },
    {
      'id': 4,
      'title': 'Research Colloquium',
      'event_type': 'Academic',
      'points': 5,
      'event_date': '2026-12-17T13:00:00',
      'location': 'AVR Hall',
      'is_active': true,
      'is_required': false,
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
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets(
      'Events screen fits $size without Tap ID and supports enlarged text',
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
                  api: _FakeEventsApi(),
                  now: DateTime(2026, 12, 12, 8, 5),
                  initialTab: 1,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('December 2026'), findsOneWidget);
          expect(find.textContaining('Tap ID'), findsNothing);
        }
      },
    );
  }

  testWidgets(
    'Events screen renders timeline, featured badges, category/search/status filters, and reminder toggle',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _FakeEventsApi(),
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header, category chips, month & semester, and timeline events.
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Institutional'), findsOneWidget);
      expect(find.text('Academic'), findsOneWidget);
      expect(find.text('Sports'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('1st semester'), findsOneWidget);

      // Featured card badges & schedule.
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Checked in 7:42 AM'), findsOneWidget);
      expect(find.text('Required'), findsOneWidget);
      expect(find.text('Foundation Day Opening'), findsOneWidget);
      expect(find.text('SMCT Gymnasium, until 12:00 PM'), findsOneWidget);

      // Standard timeline cards.
      expect(find.text('Career Fair 2026'), findsOneWidget);
      expect(find.text('9:00 AM, Covered Court'), findsOneWidget);
      expect(find.text('Basketball Finals'), findsOneWidget);
      expect(find.text('3:00 PM, Gym Court A'), findsOneWidget);
      expect(find.text('Research Colloquium'), findsOneWidget);
      expect(find.text('1:00 PM, AVR Hall'), findsOneWidget);

      // Explicitly no Tap ID button.
      expect(find.textContaining('Tap ID'), findsNothing);

      // Category filtering: Academic shows Career Fair & Research Colloquium only.
      await tester.ensureVisible(find.text('Academic'));
      await tester.tap(find.text('Academic'));
      await tester.pumpAndSettle();
      expect(find.text('Career Fair 2026'), findsOneWidget);
      expect(find.text('Research Colloquium'), findsOneWidget);
      expect(find.text('Basketball Finals'), findsNothing);
      expect(find.text('Foundation Day Opening'), findsNothing);

      // Sports filter.
      await tester.ensureVisible(find.text('Sports'));
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(find.text('Basketball Finals'), findsOneWidget);
      expect(find.text('Career Fair 2026'), findsNothing);

      // Back to All.
      await tester.ensureVisible(find.text('All'));
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('Foundation Day Opening'), findsOneWidget);

      // Inline search filtering.
      await tester.tap(find.byKey(const Key('events-search-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('events-search-field')),
        'AVR Hall',
      );
      await tester.pumpAndSettle();
      expect(find.text('Research Colloquium'), findsOneWidget);
      expect(find.text('Career Fair 2026'), findsNothing);

      // Close search clears the query.
      await tester.tap(find.byKey(const Key('events-search-button')));
      await tester.pumpAndSettle();
      expect(find.text('Career Fair 2026'), findsOneWidget);

      // Status filter sheet: Checked in only.
      await tester.tap(find.byKey(const Key('events-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Checked in only'));
      await tester.pumpAndSettle();
      expect(find.text('Foundation Day Opening'), findsOneWidget);
      expect(find.text('Career Fair 2026'), findsNothing);

      // Reset status filter to All statuses.
      await tester.tap(find.byKey(const Key('events-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All statuses'));
      await tester.pumpAndSettle();
      expect(find.text('Basketball Finals'), findsOneWidget);

      // Toggle reminder on Basketball Finals.
      final reminderBtn = find.bySemanticsLabel(
        'Set reminder for Basketball Finals',
      );
      expect(reminderBtn, findsOneWidget);
      await tester.tap(reminderBtn);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Events screen shows rich dummy data across categories and months when API is empty',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _EmptyEventsApi(),
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Foundation Day Opening'), findsOneWidget);
      expect(find.text('Checked in 7:42 AM'), findsOneWidget);
      expect(find.text('Required'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);

      // Academic category has multiple dummy events including next month.
      await tester.ensureVisible(find.text('Academic'));
      await tester.tap(find.text('Academic'));
      await tester.pumpAndSettle();
      expect(find.text('Career Fair 2026'), findsOneWidget);
      expect(find.text('Research Colloquium'), findsOneWidget);
      expect(find.text('AI & Computing Symposium'), findsOneWidget);
      expect(find.text('January 2027'), findsOneWidget);
      expect(find.text('2nd semester'), findsOneWidget);

      // Sports category has multiple dummy events.
      await tester.ensureVisible(find.text('Sports'));
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(find.text('Basketball Finals'), findsOneWidget);
      expect(find.text("Women's Volleyball Semifinals"), findsOneWidget);
      expect(find.text('Intramurals Opening Parade'), findsOneWidget);
    },
  );

  testWidgets(
    'Events screen keeps single live event and supplements with dummy schedule',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _SingleLiveEventApi(),
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Live Supabase event stays visible alongside supplemented dummy events.
      expect(find.text('Nutrition Month'), findsOneWidget);
      expect(find.text('Career Fair 2026'), findsOneWidget);

      await tester.ensureVisible(find.text('Sports'));
      await tester.tap(find.text('Sports'));
      await tester.pumpAndSettle();
      expect(find.text('Basketball Finals'), findsOneWidget);
    },
  );
}

class _EmptyEventsApi extends _FakeEventsApi {
  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => const [];
}

class _SingleLiveEventApi extends _FakeEventsApi {
  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 101,
      'title': 'Nutrition Month',
      'event_type': 'Institutional',
      'points': 1,
      'event_date': '2026-12-12T08:00:00',
      'location': 'SMCT Gymnasium',
      'is_active': true,
    },
  ];
}
