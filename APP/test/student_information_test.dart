import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTextField;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/frontend/screens/attendance_history/attendance_history_screen.dart';
import 'package:smcti_event_app/frontend/screens/dashboard/dashboard_screen.dart';
import 'package:smcti_event_app/frontend/screens/profile/student_information_screen.dart';

import 'helpers/fake_portal_api.dart';

class _FakeStudentInfoApi extends FakePortalApi {
  _FakeStudentInfoApi({Student? initialStudent, this.failUpdate = false}) {
    currentStudent = initialStudent;
  }

  final bool failUpdate;
  int updateCalls = 0;

  @override
  Future<Map<String, dynamic>> getStudentTotals(int studentId) async => {
    'total_events_attended': 18,
    'total_points': 46,
  };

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
    updateCalls++;
    if (failUpdate) {
      throw Exception('postgres 42501: immutable column student_no');
    }
    return super.updateStudentProfile(
      studentId: studentId,
      fullName: fullName,
      programCode: programCode,
      yearLevel: yearLevel,
      semester: semester,
      schoolYear: schoolYear,
      religion: religion,
    );
  }
}

void main() {
  const student = Student(
    id: 1,
    studentNo: '2023-01542',
    fullName: 'Juan M. Dela Cruz',
    programCode: 'BSIT',
    programName: 'Information Technology',
    programHead: 'Engr. Roberto Santos',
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
              child: const StudentInformationScreen(student: student),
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
        MaterialApp(home: StudentInformationScreen(student: mapped)),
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
            api: _FakeStudentInfoApi(initialStudent: student),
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

      // All 6 requested fields; unset optional fields show 'Not set'
      expect(find.text('Student name'), findsOneWidget);
      expect(find.text('Juan M. Dela Cruz'), findsAtLeastNWidgets(1));
      expect(find.text('ID number'), findsOneWidget);
      expect(find.text('2023-01542'), findsAtLeastNWidgets(1));
      expect(find.text('Course and year'), findsOneWidget);
      expect(find.text('BSIT — 3rd Year'), findsAtLeastNWidgets(1));
      expect(find.text('Semester'), findsOneWidget);
      expect(find.text('SY'), findsOneWidget);
      expect(find.text('Religion'), findsOneWidget);
      expect(find.text('Not set'), findsNWidgets(3));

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
    'Editing Student information keeps ID read-only and persists the 5 mutable fields to Profile and Activity Card',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeStudentInfoApi(initialStudent: student);
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Student information from Profile.
      await tester.tap(find.byKey(const Key('profile-student-info-row')));
      await tester.pumpAndSettle();

      // Enter Edit mode: ID number must stay read-only.
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('student-info-id-field')), findsNothing);
      expect(find.text('2023-01542'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('student-info-name-field')),
        'Juan Miguel Dela Cruz',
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

      expect(api.updateCalls, 1);
      expect(api.currentStudent?.fullName, 'Juan Miguel Dela Cruz');
      expect(api.currentStudent?.studentNo, '2023-01542');
      expect(api.currentStudent?.religion, 'Baptist');
      expect(api.currentStudent?.programCode, 'BSIT');
      expect(api.currentStudent?.yearLevel, '4th Year');
      expect(api.currentStudent?.semester, '2nd Semester');
      expect(api.currentStudent?.schoolYear, '2027–2028');
      expect(api.currentStudent?.programHead, 'Engr. Roberto Santos');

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
        find.textContaining('2023-01542', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Baptist', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Engr. Roberto Santos'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Navigate back to Student information, then back to Profile and verify synced.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('student-info-back-button')));
      await tester.pumpAndSettle();

      expect(find.text('Juan Miguel Dela Cruz'), findsOneWidget);
      expect(find.text('2023-01542'), findsOneWidget);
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

  testWidgets(
    'Failed Student information save shows safe error banner, keeps edit mode, and does not overwrite Profile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final api = _FakeStudentInfoApi(
        initialStudent: student,
        failUpdate: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            student: student,
            api: api,
            now: DateTime(2026, 12, 12, 12, 10),
            initialTab: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile-student-info-row')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('student-info-name-field')),
        'Unsaved Name',
      );
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      expect(api.updateCalls, 1);
      expect(
        find.byKey(const Key('student-info-error-banner')),
        findsOneWidget,
      );
      expect(
        find.text('Could not save student information. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('42501'), findsNothing);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Unsaved Name'), findsOneWidget);

      // Back button retries save; while still failing it stays on screen.
      await tester.tap(find.byKey(const Key('student-info-back-button')));
      await tester.pumpAndSettle();
      expect(api.updateCalls, 2);
      expect(
        find.byKey(const Key('student-info-error-banner')),
        findsOneWidget,
      );

      // Existing Profile stays unchanged if user dismisses via system back.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Juan M. Dela Cruz'), findsOneWidget);
      expect(find.text('Unsaved Name'), findsNothing);
    },
  );

  testWidgets(
    'Editing a student without a program saves other fields without sending SMCTI as programCode',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const unassignedStudent = Student(
        id: 5,
        studentNo: 'C240901',
        fullName: 'Alex',
        religion: 'Roman Catholic',
      );
      String? capturedProgramCode = 'sentinel';
      String? capturedYearLevel = 'sentinel';
      String? capturedSemester;

      await tester.pumpWidget(
        MaterialApp(
          home: StudentInformationScreen(
            student: unassignedStudent,
            onSaveStudent:
                ({
                  required fullName,
                  programCode,
                  yearLevel,
                  semester,
                  schoolYear,
                  religion,
                }) async {
                  capturedProgramCode = programCode;
                  capturedYearLevel = yearLevel;
                  capturedSemester = semester;
                  return unassignedStudent.copyWith(
                    fullName: fullName,
                    programCode: programCode,
                    yearLevel: yearLevel,
                    semester: semester,
                    schoolYear: schoolYear,
                    religion: religion,
                  );
                },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      // Course and year field should be empty instead of the fallback label.
      final courseField = tester.widget<CupertinoTextField>(
        find.byKey(const Key('student-info-course-field')),
      );
      expect(courseField.controller?.text, isEmpty);

      await tester.enterText(
        find.byKey(const Key('student-info-semester-field')),
        '1st Semester',
      );
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('student-info-error-banner')), findsNothing);
      expect(capturedProgramCode, isNull);
      expect(capturedYearLevel, isNull);
      expect(capturedSemester, '1st Semester');
      expect(find.text('1st Semester'), findsOneWidget);
    },
  );

  testWidgets(
    'Invalid program code FormatException surfaces a clear error message',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: StudentInformationScreen(
            student: student,
            onSaveStudent:
                ({
                  required fullName,
                  programCode,
                  yearLevel,
                  semester,
                  schoolYear,
                  religion,
                }) async {
                  throw const FormatException(
                    'Unknown program code. Use a valid code like BSIT, BSCS, or BSN.',
                  );
                },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('student-info-course-field')),
        'NOPE — 2nd Year',
      );
      await tester.tap(find.byKey(const Key('student-info-edit-button')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Unknown program code. Use a valid code like BSIT, BSCS, or BSN.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AttendanceHistoryScreen uses Student.programHead without hardcoded BSIT signatory',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const bscsStudent = Student(
        id: 2,
        studentNo: '2024-00012',
        fullName: 'Ana Reyes',
        programCode: 'BSCS',
        programHead: 'Prof. Clarissa Mendoza',
        yearLevel: '2nd Year',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceHistoryScreen(
            student: bscsStudent,
            api: _FakeStudentInfoApi(initialStudent: bscsStudent),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prof. Clarissa Mendoza'), findsOneWidget);
      expect(find.text('Program Head, BSCS'), findsOneWidget);
      expect(find.text('Engr. Roberto Santos'), findsNothing);

      const bsitWithoutHead = Student(
        id: 3,
        studentNo: '2024-00099',
        fullName: 'Carlo Lim',
        programCode: 'BSIT',
        programHead: null,
        yearLevel: '1st Year',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceHistoryScreen(
            student: bsitWithoutHead,
            api: _FakeStudentInfoApi(initialStudent: bsitWithoutHead),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Engr. Roberto Santos'), findsNothing);
      expect(find.text('Program Head, BSIT'), findsOneWidget);
    },
  );
}
