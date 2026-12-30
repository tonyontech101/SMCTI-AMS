import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/events/events_view.dart';

import 'helpers/fake_portal_api.dart';

class _FakeEventsApi extends FakePortalApi {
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

      // Toggle reminder on Basketball Finals and verify persistence call.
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
    'Events screen shows clean empty state with zero dummy data when API returns empty',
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

      expect(find.text('No active events scheduled yet.'), findsOneWidget);
      expect(find.text('Foundation Day Opening'), findsNothing);
      expect(find.text('Career Fair 2026'), findsNothing);
      expect(find.text('Basketball Finals'), findsNothing);
    },
  );

  testWidgets(
    'Events screen loads pre-existing reminders and persists reminder toggles',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeEventsApi()..eventReminders.add(4);
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pre-existing reminder loaded from API is active on initial render.
      expect(
        find.bySemanticsLabel('Remove reminder for Research Colloquium'),
        findsOneWidget,
      );

      // Toggling reminder adds it to FakePortalApi.eventReminders.
      await tester.tap(
        find.bySemanticsLabel('Set reminder for Basketball Finals'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );
      expect(api.eventReminders, containsAll([3, 4]));

      // Toggling again removes it from FakePortalApi.eventReminders.
      await tester.tap(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Set reminder for Basketball Finals'),
        findsOneWidget,
      );
      expect(api.eventReminders, isNot(contains(3)));
    },
  );

  testWidgets(
    'In-flight getEventReminders read resolving after toggle does not overwrite reminder',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<Set<int>>();
      final api = _ControlledRemindersEventsApi(completer.future);

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // User toggles reminder while initial getEventReminders read is still in flight.
      await tester.tap(
        find.bySemanticsLabel('Set reminder for Basketball Finals'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );
      expect(api.eventReminders, contains(3));

      // Older server snapshot resolves afterwards without event 3.
      completer.complete(const <int>{});
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );
    },
  );

  testWidgets('A failed reminder rolls back independently of another event', (
    tester,
  ) async {
    final pending = Completer<void>();
    final api = _StaleWriteEventsApi(reminderSaveFuture: pending.future);
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: api,
          now: DateTime(2026, 12, 12, 8, 5),
          initialTab: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    EventsView events() => tester.widget<EventsView>(find.byType(EventsView));
    events().onToggleReminder(3);
    events().onToggleReminder(4);
    await tester.pumpAndSettle();
    expect(events().remindedEventIds, unorderedEquals([3, 4]));
    pending.completeError(Exception('write failed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(events().remindedEventIds, unorderedEquals([4]));
    expect(api.eventReminders, unorderedEquals([4]));
  });

  testWidgets(
    'Stale failing setEventReminder does not roll back newer reloaded reminder state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final saveCompleter = Completer<void>();
      final api = _StaleWriteEventsApi(
        reminderSaveFuture: saveCompleter.future,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsLabel('Set reminder for Basketball Finals'),
      );
      await tester.pump();
      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );

      // Newer reload supersedes the in-flight reminder write and confirms event 3 is reminded.
      api.eventReminders.add(3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Now the superseded write fails; it must not roll back the newer confirmed state.
      saveCompleter.completeError(Exception('stale write failed'));
      await tester.pumpAndSettle();
      if (find.text('OK').evaluate().isNotEmpty) {
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      expect(
        find.bySemanticsLabel('Remove reminder for Basketball Finals'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Stale failing setEventRegistration does not roll back newer reloaded registration state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final saveCompleter = Completer<void>();
      final api = _StaleWriteEventsApi(
        registrationSaveFuture: saveCompleter.future,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Basketball Finals'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event-detail-register-button')));
      await tester.pump();
      expect(find.text('Registered'), findsOneWidget);

      // Return to Events tab so the detail dialog doesn't obscure the check.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Newer reload supersedes the in-flight registration write and confirms event 3 is registered.
      api.eventRegistrations.add(3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      saveCompleter.completeError(Exception('stale registration write failed'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Basketball Finals'));
      await tester.pumpAndSettle();
      expect(find.text('Registered'), findsOneWidget);
    },
  );

  test('isEventCheckedIn ignores dummy is_checked_in flag and relies on attendanceHistory', () {
    const event = <String, dynamic>{
      'id': 99,
      'title': 'Sample Event',
      'is_checked_in': true,
    };
    expect(isEventCheckedIn(event, const []), isFalse);
    expect(
      isEventCheckedIn(event, const [
        {'event_id': 99, 'status': 'absent'},
      ]),
      isFalse,
    );
    expect(
      isEventCheckedIn(event, const [
        {'event_id': 99, 'status': 'present'},
      ]),
      isTrue,
    );
    expect(
      isEventCheckedIn(event, const [
        {'event_title': ' sample event ', 'status': 'late'},
      ]),
      isTrue,
    );
  });
}

class _EmptyEventsApi extends _FakeEventsApi {
  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => const [];

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => const [];
}

class _ControlledRemindersEventsApi extends _FakeEventsApi {
  _ControlledRemindersEventsApi(this._remindersFuture);

  final Future<Set<int>> _remindersFuture;

  @override
  Future<Set<int>> getEventReminders(int studentId) => _remindersFuture;
}

class _StaleWriteEventsApi extends _FakeEventsApi {
  _StaleWriteEventsApi({this.reminderSaveFuture, this.registrationSaveFuture});

  final Future<void>? reminderSaveFuture;
  final Future<void>? registrationSaveFuture;

  @override
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  }) async {
    final future = reminderSaveFuture;
    if (future != null && eventId == 3) {
      await future;
    }
    await super.setEventReminder(
      studentId: studentId,
      eventId: eventId,
      reminded: reminded,
    );
  }

  @override
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  }) async {
    final future = registrationSaveFuture;
    if (future != null) {
      await future;
    }
    await super.setEventRegistration(
      studentId: studentId,
      eventId: eventId,
      registered: registered,
    );
  }
}
