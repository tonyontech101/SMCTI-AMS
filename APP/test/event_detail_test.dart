import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/event_detail/event_detail_screen.dart';

import 'helpers/fake_portal_api.dart';

class _StubPortalApi extends FakePortalApi {
  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 17,
    'total_points': 42,
  };

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {
      'id': 1,
      'title': 'Foundation Day',
      'event_type': 'Institutional',
      'points': 10,
      'event_date': '2026-12-12T08:00:00',
      'end_time': '2026-12-12T12:00:00',
      'tap_in_start': '2026-12-12T07:30:00',
      'tap_in_cutoff': '2026-12-12T08:00:00',
      'tap_out_start': '2026-12-12T11:30:00',
      'tap_out_end': '2026-12-12T12:00:00',
      'location': 'SMCT Gymnasium, Gate 2',
      'is_active': true,
      'is_required': true,
      'attire': 'Official SMCT uniform',
      'organizer': 'Office of Student Affairs',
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
  ];
}

class _FailingMutationApi extends _StubPortalApi {
  @override
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  }) async {
    throw Exception('network error');
  }

  @override
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  }) async {
    throw Exception('network error');
  }
}

class _ControlledReadApi extends _StubPortalApi {
  _ControlledReadApi({
    required this.remindersFuture,
    required this.registrationsFuture,
  });

  final Future<Set<int>> remindersFuture;
  final Future<Set<int>> registrationsFuture;

  @override
  Future<Set<int>> getEventReminders(int studentId) => remindersFuture;

  @override
  Future<Set<int>> getEventRegistrations(int studentId) => registrationsFuture;
}

