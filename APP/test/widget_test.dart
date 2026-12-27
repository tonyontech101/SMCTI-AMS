import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/app.dart';

void main() {
  testWidgets('Shows the splash until startup completes, then shows sign in', (
    tester,
  ) async {
    final startup = Completer<void>();
    await tester.pumpWidget(SmctiApp(initialize: () => startup.future));
    expect(find.text('Your campus.\nCloser than ever.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Getting your student space ready'), findsOneWidget);

    startup.complete();
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Marian.'), findsOneWidget);
    final next = find.text('Continue with student ID');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Enter your student ID.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'C240901');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Last name password'), findsOneWidget);
    final changeId = find.text('Change student ID');
    await tester.ensureVisible(changeId);
    await tester.tap(changeId);
    await tester.pumpAndSettle();
    expect(find.text('C240901'), findsOneWidget);
  });
}
