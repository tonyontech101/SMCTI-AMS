import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/alert_settings.dart';
import '../models/announcement.dart';
import '../models/student.dart';
import 'student_portal_api.dart';

class SupabaseService implements StudentPortalApi {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  static const _keepSignedInKey = 'smcti_keep_signed_in';
  static const _studentSelect =
      'id, student_no, full_name, program_id, year_level, semester, school_year, religion, rfid_uid, programs(code, name, program_head)';

  static const Map<String, String> _legacyAudienceVariants = {
    'BSED': 'BSEd',
    'BSPSYCH': 'BSPsych',
    'BSCRIM': 'BSCrim',
  };

  static String studentEmailForId(String studentNo) =>
      '${studentNo.trim().toLowerCase()}@student.smcti.local';

  static List<String> announcementAudiencesFor(String? programCode) {
    final trimmed = programCode?.trim() ?? '';
    if (trimmed.isEmpty) return const ['all'];
    final upper = trimmed.toUpperCase();
    final legacy = _legacyAudienceVariants[upper];
    return <String>{'all', trimmed, upper, ?legacy}.toList(growable: false);
  }

  static String? normalizeProgramCode(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed.toUpperCase();
  }

  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<Student?> getCurrentStudent() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keepSignedInKey) == false) {
      await _client.auth.signOut();
      return null;
    }

    final data = await _client
        .from('students')
        .select(_studentSelect)
        .eq('auth_user_id', user.id)
        .maybeSingle();

    return data == null
        ? null
        : Student.fromMap(Map<String, dynamic>.from(data));
  }

  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String password,
    bool keepSignedIn = true,
  }) async {
    final normalizedStudentNo = studentNo.trim();
    final normalizedPassword = password.trim();

    if (normalizedStudentNo.isEmpty) {
      throw Exception('Please enter your Student ID.');
    }
    if (normalizedPassword.isEmpty) {
      throw Exception('Please enter your password.');
    }

    final AuthResponse response;
    try {
      response = await _client.auth.signInWithPassword(
        email: studentEmailForId(normalizedStudentNo),
        password: normalizedPassword,
      );
    } on AuthException {
      throw Exception('Invalid School ID or password.');
    }

    final user = response.user;
    if (user == null) {
      throw Exception('Invalid School ID or password.');
    }

    final Map<String, dynamic>? data;
    try {
      final row = await _client
          .from('students')
          .select(_studentSelect)
          .eq('auth_user_id', user.id)
          .maybeSingle();
      data = row == null ? null : Map<String, dynamic>.from(row);
    } catch (_) {
      await signOut();
      throw Exception('Unable to load your student profile. Please try again.');
    }

    if (data == null) {
      await signOut();
      throw Exception('Student account is not linked yet. Contact campus ICT.');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keepSignedInKey, keepSignedIn);

    return Student.fromMap(data);
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keepSignedInKey);
    await _client.auth.signOut();
  }

  @override
  Future<Student> updateStudentProfile({
    required int studentId,
    required String fullName,
    String? programCode,
    String? yearLevel,
    String? semester,
    String? schoolYear,
    String? religion,
  }) async {
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'year_level': _nullableTrimmed(yearLevel),
      'semester': _nullableTrimmed(semester),
      'school_year': _nullableTrimmed(schoolYear),
      'religion': _nullableTrimmed(religion),
    };

    final normalizedProgram = normalizeProgramCode(programCode);
    if (normalizedProgram != null) {
      final programRow = await _client
          .from('programs')
          .select('id')
          .ilike('code', normalizedProgram)
          .maybeSingle();
      if (programRow == null) {
        throw const FormatException(
          'Unknown program code. Use a valid code like BSIT, BSCS, or BSN.',
        );
      }
      payload['program_id'] = programRow['id'];
    }

    final data = await _client
        .from('students')
        .update(payload)
        .eq('id', studentId)
        .select(_studentSelect)
        .single();

    return Student.fromMap(Map<String, dynamic>.from(data));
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
          'id, title, event_type, points, event_date, end_time, tap_in_start, tap_in_cutoff, tap_out_start, tap_out_end, location, is_active, is_published, is_required, attire, organizer',
        )
        .or('is_published.eq.true,is_active.eq.true')
        .order('event_date', ascending: true);

    return List<Map<String, dynamic>>.from(data);
  }

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async {
    var query = _client
        .from('announcements')
        .select('id, type, title, message, event_title, publish_at')
        .inFilter('audience', announcementAudiencesFor(programCode));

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
  Future<AlertSettings> getAlertSettings(int studentId) async {
    final data = await _client
        .from('student_alert_settings')
        .select()
        .eq('student_id', studentId)
        .maybeSingle();

    if (data == null) return const AlertSettings();
    return AlertSettings.fromMap(Map<String, dynamic>.from(data));
  }

  @override
  Future<void> saveAlertSettings({
    required int studentId,
    required AlertSettings settings,
  }) async {
    await _client
        .from('student_alert_settings')
        .upsert(settings.toMap(studentId: studentId), onConflict: 'student_id');
  }

  @override
  Future<Set<int>> getEventReminders(int studentId) async {
    final data = await _client
        .from('event_reminders')
        .select('event_id')
        .eq('student_id', studentId);

    return {for (final row in data) _asInt(row['event_id'])};
  }

  @override
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  }) async {
    if (reminded) {
      await _client
          .from('event_reminders')
          .upsert(
            {'student_id': studentId, 'event_id': eventId},
            onConflict: 'student_id,event_id',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('event_reminders')
          .delete()
          .eq('student_id', studentId)
          .eq('event_id', eventId);
    }
  }

  @override
  Future<Set<int>> getEventRegistrations(int studentId) async {
    final data = await _client
        .from('event_registrations')
        .select('event_id')
        .eq('student_id', studentId);

    return {for (final row in data) _asInt(row['event_id'])};
  }

  @override
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  }) async {
    if (registered) {
      await _client
          .from('event_registrations')
          .upsert(
            {'student_id': studentId, 'event_id': eventId},
            onConflict: 'student_id,event_id',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('event_registrations')
          .delete()
          .eq('student_id', studentId)
          .eq('event_id', eventId);
    }
  }

  @override
  Future<Set<String>> getReadAlertIds(int studentId) async {
    final data = await _client
        .from('student_alert_reads')
        .select('alert_key')
        .eq('student_id', studentId);

    return {
      for (final row in data)
        if ((row['alert_key'] ?? '').toString().trim().isNotEmpty)
          row['alert_key'].toString().trim(),
    };
  }

  @override
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  }) async {
    final keys = {
      for (final key in alertKeys)
        if (key.trim().isNotEmpty) key.trim(),
    };
    if (keys.isEmpty) return;

    await _client
        .from('student_alert_reads')
        .upsert(
          [
            for (final key in keys) {'student_id': studentId, 'alert_key': key},
          ],
          onConflict: 'student_id,alert_key',
          ignoreDuplicates: true,
        );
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

  static String? _nullableTrimmed(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.parse(value.toString());
  }
}
