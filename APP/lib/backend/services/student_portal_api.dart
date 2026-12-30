import '../models/alert_settings.dart';
import '../models/announcement.dart';
import '../models/student.dart';

/// App-facing contract for student, attendance, event, alert, and feedback features.
/// Widgets depend on this interface so tests and alternate adapters can swap
/// implementations without rewriting presentation code.
abstract interface class StudentPortalApi {
  Future<Student?> getCurrentStudent();
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String password,
    bool keepSignedIn = true,
  });
  Future<void> signOut();
  Future<Student> updateStudentProfile({
    required int studentId,
    required String fullName,
    String? programCode,
    String? yearLevel,
    String? semester,
    String? schoolYear,
    String? religion,
  });

  Future<Map<String, dynamic>> getStudentTotals(int studentId);
  Future<List<Map<String, dynamic>>> getAttendanceHistory(int studentId);
  Future<List<Map<String, dynamic>>> getActiveEvents();
  Future<List<Announcement>> getAnnouncements({String? programCode});

  Future<AlertSettings> getAlertSettings(int studentId);
  Future<void> saveAlertSettings({
    required int studentId,
    required AlertSettings settings,
  });

  Future<Set<int>> getEventReminders(int studentId);
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  });

  Future<Set<int>> getEventRegistrations(int studentId);
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  });

  Future<Set<String>> getReadAlertIds(int studentId);
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  });

  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  });
}
