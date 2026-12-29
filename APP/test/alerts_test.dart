import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/alerts/alerts_view.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';

import 'helpers/fake_portal_api.dart';

class _FakeAlertsApi extends FakePortalApi {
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

  testWidgets(
    'Alerts shows clean empty state with zero dummy entries when announcements and attendance are empty',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: FakePortalApi(),
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No alerts yet.'), findsOneWidget);
      expect(
        find.text('Career Fair moved to Tuesday, 15 December'),
        findsNothing,
      );
      expect(find.text('Foundation Day in 1 hour'), findsNothing);
      expect(find.text('Research Colloquium added'), findsNothing);
      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    },
  );

  test('buildAlertEntries uses stable ann:<id> and att:<event_id>:<ms> keys with fallbacks', () {
    final now = DateTime(2026, 12, 12, 8, 5);
    final annTs = DateTime(2026, 12, 12, 8, 2);
    final attTs = DateTime(2026, 12, 12, 7, 42);

    final entries = buildAlertEntries(
      announcements: [
        Announcement(
          id: ' 42 ',
          type: 'change',
          title: 'With ID',
          message: 'Msg',
          publishedAt: annTs,
        ),
        Announcement(
          type: 'change',
          title: 'No ID',
          message: 'Msg',
          publishedAt: annTs,
        ),
        Announcement(
          id: '   ',
          type: 'reminder',
          title: 'Blank ID',
          message: 'Msg',
          publishedAt: annTs,
        ),
      ],
      attendanceHistory: [
        {
          'event_id': 99,
          'event_title': 'With Event ID',
          'attended_at': attTs.toIso8601String(),
          'status': 'present',
          'points': 5,
        },
        {
          'event_title': 'Fallback Event',
          'attended_at': attTs.toIso8601String(),
          'status': 'present',
          'points': 5,
        },
      ],
      now: now,
    );

    final ids = entries.map((e) => e.id).toSet();
    expect(ids, contains('ann:42'));
    expect(ids, contains('ann:${annTs.millisecondsSinceEpoch}:No ID:1'));
    expect(ids, contains('ann:${annTs.millisecondsSinceEpoch}:Blank ID:2'));
    expect(ids, contains('att:99:${attTs.millisecondsSinceEpoch}'));
    expect(
      ids,
      contains('att:${attTs.millisecondsSinceEpoch}:Fallback Event:1'),
    );
  });

  testWidgets(
    'Pre-existing readAlertIds render in Earlier without unread dot on load',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final attMs = DateTime(2026, 12, 12, 7, 42).millisecondsSinceEpoch;
      final api = _StableIdAlertsApi()
        ..readAlertIds.addAll(['ann:ann-1', 'att:101:$attMs']);

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New'), findsNothing);
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    },
  );

  testWidgets(
    'Tapping an unread alert and Mark all read persist keys via markAlertsRead',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final attMs = DateTime(2026, 12, 12, 7, 42).millisecondsSinceEpoch;
      final api = _StableIdAlertsApi();

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));

      await tester.tap(find.text('Career Fair moved to Tuesday, 15 December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(api.markAlertsReadCalls, hasLength(1));
      expect(api.markAlertsReadCalls.single, {'ann:ann-1'});
      expect(api.readAlertIds, contains('ann:ann-1'));
      expect(find.byKey(const Key('unread-alert-dot')), findsOneWidget);

      await tester.tap(find.byKey(const Key('mark-all-read-button')));
      await tester.pumpAndSettle();

      expect(api.markAlertsReadCalls, hasLength(2));
      expect(api.markAlertsReadCalls.last, {'att:101:$attMs'});
      expect(api.readAlertIds, containsAll(['ann:ann-1', 'att:101:$attMs']));
      expect(find.text('New'), findsNothing);
      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    },
  );

  testWidgets(
    'When markAlertsRead throws, optimistic read state reverts cleanly to unread',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FailingMarkReadApi();

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));

      await tester.tap(find.text('Career Fair moved to Tuesday, 15 December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('New'), findsOneWidget);
      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));
    },
  );

  testWidgets(
    'In-flight getReadAlertIds resolving empty does not overwrite newly marked read state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<Set<String>>();
      final api = _DelayedReadIdsApi(completer);

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      // Let announcements and attendance finish while getReadAlertIds is still pending.
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('mark-all-read-button')));
      await tester.pump();

      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);

      // Now the stale initial getReadAlertIds resolves empty.
      completer.complete(const <String>{});
      await tester.pumpAndSettle();

      expect(find.text('New'), findsNothing);
      expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    },
  );

  testWidgets('Independent failed read batches both revert', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final completer = Completer<void>();
    final api = _StaleFailMarkReadApi(completer.future);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          student: student,
          api: api,
          now: DateTime(2026, 12, 12, 8, 5),
          initialTab: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));

    await tester.tap(find.text('Career Fair moved to Tuesday, 15 December'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unread-alert-dot')), findsOneWidget);

    await tester.tap(find.byKey(const Key('mark-all-read-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unread-alert-dot')), findsNothing);
    completer.completeError(Exception('both writes failed'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));
  });
  testWidgets(
    'Stale failing markAlertsRead does not roll back newer reloaded read state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<void>();
      final api = _StaleFailMarkReadApi(completer.future);

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 8, 5),
            initialTab: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('unread-alert-dot')), findsNWidgets(2));

      await tester.tap(find.text('Career Fair moved to Tuesday, 15 December'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('unread-alert-dot')), findsOneWidget);

      // Newer reload confirms ann:ann-1 is read.
      api.readAlertIds.add('ann:ann-1');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Superseded markAlertsRead failure must not revert ann:ann-1 to unread.
      completer.completeError(Exception('stale read failure'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('unread-alert-dot')), findsOneWidget);
    },
  );
}

class _StableIdAlertsApi extends _FakeAlertsApi {
  final List<Set<String>> markAlertsReadCalls = [];

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [
    {
      'event_id': 101,
      'event_title': 'Foundation Day',
      'event_type': 'Campus',
      'attended_at': '2026-12-12T07:42:00',
      'status': 'present',
      'points': 10,
    },
  ];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async => [
    Announcement(
      id: 'ann-1',
      type: 'change',
      title: 'Career Fair moved to Tuesday, 15 December',
      message: '9:00 AM at the Covered Court',
      eventTitle: 'Career Fair 2026',
      publishedAt: DateTime(2026, 12, 12, 8, 2),
    ),
    Announcement(
      id: 'ann-2',
      type: 'reminder',
      title: 'Foundation Day in 1 hour',
      message: 'SMCT Gymnasium, Gate 2',
      eventTitle: 'Foundation Day',
      publishedAt: DateTime(2026, 12, 12, 6, 30),
    ),
  ];

  @override
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  }) async {
    markAlertsReadCalls.add(alertKeys.toSet());
    await super.markAlertsRead(studentId: studentId, alertKeys: alertKeys);
  }
}

class _FailingMarkReadApi extends _StableIdAlertsApi {
  @override
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  }) async {
    throw Exception('network error');
  }
}

class _DelayedReadIdsApi extends _StableIdAlertsApi {
  _DelayedReadIdsApi(this._completer);

  final Completer<Set<String>> _completer;

  @override
  Future<Set<String>> getReadAlertIds(int studentId) => _completer.future;
}

class _StaleFailMarkReadApi extends _StableIdAlertsApi {
  _StaleFailMarkReadApi(this._markReadFuture);

  final Future<void> _markReadFuture;

  @override
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  }) => _markReadFuture;
}
