import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../../../backend/services/student_portal_api.dart';

class FeedbackScreen extends StatefulWidget {
  final Student student;
  final StudentPortalApi? api;
  const FeedbackScreen({super.key, required this.student, this.api});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _messageController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _eventsFuture;

  int? _selectedEventId;
  String _type = 'feedback';
  int _rating = 5;
  bool _submitting = false;

  StudentPortalApi get _api => widget.api ?? AppApi.instance;

  @override
  void initState() {
    super.initState();
    _eventsFuture = _api.getActiveEvents();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final message = _messageController.text.trim();
    if (_selectedEventId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an event.')));
      return;
    }
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your message.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await _api.submitFeedback(
        eventId: _selectedEventId!,
        studentId: widget.student.id,
        type: _type,
        message: message,
        rating: _type == 'feedback' ? _rating : null,
      );

      if (!mounted) return;
      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _type == 'report' ? 'Report submitted.' : 'Feedback submitted.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit feedback. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback / Report')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _eventsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Could not load events. Please try again.'),
              ),
            );
          }

          final events = snapshot.data ?? const <Map<String, dynamic>>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<int>(
                initialValue: _selectedEventId,
                decoration: const InputDecoration(
                  labelText: 'Event',
                  border: OutlineInputBorder(),
                ),
                items: events
                    .map(
                      (e) => DropdownMenuItem<int>(
                        value: e['id'] as int,
                        child: Text(e['title']?.toString() ?? 'Event'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedEventId = v),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'feedback',
                    label: const Text('Feedback'),
                    icon: SvgPicture.asset(
                      'assets/icons/feedback_thumbs_up.svg',
                      width: 18,
                      height: 18,
                      excludeFromSemantics: true,
                    ),
                  ),
                  ButtonSegment(
                    value: 'report',
                    label: const Text('Report'),
                    icon: SvgPicture.asset(
                      'assets/icons/feedback_report.svg',
                      width: 18,
                      height: 18,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 12),
              if (_type == 'feedback')
                DropdownButtonFormField<int>(
                  initialValue: _rating,
                  decoration: const InputDecoration(
                    labelText: 'Rating',
                    border: OutlineInputBorder(),
                  ),
                  items: const [1, 2, 3, 4, 5]
                      .map(
                        (r) => DropdownMenuItem<int>(
                          value: r,
                          child: Text('$r / 5'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _rating = v ?? 5),
                ),
              if (_type == 'feedback') const SizedBox(height: 12),
              TextField(
                controller: _messageController,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: _type == 'report'
                      ? 'Report details'
                      : 'Your feedback',
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : SvgPicture.asset(
                        'assets/icons/feedback_send.svg',
                        width: 18,
                        height: 18,
                        excludeFromSemantics: true,
                      ),
                label: Text(_submitting ? 'Submitting...' : 'Submit'),
              ),
            ],
          );
        },
      ),
    );
  }
}
