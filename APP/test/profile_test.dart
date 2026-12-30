import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/login/login_screen.dart';

import 'helpers/fake_portal_api.dart';

class _FakeProfileApi extends FakePortalApi {
  final List<Map<String, dynamic>> submittedFeedback = [];

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 18,
    'total_points': 46,
  };

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [
    {'id': 42, 'title': 'Campus Tech Summit'},
  ];

  @override
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  }) async {
    submittedFeedback.add({
      'event_id': eventId,
      'student_id': studentId,
      'type': type,
      'message': message,
      'rating': rating,
    });
  }
}

void main() {
  const student = Student(
    id: 1,
    studentNo: '2023-01542',
    fullName: 'Juan M. Dela Cruz',
    programCode: 'BSIT',
    programName: 'Information Technology',
    yearLevel: '3rd year',
  );

  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets(
      'Profile screen fits $size without Tap ID and supports enlarged text',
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
                  api: _FakeProfileApi(),
                  now: DateTime(2026, 12, 12, 12, 10),
                  initialTab: 3,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Juan M. Dela Cruz'), findsOneWidget);
          expect(find.text('BSIT, 3rd year'), findsOneWidget);
          expect(find.text('2023-01542'), findsOneWidget);
          expect(find.textContaining('Tap ID'), findsNothing);
          expect(find.byType(SvgPicture), findsWidgets);
        }
      },
    );
  }

  testWidgets(
    'Profile renders ID card, custom SVGs, Apple HIG sections, modals, and logout confirmation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _FakeProfileApi(),
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header & ID card
      expect(find.text("St. Mary's College of Tagum"), findsOneWidget);
      expect(find.text('Juan M. Dela Cruz'), findsOneWidget);
      expect(find.text('BSIT, 3rd year'), findsOneWidget);
      expect(find.text('2023-01542'), findsOneWidget);
      expect(find.text('Ready to tap'), findsOneWidget);
      expect(find.byKey(const Key('profile-student-portrait')), findsOneWidget);

      // Grouped menu items & live attendance ratio
      expect(find.text('Student information'), findsOneWidget);
      expect(find.text('Digital school ID'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('18 of 20'), findsOneWidget);
      expect(find.text('Alert settings'), findsOneWidget);
      expect(find.text('Help and ICT support'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);

      // Explicitly no Tap ID button anywhere.
      expect(find.textContaining('Tap ID'), findsNothing);

      // Custom SVGs used for portrait, NFC icon, 5 row icons, 5 chevrons, and nav bar.
      expect(
        find.byType(SvgPicture).evaluate().length,
        greaterThanOrEqualTo(12),
      );

      // Student information pushes full screen and returns cleanly
      await tester.tap(find.byKey(const Key('profile-student-info-row')));
      await tester.pumpAndSettle();
      expect(find.text('Student name'), findsOneWidget);
      expect(find.text('Course and year'), findsOneWidget);
      expect(find.text('Semester'), findsOneWidget);
      expect(find.text('SY'), findsOneWidget);
      expect(find.text('ID number'), findsOneWidget);
      expect(find.text('Religion'), findsOneWidget);
      await tester.tap(find.byKey(const Key('student-info-back-button')));
      await tester.pumpAndSettle();

      // Digital school ID sheet
      await tester.tap(find.byKey(const Key('profile-digital-id-row')));
      await tester.pumpAndSettle();
      expect(
        find.text('Present this digital ID for campus verification'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Alert settings pushes full screen with switches and returns cleanly
      await tester.tap(find.byKey(const Key('profile-alert-settings-row')));
      await tester.pumpAndSettle();
      expect(find.text('Allow alerts'), findsOneWidget);
      expect(find.text('Remind me'), findsOneWidget);
      expect(find.text('What to send'), findsOneWidget);
      expect(find.byType(CupertinoSwitch), findsNWidgets(5));
      await tester.tap(find.byKey(const Key('alert-settings-back-button')));
      await tester.pumpAndSettle();

      // Help and ICT support action sheet
      await tester.tap(find.byKey(const Key('profile-help-support-row')));
      await tester.pumpAndSettle();
      expect(find.text('Send feedback or report an issue'), findsOneWidget);
      expect(find.text('ICT Support Office details'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Log out confirmation: Cancel stays on Profile
      await tester.ensureVisible(
        find.byKey(const Key('profile-logout-button')),
      );
      await tester.tap(find.byKey(const Key('profile-logout-button')));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Juan M. Dela Cruz'), findsOneWidget);

      // Log out confirmation: confirming navigates to LoginScreen
      await tester.tap(find.byKey(const Key('profile-logout-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CupertinoAlertDialog),
          matching: find.text('Log out'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Help and ICT support opens FeedbackScreen wired to injected API and submits feedback',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeProfileApi();
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile-help-support-row')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send feedback or report an issue'));
      await tester.pumpAndSettle();

      expect(find.text('Feedback / Report'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(DropdownButtonFormField<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Campus Tech Summit').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Great check-in experience!',
      );
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(api.submittedFeedback, [
        {
          'event_id': 42,
          'student_id': 1,
          'type': 'feedback',
          'message': 'Great check-in experience!',
          'rating': 5,
        },
      ]);
      expect(find.text('Feedback submitted.'), findsOneWidget);
    },
  );
}
