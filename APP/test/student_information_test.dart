import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/student_portal_api.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/profile/student_information_screen.dart';

class _FakeStudentInfoApi implements StudentPortalApi {
  @override
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String lastNamePassword,
  }) async => null;

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 18,
    'total_points': 46,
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
  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  }) async {}
}

void main() {
  const student = Student(
    id: 1,
    studentNo: '2023-01542',
    fullName: 'Juan M. Dela Cruz',
    programCode: 'BSIT',
    programName: 'Information Technology',
    yearLevel: '3rd Year',
  );

  for (final size in [
    const Size(375, 667),
    const Size(390, 844),
    const Size(320, 568),
    const Size(844, 390),
  ]) {
    testWidgets('Student information fits $size and supports enlarged text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
                padding: EdgeInsets.only(
                  top: size.height > 800 ? 44 : 20,
                  bottom: size.height > 800 ? 34 : 0,
                ),
              ),
              child: StudentInformationScreen(
                student: student,
                now: DateTime(2026, 12, 12, 12, 10),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Student information'), findsOneWidget);
        expect(find.byType(SvgPicture), findsWidgets);
      }
    });
  }

  testWidgets(
    'Student information displays explicit semester, SY, and religion from map',
    (tester) async {
      final mapped = Student.fromMap({
        'id': 7,
        'student_no': '2024-00881',
        'full_name': 'Maria Clara Santos',
        'year_level': '2nd Year',
        'semester': '2nd Semester',
        'school_year': '2026–2027',
        'religion': 'Evangelical Christian',
        'programs': {'code': 'BSN', 'name': 'Nursing'},
      });

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: StudentInformationScreen(
            student: mapped,
            now: DateTime(2026, 12, 12, 12, 10),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Clara Santos'), findsAtLeastNWidgets(1));
      expect(find.text('BSN — 2nd Year'), findsAtLeastNWidgets(1));
      expect(find.text('2nd Semester'), findsOneWidget);
      expect(find.text('2026–2027'), findsOneWidget);
      expect(find.text('2024-00881'), findsOneWidget);
      expect(find.text('Evangelical Christian'), findsOneWidget);
    },
  );

  testWidgets(
    'Student information opens from Profile, renders all 6 required fields with custom SVGs, and navigates back',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _FakeStudentInfoApi(),
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile-student-info-row')));
      await tester.pumpAndSettle();

      // Screen title & back button (not bottom sheet)
      expect(find.text('Student information'), findsOneWidget);
      expect(find.byKey(const Key('student-info-back-button')), findsOneWidget);

      // All 6 requested fields & fallback values
      expect(find.text('Student name'), findsOneWidget);
      expect(find.text('Juan M. Dela Cruz'), findsAtLeastNWidgets(1));
      expect(find.text('ID number'), findsOneWidget);
      expect(find.text('2023-01542'), findsAtLeastNWidgets(1));
      expect(find.text('Course and year'), findsOneWidget);
      expect(find.text('BSIT — 3rd Year'), findsAtLeastNWidgets(1));
      expect(find.text('Semester'), findsOneWidget);
      expect(find.text('1st Semester'), findsOneWidget);
      expect(find.text('SY'), findsOneWidget);
      expect(find.text('2026–2027'), findsOneWidget);
      expect(find.text('Religion'), findsOneWidget);
      expect(find.text('Roman Catholic'), findsOneWidget);

      // Custom SVGs rendered for back arrow, avatar, and all 6 field icons
      expect(
        find.byType(SvgPicture).evaluate().length,
        greaterThanOrEqualTo(8),
      );

      // Back returns cleanly to Profile
      await tester.tap(find.byKey(const Key('student-info-back-button')));
      await tester.pumpAndSettle();
      expect(find.text('Ready to tap'), findsOneWidget);
    },
  );

  testWidgets(
    'Editing Student information syncs all 6 fields to Attendance Activity Card and Profile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: _FakeStudentInfoApi(),
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Student information from Profile.
      await tester.tap(find.byKey(const Key('profile-student-info-row')));
      await tester.pumpAndSettle();

      // Enter Edit mode and update fields.
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('student-info-name-field')),
        'Juan Miguel Dela Cruz',
      );
      await tester.enterText(
        find.byKey(const Key('student-info-id-field')),
        '2023-09999',
      );
      await tester.enterText(
        find.byKey(const Key('student-info-religion-field')),
        'Baptist',
      );
      await tester.enterText(
        find.byKey(const Key('student-info-course-field')),
        'BSIT — 4th Year',
      );
      await tester.enterText(
        find.byKey(const Key('student-info-semester-field')),
        '2nd Semester',
      );
      await tester.enterText(
        find.byKey(const Key('student-info-sy-field')),
        '2027–2028',
      );

      // Save changes.
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      // Open Attendance Activity Card directly from Student information.
      final openAttendance = find.byKey(
        const Key('student-info-attendance-row'),
      );
      await tester.ensureVisible(openAttendance);
      await tester.tap(openAttendance);
      await tester.pumpAndSettle();

      expect(find.text('Activity card'), findsOneWidget);
      expect(
        find.textContaining('Juan Miguel Dela Cruz', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('BSIT — 4th Year', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('2nd Semester', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('2027–2028', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('2023-09999', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Baptist', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Navigate back to Student information, then back to Profile and verify synced.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('student-info-back-button')));
      await tester.pumpAndSettle();

      expect(find.text('Juan Miguel Dela Cruz'), findsOneWidget);
      expect(find.text('2023-09999'), findsOneWidget);
      expect(find.text('BSIT, 4th Year'), findsOneWidget);

      // Opening Attendance from Profile also reflects the updated Student fields.
      await tester.tap(find.byKey(const Key('profile-attendance-row')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Baptist', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('2027–2028', findRichText: true),
        findsOneWidget,
      );
    },
  );
}
