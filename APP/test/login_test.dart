import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/login/login_screen.dart';

import 'helpers/fake_portal_api.dart';

class _FakePortalApi extends FakePortalApi {
  String? lastStudentNo;
  String? lastPassword;
  bool? lastKeepSignedIn;
  Student? nextStudent;
  Object? nextError;

  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String password,
    bool keepSignedIn = true,
  }) async {
    lastStudentNo = studentNo;
    lastPassword = password;
    lastKeepSignedIn = keepSignedIn;
    if (nextError != null) throw nextError!;
    return nextStudent;
  }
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
    'LoginScreen validates, preserves password case, forwards keepSignedIn, and signs in',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakePortalApi();
      await tester.pumpWidget(MaterialApp(home: LoginScreen(api: api)));
      await tester.pumpAndSettle();

      final passwordField = find.byKey(const Key('password-field'));
      final passwordWidget = tester.widget<CupertinoTextField>(passwordField);
      expect(passwordWidget.obscureText, isTrue);
      expect(passwordWidget.textCapitalization, TextCapitalization.none);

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
      await tester.enterText(passwordField, ' Alex@2026 ');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(api.lastStudentNo, '2023-01542');
      expect(api.lastPassword, 'Alex@2026');
      expect(api.lastKeepSignedIn, isFalse);
      expect(
        tester.widget<CupertinoTextField>(passwordField).controller?.text,
        ' Alex@2026 ',
      );
      expect(find.text('School ID not found.'), findsOneWidget);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('Password help'), findsOneWidget);
      expect(find.textContaining('capital letters'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Need help? Contact campus ICT'));
      await tester.pumpAndSettle();
      expect(find.text('Campus ICT Support'), findsOneWidget);
      expect(find.textContaining('capital letters'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Face ID'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      api.nextError = StateError('internal stack trace / SQL details');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in right now. Please try again.'),
        findsOneWidget,
      );

      api.nextError = Exception('PostgrestException: relation does not exist');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in right now. Please try again.'),
        findsOneWidget,
      );

      api.nextError = Exception('Invalid School ID or password.');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid School ID or password.'), findsOneWidget);

      api.nextError = PlatformException(
        code: 'io',
        message: 'SharedPreferences write failed',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in right now. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('SharedPreferences'), findsNothing);

      api.nextError = const FormatException('Unexpected character');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in right now. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('Unexpected character'), findsNothing);

      api.nextError = TimeoutException('socket timed out');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in right now. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('socket timed out'), findsNothing);

      api.nextError = null;
      api.nextStudent = const Student(
        id: 1,
        studentNo: '2023-01542',
        fullName: 'Dela Cruz, Juan',
        programCode: 'BSCS',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Hi, Juan'), findsOneWidget);
      expect(
        tester.widget<DashboardScreen>(find.byType(DashboardScreen)).api,
        same(api),
      );
    },
  );
}