void main() {
  const student = Student(
    id: 1,
    studentNo: '2023-01542',
    fullName: 'Dela Cruz, Juan',
    programCode: 'BSCS',
    programName: 'Computer Science',
  );

  const fullEvent = <String, dynamic>{
    'id': 1,
    'title': 'Foundation Day 2026',
    'event_type': 'Institutional',
    'points': 10,
    'event_date': '2026-12-12T08:00:00',
    'end_time': '2026-12-12T12:00:00',
    'tap_in_start': '2026-12-12T07:30:00',
    'tap_in_cutoff': '2026-12-12T08:00:00',
    'tap_out_start': '2026-12-12T11:30:00',
    'tap_out_end': '2026-12-12T12:00:00',
    'location': 'SMCT Gymnasium, Gate 2',
    'is_active': true,
    'is_required': true,
    'attire': 'Official SMCT uniform',
    'organizer': 'Office of Student Affairs',
  };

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
              child: const EventDetailScreen(event: fullEvent),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Foundation Day 2026'), findsOneWidget);
        expect(find.text('Register'), findsOneWidget);
      }
    });
  }

  testWidgets('Event detail renders all passed event fields and back returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const EventDetailScreen(event: fullEvent),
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
      'Foundation Day 2026',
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

  testWidgets(
    'Event detail omits optional fields and tap card cleanly when null',
    (tester) async {
      const minimalEvent = <String, dynamic>{
        'id': 2,
        'title': 'Coding Workshop',
        'event_type': 'Academic',
        'is_required': false,
      };

      await tester.pumpWidget(
        const MaterialApp(home: EventDetailScreen(event: minimalEvent)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coding Workshop'), findsOneWidget);
      expect(find.text('Academic'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);

      for (final absent in [
        'Required',
        'Tap in',
        'Tap out',
        'Date',
        'Venue',
        'What to wear',
        'Organizer',
        'Official SMCT uniform',
        'Office of Student Affairs',
        'Foundation Day 2026\nGrand Opening',
        '7:30 AM',
        '11:30 AM',
      ]) {
        expect(find.text(absent), findsNothing);
      }
    },
  );

  testWidgets(
    'Event detail falls back to event_date and end_time when tap window fields are absent',
    (tester) async {
      const partialEvent = <String, dynamic>{
        'id': 3,
        'title': 'Research Forum',
        'event_type': 'Academic',
        'event_date': '2026-12-15T09:00:00',
        'end_time': '2026-12-15T11:30:00',
        'location': 'AVR Hall',
        'is_required': false,
      };

      await tester.pumpWidget(
        const MaterialApp(home: EventDetailScreen(event: partialEvent)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Research Forum'), findsOneWidget);
      expect(find.text('9:00 AM'), findsOneWidget);
      expect(find.text('11:30 AM'), findsOneWidget);
      expect(find.text('Tuesday, 15 December'), findsOneWidget);
      expect(find.text('AVR Hall'), findsOneWidget);
      expect(find.textContaining('Late after'), findsNothing);
      expect(find.textContaining('Closes at'), findsNothing);
      expect(find.text('What to wear'), findsNothing);
      expect(find.text('Organizer'), findsNothing);
    },
  );

  testWidgets('Tapping Share copies event summary and shows confirmation', (
    tester,
  ) async {
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(home: EventDetailScreen(event: fullEvent)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('event-detail-share-button')));
    await tester.pumpAndSettle();

    expect(find.text('Event details copied'), findsOneWidget);
    expect(
      find.text('You can paste and share this event anywhere.'),
      findsOneWidget,
    );
    expect(copiedText, contains('Foundation Day 2026'));
    expect(copiedText, contains('Saturday, 12 December'));
    expect(copiedText, contains('SMCT Gymnasium, Gate 2'));

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Event details copied'), findsNothing);
  });

  testWidgets(
    'EventDetailScreen persists register and reminder toggles via DashboardScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _StubPortalApi();
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 7, 38),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Home tab: hero event card opens EventDetailScreen with real event fields.
      await tester.tap(find.text('Foundation Day'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailScreen), findsOneWidget);
      expect(find.text('SMCT Gymnasium, Gate 2'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);

      // Toggle Register and Reminder on.
      await tester.tap(find.byKey(const Key('event-detail-register-button')));
      await tester.pumpAndSettle();
      expect(find.text('Registered'), findsOneWidget);
      expect(api.eventRegistrations, contains(1));

      await tester.tap(find.byKey(const Key('event-detail-reminder-button')));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Remove reminder'), findsOneWidget);
      expect(api.eventReminders, contains(1));

      // Close and reopen: persisted state remains active.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailScreen), findsNothing);

      await tester.tap(find.text('Foundation Day'));
      await tester.pumpAndSettle();
      expect(find.text('Registered'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove reminder'), findsOneWidget);

      // Back to Events tab: open Career Fair 2026 and toggle reminder.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Career Fair 2026'));
      await tester.pumpAndSettle();
      expect(find.byType(EventDetailScreen), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(find.text('Covered Court'), findsOneWidget);

      await tester.tap(find.byKey(const Key('event-detail-reminder-button')));
      await tester.pumpAndSettle();
      expect(api.eventReminders, contains(2));

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Remove reminder for Career Fair 2026'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'EventDetailScreen reverts register and reminder with error dialog when API throws',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FailingMutationApi();
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 7, 38),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Foundation Day'));
      await tester.pumpAndSettle();

      // Failing registration reverts to 'Register'.
      await tester.tap(find.byKey(const Key('event-detail-register-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not update registration. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Register'), findsOneWidget);
      expect(api.eventRegistrations, isEmpty);

      // Failing reminder reverts to 'Set reminder'.
      await tester.tap(find.byKey(const Key('event-detail-reminder-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not update reminder. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Set reminder'), findsOneWidget);
      expect(api.eventReminders, isEmpty);
    },
  );

  testWidgets(
    'In-flight reminders and registrations reads resolving after toggles do not overwrite state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final remindersCompleter = Completer<Set<int>>();
      final registrationsCompleter = Completer<Set<int>>();
      final api = _ControlledReadApi(
        remindersFuture: remindersCompleter.future,
        registrationsFuture: registrationsCompleter.future,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 7, 38),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Foundation Day'));
      await tester.pumpAndSettle();

      // Toggle both while initial reads are still in flight.
      await tester.tap(find.byKey(const Key('event-detail-register-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('event-detail-reminder-button')));
      await tester.pumpAndSettle();
      expect(api.eventRegistrations, contains(1));
      expect(api.eventReminders, contains(1));

      // Stale snapshots resolve empty after mutations already persisted.
      remindersCompleter.complete(const <int>{});
      registrationsCompleter.complete(const <int>{});
      await tester.pumpAndSettle();

      // Close and reopen: DashboardScreen state must still reflect both toggles.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Foundation Day'));
      await tester.pumpAndSettle();

      expect(find.text('Registered'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove reminder'), findsOneWidget);
    },
  );
}
