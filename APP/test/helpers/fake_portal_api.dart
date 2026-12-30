import 'package:smcti_event_app/backend/models/alert_settings.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';

class FakePortalApi implements StudentPortalApi {
  Student? currentStudent;
  AlertSettings alertSettings = const AlertSettings();
  final Set<int> eventReminders = {};
  final Set<int> eventRegistrations = {};
  final Set<String> readAlertIds = {};
  bool signedOut = false;

  @override
  Future<Student?> getCurrentStudent() async => currentStudent;

  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String password,
    bool keepSignedIn = true,
  }) async => null;

  @override
  Future<void> signOut() async {
    signedOut = true;
    currentStudent = null;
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
    final base =
        currentStudent ??
        Student(id: studentId, studentNo: '', fullName: fullName);
    final updated = base.copyWith(
      fullName: fullName,
      programCode: programCode,
      yearLevel: yearLevel,
      semester: semester,
      schoolYear: schoolYear,
      religion: religion,
    );
    currentStudent = updated;
    return updated;
  }

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'student_id': studentId,
    'total_points': 0,
    'total_events_attended': 0,
  };

  @override
  Future<List<Map<String, dynamic>>> getAttendanceHistory(
    int studentId,
  ) async => const [];

  @override
  Future<List<Map<String, dynamic>>> getActiveEvents() async => const [];

  @override
  Future<List<Announcement>> getAnnouncements({String? programCode}) async =>
      const [];

  @override
  Future<AlertSettings> getAlertSettings(int studentId) async => alertSettings;

  @override
  Future<void> saveAlertSettings({
    required int studentId,
    required AlertSettings settings,
  }) async {
    alertSettings = settings;
  }

  @override
  Future<Set<int>> getEventReminders(int studentId) async =>
      Set<int>.from(eventReminders);

  @override
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  }) async {
    if (reminded) {
      eventReminders.add(eventId);
    } else {
      eventReminders.remove(eventId);
    }
  }

  @override
  Future<Set<int>> getEventRegistrations(int studentId) async =>
      Set<int>.from(eventRegistrations);

  @override
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  }) async {
    if (registered) {
      eventRegistrations.add(eventId);
    } else {
      eventRegistrations.remove(eventId);
    }
  }

  @override
  Future<Set<String>> getReadAlertIds(int studentId) async =>
      Set<String>.from(readAlertIds);

  @override
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  }) async {
    for (final key in alertKeys) {
      final trimmed = key.trim();
      if (trimmed.isNotEmpty) readAlertIds.add(trimmed);
    }
  }

  @override
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  }) async {}
}
