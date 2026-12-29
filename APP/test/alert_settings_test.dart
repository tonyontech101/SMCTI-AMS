import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/alerts/alert_settings_screen.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';

import 'helpers/fake_portal_api.dart';

class _FakeAlertSettingsApi extends FakePortalApi {
  _FakeAlertSettingsApi({
    AlertSettings initialSettings = const AlertSettings(),
    this.failSave = false,
    this.getSettingsCompleter,
    this.onGetAlertSettings,
    this.onSaveAlertSettings,
  }) {
    alertSettings = initialSettings;
  }

  final bool failSave;
  final Completer<AlertSettings>? getSettingsCompleter;
  final Future<AlertSettings> Function(int call)? onGetAlertSettings;
  final Future<void> Function(int call, AlertSettings settings)?
  onSaveAlertSettings;
  int getCalls = 0;
  int saveCalls = 0;

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 18,
    'total_points': 46,
  };

  @override
  Future<AlertSettings> getAlertSettings(int studentId) {
    final call = ++getCalls;
    final handler = onGetAlertSettings;
    if (handler != null) return handler(call);
    final completer = getSettingsCompleter;
    if (completer != null) return completer.future;
    return super.getAlertSettings(studentId);
  }

  @override
  Future<void> saveAlertSettings({
    required int studentId,
    required AlertSettings settings,
  }) async {
    final call = ++saveCalls;
    final handler = onSaveAlertSettings;
    if (handler != null) {
      await handler(call, settings);
      alertSettings = settings;
      return;
    }
    if (failSave) {
      throw Exception('db write error: permission denied');
    }
    await super.saveAlertSettings(studentId: studentId, settings: settings);
  }
}

const _student = Student(
  id: 1,
  studentNo: '2023-01542',
  fullName: 'Juan M. Dela Cruz',
  programCode: 'BSIT',
  programName: 'Information Technology',
  yearLevel: '3rd year',
);

Future<_FakeAlertSettingsApi> _openAlertSettings(
  WidgetTester tester, {
  required Size size,
  double scale = 1.0,
  _FakeAlertSettingsApi? api,
  bool settle = true,
}) async {
  final portalApi = api ?? _FakeAlertSettingsApi();
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
          padding: EdgeInsets.only(
            top: size.height > 800 ? 44 : 20,
            bottom: size.height > 800 ? 34 : 0,
          ),
        ),
        child: DashboardScreen(
          student: _student,
          api: portalApi,
          now: DateTime(2026, 12, 12, 12, 11),
          initialTab: 3,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.ensureVisible(
    find.byKey(const Key('profile-alert-settings-row')),
  );
  await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return portalApi;
}

