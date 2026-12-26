import 'package:material_ui/material_ui.dart';

import '../../backend/models/announcement.dart';

/// The dashboard's list of announcements. A failed load stays inside this card.
class AnnouncementsCard extends StatelessWidget {
  const AnnouncementsCard({super.key, required this.future});

  final Future<List<Announcement>> future;

  static const _icons = {
    'change': Icons.campaign_outlined,
    'reminder': Icons.alarm,
    'tapout': Icons.logout,
  };

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Announcement>>(
      future: future,
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <Announcement>[];
        final dates = MaterialLocalizations.of(context);
        final note = snapshot.hasError
            ? 'Could not load announcements. Pull down to try again.'
            : items.isEmpty
            ? (snapshot.connectionState == ConnectionState.waiting
                  ? 'Loading…'
                  : 'No announcements yet.')
            : null;

        return Card(
          child: note != null
              ? ListTile(title: Text(note))
              : Column(
                  children: [
                    for (final a in items)
                      ListTile(
                        leading: Icon(_icons[a.type] ?? Icons.campaign_outlined),
                        title: Text(a.title),
                        subtitle: Text(
                          [
                            a.message,
                            ?a.eventTitle,
                            '${dates.formatShortMonthDay(a.publishedAt)}, '
                                '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(a.publishedAt))}',
                          ].join('\n'),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}
