import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/frontend/widgets/announcements_card.dart';

void main() {
  Widget host(Future<List<Announcement>> future) =>
      MaterialApp(home: Scaffold(body: AnnouncementsCard(future: future)));

  testWidgets('shows what the console sent', (tester) async {
    final a = Announcement.fromMap({
      'type': 'change',
      'title': 'Career Fair moved',
      'message': 'Now Tuesday, 9:00 AM.',
      'event_title': 'Career Fair 2026',
      'publish_at': '2027-01-05T00:00:00+00:00',
    });
    await tester.pumpWidget(host(Future.value([a])));
    await tester.pump();
    expect(find.text('Career Fair moved'), findsOneWidget);
    expect(find.textContaining('Career Fair 2026'), findsOneWidget);
  });

  testWidgets('a failed load says so', (tester) async {
    await tester.pumpWidget(host(Future.delayed(Duration.zero, () => throw 'offline')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load'), findsOneWidget);
  });
}
