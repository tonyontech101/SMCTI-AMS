import 'student_portal_api.dart';
import 'supabase_service.dart';

/// Single app entry point for backend operations.
/// Replace this implementation when a remote API adapter is ready.
class AppApi {
  AppApi._();
  static StudentPortalApi get instance => SupabaseService.instance;
}
