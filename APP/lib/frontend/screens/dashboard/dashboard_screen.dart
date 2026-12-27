import 'package:material_ui/material_ui.dart';

import '../../../backend/models/announcement.dart';
import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../../widgets/announcements_card.dart';
import '../attendance_history/attendance_history_screen.dart';
import '../feedback/feedback_screen.dart';
import '../login/login_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Student student;
  const DashboardScreen({super.key, required this.student});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _totalsFuture;

  late Future<List<Announcement>> _announcementsFuture;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _load();
    // Reopening the app brings in anything sent while it was away.
    _lifecycle = AppLifecycleListener(
      onResume: () => setState(_loadAnnouncements),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _loadAnnouncements() {
    _announcementsFuture = AppApi.instance.getAnnouncements(
      programCode: widget.student.programCode,
    );
  }

  void _load() {
    _totalsFuture = AppApi.instance.getStudentTotals(widget.student.id);
    _loadAnnouncements();
  }

  Future<void> _refresh() async {
    setState(_load);
    await _totalsFuture;
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Attendance'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text('Student ID: ${student.studentNo}'),
                    Text('Program: ${student.programLabel}'),
                    if (student.rfidUid != null && student.rfidUid!.isNotEmpty)
                      Text('RFID UID: ${student.rfidUid}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<Map<String, dynamic>>(
              future: _totalsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Error loading totals: ${snapshot.error}'),
                    ),
                  );
                }

                final totals = snapshot.data ?? const <String, dynamic>{};
                final points = totals['total_points'] ?? 0;
                final events = totals['total_events_attended'] ?? 0;

                return Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.stars_rounded,
                        label: 'Total Points',
                        value: '$points',
                        color: const Color(0xFFF9A825),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.event_available,
                        label: 'Events Attended',
                        value: '$events',
                        color: const Color(0xFF2E7D32),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Announcements',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            AnnouncementsCard(future: _announcementsFuture),
            const SizedBox(height: 16),
            Text(
              'Actions',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Attendance History'),
                    subtitle: const Text(
                      'See events you attended and points earned',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AttendanceHistoryScreen(student: student),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.feedback_outlined),
                    title: const Text('Feedback / Report'),
                    subtitle: const Text(
                      'Send feedback or report an event issue',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => FeedbackScreen(student: student),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tip: Tap your RFID ID on the event sensor to record attendance. Your points update after the scan is recorded.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label),
          ],
        ),
      ),
    );
  }
}
