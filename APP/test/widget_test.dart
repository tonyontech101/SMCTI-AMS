import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smcti_event_app/app.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/login/login_screen.dart';
import 'package:smcti_event_app/frontend/screens/onboarding/onboarding_screen.dart';

import 'helpers/fake_portal_api.dart';

void main() {
  testWidgets('Startup leads to onboarding and then student sign in', (
    tester,
  ) async {
    final startup = Completer<void>();
    await tester.pumpWidget(SmctiApp(initialize: () => startup.future));
    expect(find.text('MRN Event Tracker'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Your campus events, one tap away'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    startup.complete();
    await tester.pumpAndSettle();
    expect(find.text('MRN Event Tracker'), findsNothing);
    expect(find.text("You're checked in"), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    final signIn = find.text('Sign in');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.text('Enter your School ID.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('school-id-field')),
      '2023-01542',
    );
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('Startup forwards api through OnboardingScreen to LoginScreen', (
    tester,
  ) async {
    final api = FakePortalApi();
    await tester.pumpWidget(SmctiApp(api: api));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.widget<LoginScreen>(find.byType(LoginScreen)).api, same(api));
  });

  testWidgets(
    'Startup restores signed-in student directly to DashboardScreen',
    (tester) async {
      final api = FakePortalApi()
        ..currentStudent = const Student(
          id: 1,
          studentNo: '2023-01542',
          fullName: 'Dela Cruz, Juan',
          programCode: 'BSCS',
        );
      await tester.pumpWidget(SmctiApp(api: api));

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Hi, Juan'), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LoginScreen), findsNothing);
      expect(
        tester.widget<DashboardScreen>(find.byType(DashboardScreen)).api,
        same(api),
      );
    },
  );

  testWidgets('Logging out calls api.signOut and returns to LoginScreen', (
    tester,
  ) async {
    final api = FakePortalApi()
      ..currentStudent = const Student(
        id: 1,
        studentNo: '2023-01542',
        fullName: 'Dela Cruz, Juan',
        programCode: 'BSCS',
      );
    await tester.pumpWidget(SmctiApp(api: api));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('header-profile-button')));
    await tester.pumpAndSettle();

    final logoutButton = find.byKey(const Key('profile-logout-button'));
    await tester.scrollUntilVisible(
      logoutButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(CupertinoAlertDialog),
        matching: find.text('Log out'),
      ),
    );
    await tester.pumpAndSettle();

    expect(api.signedOut, isTrue);
    expect(api.currentStudent, isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.widget<LoginScreen>(find.byType(LoginScreen)).api, same(api));
  });

  testWidgets(
    'Startup falls back to OnboardingScreen if session restore throws',
    (tester) async {
      final api = _ThrowingSessionApi();
      await tester.pumpWidget(SmctiApp(api: api));

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(
        tester.widget<OnboardingScreen>(find.byType(OnboardingScreen)).api,
        same(api),
      );
    },
  );
}

class _ThrowingSessionApi extends FakePortalApi {
  @override
  Future<Student?> getCurrentStudent() async {
    throw AssertionError('Supabase not initialized');
  }
}
