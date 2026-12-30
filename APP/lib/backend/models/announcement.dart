/// A message the organizer console sent to students.
class Announcement {
  const Announcement({
    this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.publishedAt,
    this.eventTitle,
  });

  final String? id;
  final String type; // change, reminder or tapout
  final String title;
  final String message;
  final DateTime publishedAt;
  final String? eventTitle;

  factory Announcement.fromMap(Map<String, dynamic> map) => Announcement(
    id: map['id']?.toString(),
    type: (map['type'] ?? '').toString(),
    title: (map['title'] ?? '').toString(),
    message: (map['message'] ?? '').toString(),
    eventTitle: map['event_title']?.toString(),
    publishedAt: DateTime.parse(map['publish_at'].toString()).toLocal(),
  );
}
