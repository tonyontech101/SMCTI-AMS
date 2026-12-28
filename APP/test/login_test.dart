import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/login/login_screen.dart';

class _FakePortalApi implements StudentPortalApi {
  String? lastStudentNo;
  String? lastPassword;
  Student? nextStudent;
  Object? nextError;

  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String lastNamePassword,
  }) async {
    lastStudentNo = studentNo;
    lastPassword = lastNamePassword;
    if (nextError != null) throw nextError!;
    return nextStudent;
  }

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {};

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => [];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => [];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      [];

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
  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets('LoginScreen fits $size and supports enlarged text', (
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
              child: const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Sign in'), findsOneWidget);
      }
    });
  }

  testWidgets(
    'LoginScreen validates, toggles password visibility and switch, and normalizes credentials',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakePortalApi();
      await tester.pumpWidget(MaterialApp(home: LoginScreen(api: api)));
      await tester.pumpAndSettle();

      final passwordField = find.byKey(const Key('password-field'));
      expect(
        tester.widget<CupertinoTextField>(passwordField).obscureText,
        isTrue,
      );
      await tester.tap(find.byKey(const Key('toggle-password-visibility')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CupertinoTextField>(passwordField).obscureText,
        isFalse,
      );

      final keepSwitch = find.byKey(const Key('keep-signed-in-switch'));
      expect(tester.widget<CupertinoSwitch>(keepSwitch).value, isTrue);
      await tester.tap(keepSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<CupertinoSwitch>(keepSwitch).value, isFalse);

      await tester.enterText(
        find.byKey(const Key('school-id-field')),
        ' 2023-01542 ',
      );
      await tester.enterText(passwordField, ' dela cruz ');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(api.lastStudentNo, '2023-01542');
      expect(api.lastPassword, 'DELA CRUZ');
      expect(find.text('School ID not found.'), findsOneWidget);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Password help'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Face ID'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    },
  );
}
