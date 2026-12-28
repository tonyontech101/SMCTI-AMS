import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/frontend/screens/onboarding/onboarding_screen.dart';

void main() {
  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets('Onboarding fits $size and supports enlarged text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> show(double scale) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
                padding: EdgeInsets.only(bottom: size.height > 800 ? 34 : 0),
              ),
              child: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final start = find.text('Get started');
      final heroPhoto = find.byType(Image);
      final checkInCard = find.bySemanticsLabel(
        "Example notification: You're checked in, Foundation Day, 7:42 AM",
      );

      for (final scale in [1.0, 2.0]) {
        await show(scale);
        expect(start.hitTestable(), findsOneWidget);
        expect(tester.getTopLeft(heroPhoto).dy, 0);
        if (size.width <= 480) {
          expect(
            tester.getTopLeft(checkInCard).dy,
            greaterThanOrEqualTo(size.width * 0.72 - 1),
          );
        }
      }
    });
  }

  testWidgets('Get started opens the student sign in screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
