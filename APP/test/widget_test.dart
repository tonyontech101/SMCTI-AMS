import 'package:flutter_test/flutter_test.dart';
import 'package:smcti_event_app/app.dart';

void main() {
  testWidgets('App renders login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const SmctiApp());
    expect(find.text('SMCTI Event Attendance'), findsOneWidget);
  });
}