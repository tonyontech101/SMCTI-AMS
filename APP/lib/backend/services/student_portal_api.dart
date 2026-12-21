import '../models/student.dart';

/// App-facing contract for student, attendance, event, and feedback features.
/// Widgets depend on this interface so the implementation can move to a remote
/// API without requiring presentation rewrites.
abstract interface class StudentPortalApi {
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String lastNamePassword,
  });
  Future<Map<String, dynamic>> getStudentTotals(int studentId);
  Future<List<Map<String, dynamic>>> getAttendanceHistory(int studentId);
  Future<List<Map<String, dynamic>>> getActiveEvents();
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  });
}
