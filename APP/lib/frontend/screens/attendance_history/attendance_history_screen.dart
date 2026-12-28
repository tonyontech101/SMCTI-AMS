import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final Student student;
  const AttendanceHistoryScreen({super.key, required this.student});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppApi.instance.getAttendanceHistory(widget.student.id);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = AppApi.instance.getAttendanceHistory(widget.student.id);
    });
    await _future;
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';
    final dt = DateTime.tryParse(value.toString());
    if (dt == null) return value.toString();
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance History')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Error: ${snapshot.error}'),
                  ),
                ],
              );
            }

            final items = snapshot.data ?? const <Map<String, dynamic>>[];
            if (items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 80),
                  Center(
                    child: SvgPicture.asset(
                      'assets/icons/attendance_empty.svg',
                      width: 56,
                      height: 56,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(child: Text('No attended events yet.')),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text('${item['points'] ?? 0}'),
                    ),
                    title: Text(item['event_title']?.toString() ?? 'Event'),
                    subtitle: Text(
                      '${item['event_type'] ?? 'Event'} • ${_formatDate(item['attended_at'])}\nStatus: ${item['status'] ?? '-'}',
                    ),
                    isThreeLine: true,
                    trailing: Text('+${item['points'] ?? 0} pts'),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
