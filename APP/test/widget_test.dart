import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/app.dart';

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

    await tester.enterText(find.byKey(const Key('school-id-field')), '2023-01542');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.text('Enter your password.'), findsOneWidget);
  });
}
