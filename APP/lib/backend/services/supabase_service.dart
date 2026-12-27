import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/announcement.dart';
import '../models/student.dart';
import 'student_portal_api.dart';

class SupabaseService implements StudentPortalApi {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get _client => Supabase.instance.client;

  /// Login using Student ID and last name (ALL CAPS) as password.
  ///
  /// Compatibility behavior:
  /// - Accepts a match against the stored `students.pin` value (recommended place to store the last-name password now)
  /// - Also accepts a match against the last name extracted from `full_name`
  ///   (supports "LAST, FIRST" and "FIRST LAST" formats)
  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String lastNamePassword,
  }) async {
    final normalizedStudentNo = studentNo.trim();
    final normalizedPassword = lastNamePassword.trim().toUpperCase();

    if (normalizedStudentNo.isEmpty) {
      throw Exception('Please enter your Student ID.');
    }
    if (normalizedPassword.isEmpty) {
      throw Exception('Please enter your last name password.');
    }

    final data = await _client
        .from('students')
        .select(
          'id, student_no, full_name, program_id, rfid_uid, pin, programs(code, name)',
        )
        .eq('student_no', normalizedStudentNo)
        .maybeSingle();

    if (data == null) return null;

    final row = Map<String, dynamic>.from(data);
    final storedPin = row['pin']?.toString().trim().toUpperCase();
    final fullName = (row['full_name'] ?? '').toString();
    final extractedLastName = _extractLastName(fullName).toUpperCase();

    final pinMatches =
        storedPin != null &&
        storedPin.isNotEmpty &&
        storedPin == normalizedPassword;
    final lastNameMatches =
        extractedLastName.isNotEmpty && extractedLastName == normalizedPassword;

    if (!pinMatches && !lastNameMatches) {
      throw Exception('Invalid password. Use your last name in ALL CAPS.');
    }

    return Student.fromMap(row);
  }

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async {
    final data = await _client
        .from('student_points_total')
        .select()
        .eq('student_id', studentId)
        .maybeSingle();

    if (data == null) {
      return {
        'student_id': studentId,
        'total_points': 0,
        'total_events_attended': 0,
      };
    }
    return Map<String, dynamic>.from(data);
  }

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(int studentId) async {
    final data = await _client
        .from('student_attendance_summary')
        .select()
        .eq('student_id', studentId)
        .order('attended_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async {
    final data = await _client
        .from('events')
        .select(
          'id, title, event_type, points, event_date, location, is_active',
        )
        .eq('is_active', true)
        .order('event_date', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async {
    var query = _client
        .from('announcements')
        .select('type, title, message, event_title, publish_at')
        .inFilter('audience', ['all', ?programCode]);

    // Scheduled rows stay hidden until due: the database's read rule does that.
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => null,
    };
    if (platform != null) query = query.contains('platforms', [platform]);

    final data = await query.order('publish_at', ascending: false).limit(10);
    return data.map(Announcement.fromMap).toList();
  }

  @override
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type, // feedback or report
    required String message,
    int? rating,
  }) async {
    await _client.from('event_feedback').insert({
      'event_id': eventId,
      'student_id': studentId,
      'type': type,
      'message': message.trim(),
      'rating': rating,
    });
  }

  String _extractLastName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.contains(',')) {
      return trimmed.split(',').first.trim();
    }
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    return parts.last;
  }
}