void main() {
  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets('Alert settings fits $size and supports enlarged text', (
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
                padding: EdgeInsets.only(
                  top: size.height > 800 ? 44 : 20,
                  bottom: size.height > 800 ? 34 : 0,
                ),
              ),
              child: const AlertSettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Alert settings'), findsOneWidget);
        expect(find.text('Allow alerts'), findsOneWidget);
        expect(find.byType(SvgPicture), findsWidgets);
      }
    });
  }

  testWidgets(
    'Alert settings renders custom SVGs, toggles reminders and switches, disables sub-sections when off, and persists on back',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await _openAlertSettings(tester, size: const Size(390, 844));

      // Header, sections, and all rows.
      expect(find.text('Alert settings'), findsOneWidget);
      expect(find.text('Allow alerts'), findsOneWidget);
      expect(find.text('Sent to this phone'), findsOneWidget);
      expect(find.text('Remind me'), findsOneWidget);
      expect(find.text('1 day before'), findsOneWidget);
      expect(find.text('3 hours before'), findsOneWidget);
      expect(find.text('1 hour before'), findsOneWidget);
      expect(find.text('15 minutes before'), findsOneWidget);
      expect(find.text('What to send'), findsOneWidget);
      expect(find.text('Required events'), findsOneWidget);
      expect(find.text('Before tap-in opens'), findsOneWidget);
      expect(find.text('Tap receipts'), findsOneWidget);
      expect(find.text('Time in and time out'), findsOneWidget);
      expect(find.text('School memos'), findsOneWidget);
      expect(find.text('Changes and notices'), findsOneWidget);
      expect(find.text('Quiet hours'), findsOneWidget);
      expect(find.text('10:00 PM to 6:00 AM'), findsOneWidget);

      // Custom SVGs used for back chevron, 5 setting icons, and 2 default checkmarks.
      expect(
        find.byType(SvgPicture).evaluate().length,
        greaterThanOrEqualTo(8),
      );
      expect(find.byKey(const Key('reminder-check-1_day')), findsOneWidget);
      expect(find.byKey(const Key('reminder-check-3_hours')), findsNothing);
      expect(find.byKey(const Key('reminder-check-1_hour')), findsOneWidget);
      expect(find.byKey(const Key('reminder-check-15_minutes')), findsNothing);

      // Default switch values match mockup (Allow, Required, Receipts, Memos ON; Quiet hours OFF).
      final allowSwitch = find.byKey(const Key('alert-allow-switch'));
      final requiredSwitch = find.byKey(const Key('alert-required-switch'));
      final receiptsSwitch = find.byKey(const Key('alert-receipts-switch'));
      final memosSwitch = find.byKey(const Key('alert-memos-switch'));
      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));

      expect(tester.widget<CupertinoSwitch>(allowSwitch).value, isTrue);
      expect(tester.widget<CupertinoSwitch>(requiredSwitch).value, isTrue);
      expect(tester.widget<CupertinoSwitch>(receiptsSwitch).value, isTrue);
      expect(tester.widget<CupertinoSwitch>(memosSwitch).value, isTrue);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);

      // Multi-select reminder toggles.
      await tester.tap(find.text('3 hours before'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder-check-3_hours')), findsOneWidget);

      await tester.tap(find.text('1 day before'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder-check-1_day')), findsNothing);

      // Toggle Quiet hours ON.
      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);

      // Turning Allow alerts OFF disables sub-controls (tapping 15 minutes does nothing).
      await tester.ensureVisible(allowSwitch);
      await tester.tap(allowSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(allowSwitch).value, isFalse);
      await tester.tap(find.text('15 minutes before'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder-check-15_minutes')), findsNothing);

      // Turning Allow alerts back ON restores interactivity and previous selections.
      await tester.tap(allowSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(allowSwitch).value, isTrue);
      expect(find.byKey(const Key('reminder-check-3_hours')), findsOneWidget);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);

      // Back returns to Profile and re-opening keeps selections persisted.
      await tester.tap(find.byKey(const Key('alert-settings-back-button')));
      await tester.pumpAndSettle();
      expect(find.text('Juan M. Dela Cruz'), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminder-check-3_hours')), findsOneWidget);
      expect(find.byKey(const Key('reminder-check-1_day')), findsNothing);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);
    },
  );

  testWidgets(
    'Alert settings loads pre-configured settings from API and persists toggles',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeAlertSettingsApi(
        initialSettings: const AlertSettings(
          quietHours: true,
          reminderLeads: {AlertReminderLead.threeHours},
        ),
      );
      await _openAlertSettings(tester, size: const Size(390, 844), api: api);

      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));
      expect(find.byKey(const Key('reminder-check-3_hours')), findsOneWidget);
      expect(find.byKey(const Key('reminder-check-1_day')), findsNothing);
      expect(find.byKey(const Key('reminder-check-1_hour')), findsNothing);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);

      await tester.tap(find.text('15 minutes before'));
      await tester.pumpAndSettle();
      expect(api.saveCalls, 1);
      expect(api.alertSettings.reminderLeads, {
        AlertReminderLead.threeHours,
        AlertReminderLead.fifteenMinutes,
      });

      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch);
      await tester.pumpAndSettle();
      expect(api.saveCalls, 2);
      expect(api.alertSettings.quietHours, isFalse);

      await tester.tap(find.byKey(const Key('alert-settings-back-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reminder-check-15_minutes')),
        findsOneWidget,
      );
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);
    },
  );

  testWidgets(
    'Alert settings reverts toggle and shows safe error banner when save fails',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeAlertSettingsApi(failSave: true);
      await _openAlertSettings(tester, size: const Size(390, 844), api: api);

      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);

      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch);
      await tester.pumpAndSettle();

      expect(api.saveCalls, 1);
      expect(tester.takeException(), isNull);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);
      expect(
        find.byKey(const Key('alert-settings-error-banner')),
        findsOneWidget,
      );
      expect(
        find.text('Could not save alert settings. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('permission denied'), findsNothing);
    },
  );

  testWidgets(
    'Opening Alert settings while initial getAlertSettings is pending disables toggles until loaded',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<AlertSettings>();
      final api = _FakeAlertSettingsApi(getSettingsCompleter: completer);
      await _openAlertSettings(
        tester,
        size: const Size(390, 844),
        api: api,
        settle: false,
      );

      final allowSwitch = find.byKey(const Key('alert-allow-switch'));
      final requiredSwitch = find.byKey(const Key('alert-required-switch'));
      final receiptsSwitch = find.byKey(const Key('alert-receipts-switch'));
      final memosSwitch = find.byKey(const Key('alert-memos-switch'));
      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));

      expect(tester.widget<CupertinoSwitch>(allowSwitch).onChanged, isNull);
      expect(tester.widget<CupertinoSwitch>(requiredSwitch).onChanged, isNull);
      expect(tester.widget<CupertinoSwitch>(receiptsSwitch).onChanged, isNull);
      expect(tester.widget<CupertinoSwitch>(memosSwitch).onChanged, isNull);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).onChanged, isNull);

      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch, warnIfMissed: false);
      await tester.pump();
      expect(api.saveCalls, 0);

      completer.complete(
        const AlertSettings(
          quietHours: true,
          reminderLeads: {AlertReminderLead.threeHours},
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<CupertinoSwitch>(allowSwitch).onChanged, isNotNull);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).onChanged, isNotNull);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);
      expect(find.byKey(const Key('reminder-check-3_hours')), findsOneWidget);
      expect(find.byKey(const Key('reminder-check-1_day')), findsNothing);

      await tester.tap(quietSwitch);
      await tester.pumpAndSettle();
      expect(api.saveCalls, 1);
      expect(api.alertSettings.quietHours, isFalse);
      expect(api.alertSettings.reminderLeads, {AlertReminderLead.threeHours});
    },
  );

  testWidgets(
    'Opening Alert settings when initial getAlertSettings fails keeps controls disabled and shows error banner',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<AlertSettings>();
      final api = _FakeAlertSettingsApi(getSettingsCompleter: completer);
      await _openAlertSettings(
        tester,
        size: const Size(390, 844),
        api: api,
        settle: false,
      );

      completer.completeError(Exception('network down'));
      await tester.pumpAndSettle();

      final allowSwitch = find.byKey(const Key('alert-allow-switch'));
      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));
      expect(
        find.byKey(const Key('alert-settings-error-banner')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Could not load alert settings. Please go back and try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('network down'), findsNothing);
      expect(tester.widget<CupertinoSwitch>(allowSwitch).onChanged, isNull);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).onChanged, isNull);

      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch, warnIfMissed: false);
      await tester.pump();
      expect(api.saveCalls, 0);
    },
  );

  testWidgets(
    'In-flight getAlertSettings reload resolving after toggle does not overwrite user change',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final reloadCompleter = Completer<AlertSettings>();
      final api = _FakeAlertSettingsApi(
        onGetAlertSettings: (call) => call == 1
            ? Future.value(const AlertSettings(quietHours: false))
            : reloadCompleter.future,
      );
      await _openAlertSettings(tester, size: const Size(390, 844), api: api);
      expect(api.getCalls, 1);

      final quietSwitch = find.byKey(const Key('alert-quiet-switch'));
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);
      expect(tester.widget<CupertinoSwitch>(quietSwitch).onChanged, isNotNull);

      // Trigger a subsequent reload while Alert settings is open and keep it pending.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(api.getCalls, 2);

      await tester.ensureVisible(quietSwitch);
      await tester.tap(quietSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);

      // Stale reload resolves with quietHours: false after user toggled it ON.
      reloadCompleter.complete(const AlertSettings(quietHours: false));
      await tester.pumpAndSettle();

      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);

      await tester.tap(find.byKey(const Key('alert-settings-back-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);
    },
  );

  for (final firstSucceeds in [true, false]) {
    testWidgets(
      'Failed second save restores confirmed settings (first succeeds: $firstSucceeds)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final save1 = Completer<void>();
        final save2 = Completer<void>();
        final api = _FakeAlertSettingsApi(
          initialSettings: const AlertSettings(
            quietHours: false,
            schoolMemos: true,
          ),
          onSaveAlertSettings: (call, _) =>
              call == 1 ? save1.future : save2.future,
        );
        await _openAlertSettings(tester, size: const Size(390, 844), api: api);

        final memosSwitch = find.byKey(const Key('alert-memos-switch'));
        final quietSwitch = find.byKey(const Key('alert-quiet-switch'));
        expect(tester.widget<CupertinoSwitch>(memosSwitch).value, isTrue);
        expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isFalse);

        await tester.ensureVisible(quietSwitch);
        await tester.tap(quietSwitch);
        await tester.pump();
        await tester.ensureVisible(memosSwitch);
        await tester.tap(memosSwitch);
        await tester.pump();

        expect(api.saveCalls, 1);
        expect(tester.widget<CupertinoSwitch>(quietSwitch).value, isTrue);
        expect(tester.widget<CupertinoSwitch>(memosSwitch).value, isFalse);

        if (firstSucceeds) {
          save1.complete();
        } else {
          save1.completeError(Exception('first write failed'));
        }
        await tester.pump();
        expect(api.saveCalls, 2);
        save2.completeError(Exception('second write failed'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          tester.widget<CupertinoSwitch>(quietSwitch).value,
          firstSucceeds,
        );
        expect(tester.widget<CupertinoSwitch>(memosSwitch).value, isTrue);
        expect(
          find.byKey(const Key('alert-settings-error-banner')),
          findsOneWidget,
        );
        expect(
          find.text('Could not save alert settings. Please try again.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('alert-settings-back-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
        await tester.pumpAndSettle();
        expect(
          tester.widget<CupertinoSwitch>(quietSwitch).value,
          firstSucceeds,
        );
        expect(tester.widget<CupertinoSwitch>(memosSwitch).value, isTrue);
      },
    );
  }
}
