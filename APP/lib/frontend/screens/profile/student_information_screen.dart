import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../../../backend/models/student.dart';
import '../dashboard/home_widgets.dart';

const _kPressedHighlight = Color(0xFFF2F4FA);

typedef SaveStudentProfileCallback = Future<Student> Function({
  required String fullName,
  String? programCode,
  String? yearLevel,
  String? semester,
  String? schoolYear,
  String? religion,
});

/// Apple HIG inset-grouped Student information screen with custom SVG icons.
///
/// Shares the same 6 fields (`Student name`, `ID number`, `Religion`,
/// `Course and year`, `Semester`, `SY`) shown at the top of the Attendance
/// Activity Card so updates sync immediately across Profile and Attendance.
class StudentInformationScreen extends StatefulWidget {
  const StudentInformationScreen({
    super.key,
    required this.student,
    this.onSaveStudent,
    this.onStudentChanged,
    this.onOpenAttendance,
  });

  final Student student;
  final SaveStudentProfileCallback? onSaveStudent;
  final ValueChanged<Student>? onStudentChanged;
  final VoidCallback? onOpenAttendance;

  @override
  State<StudentInformationScreen> createState() =>
      _StudentInformationScreenState();
}

class _StudentInformationScreenState extends State<StudentInformationScreen> {
  late Student _student = widget.student;
  bool _editing = false;
  bool _saving = false;
  String? _errorMessage;

  late final TextEditingController _nameController;
  late final TextEditingController _religionController;
  late final TextEditingController _courseController;
  late final TextEditingController _semesterController;
  late final TextEditingController _syController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _student.fullName);
    _religionController = TextEditingController(
      text: _student.resolvedReligion,
    );
    _courseController = TextEditingController(
      text: _editableCourseAndYear(_student),
    );
    _semesterController = TextEditingController(
      text: _student.resolvedSemester,
    );
    _syController = TextEditingController(text: _student.resolvedSchoolYear);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _religionController.dispose();
    _courseController.dispose();
    _semesterController.dispose();
    _syController.dispose();
    super.dispose();
  }

  static String _editableCourseAndYear(Student student) {
    final code = (student.programCode ?? '').trim();
    final name = (student.programName ?? '').trim();
    final year = (student.yearLevel ?? '').trim();
    final course = code.isNotEmpty ? code : name;
    if (course.isEmpty) return year;
    if (year.isEmpty) return course;
    return '$course — $year';
  }

  void _syncControllersFromStudent() {
    _nameController.text = _student.fullName;
    _religionController.text = _student.resolvedReligion;
    _courseController.text = _editableCourseAndYear(_student);
    _semesterController.text = _student.resolvedSemester;
    _syController.text = _student.resolvedSchoolYear;
  }

  Future<void> _toggleEdit() async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    if (!_editing) {
      _syncControllersFromStudent();
      setState(() {
        _editing = true;
        _errorMessage = null;
      });
      return;
    }
    await _saveEdits();
  }

  Future<bool> _saveEdits() async {
    if (_saving) return false;
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final religion = _religionController.text.trim();
    final courseRaw = _courseController.text.trim();
    final semester = _semesterController.text.trim();
    final sy = _syController.text.trim();

    final initialCourse = _editableCourseAndYear(_student);
    final String? nextProgramCode;
    final String? nextYearLevel;
    if (courseRaw == initialCourse) {
      nextProgramCode = _student.programCode;
      nextYearLevel = _student.yearLevel;
    } else if (courseRaw.isEmpty) {
      nextProgramCode = _student.programCode;
      nextYearLevel = '';
    } else {
      final (programCode, yearLevel) = _parseCourseAndYear(courseRaw);
      nextProgramCode = programCode ?? _student.programCode;
      nextYearLevel = yearLevel ?? _student.yearLevel;
    }
    final fullName = name.isNotEmpty ? name : _student.fullName;
    final nextSemester = semester;
    final nextSchoolYear = sy;
    final nextReligion = religion;

    if (widget.onSaveStudent != null) {
      setState(() {
        _saving = true;
        _errorMessage = null;
      });
      try {
        final updated = await widget.onSaveStudent!(
          fullName: fullName,
          programCode: nextProgramCode,
          yearLevel: nextYearLevel,
          semester: nextSemester,
          schoolYear: nextSchoolYear,
          religion: nextReligion,
        );
        if (!mounted) return false;
        setState(() {
          _student = updated;
          _editing = false;
          _saving = false;
        });
        widget.onStudentChanged?.call(updated);
        return true;
      } on FormatException catch (e) {
        if (!mounted) return false;
        setState(() {
          _saving = false;
          _errorMessage = e.message;
        });
        return false;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('StudentInformationScreen save failed: $e');
        }
        if (!mounted) return false;
        setState(() {
          _saving = false;
          _errorMessage =
              'Could not save student information. Please try again.';
        });
        return false;
      }
    }

    final updated = _student.copyWith(
      fullName: fullName,
      programCode: nextProgramCode,
      yearLevel: nextYearLevel,
      semester: nextSemester,
      schoolYear: nextSchoolYear,
      religion: nextReligion,
    );
    setState(() {
      _student = updated;
      _editing = false;
      _errorMessage = null;
    });
    widget.onStudentChanged?.call(updated);
    return true;
  }

  (String?, String?) _parseCourseAndYear(String raw) {
    if (raw.isEmpty || raw.toLowerCase() == 'smcti student') {
      return (null, null);
    }
    final sepMatch = RegExp(r'\s*[—–\-,·]\s*').firstMatch(raw);
    if (sepMatch != null) {
      final left = raw.substring(0, sepMatch.start).trim();
      final right = raw.substring(sepMatch.end).trim();
      return (left.isNotEmpty ? left : null, right);
    }
    final spaceIdx = raw.indexOf(' ');
    if (spaceIdx > 0) {
      final first = raw.substring(0, spaceIdx).trim();
      final rest = raw.substring(spaceIdx + 1).trim();
      if (RegExp(r'^[A-Za-z]{2,10}$').hasMatch(first) && rest.isNotEmpty) {
        return (first, rest);
      }
      return (null, raw);
    }
    if (RegExp(r'^[A-Za-z]{2,10}$').hasMatch(raw)) {
      return (raw, '');
    }
    return (null, raw);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final courseAndYear = _student.courseAndYear;
    final semester = _student.resolvedSemester;
    final schoolYear = _student.resolvedSchoolYear;
    final religion = _student.resolvedReligion;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: kHomeBg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Material(
        color: kHomeBg,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: Row(
                      children: [
                        _CircularBackButton(
                          key: const Key('student-info-back-button'),
                          onPressed: _saving
                              ? null
                              : () async {
                                  if (_editing) {
                                    final ok = await _saveEdits();
                                    if (ok && context.mounted) {
                                      Navigator.of(context).maybePop(_student);
                                    }
                                  } else {
                                    Navigator.of(context).maybePop(_student);
                                  }
                                },
                        ),
                        const Spacer(),
                        CupertinoButton(
                          key: const Key('student-info-edit-button'),
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          onPressed: _saving ? null : _toggleEdit,
                          child: Text(
                            _saving ? 'Saving…' : (_editing ? 'Done' : 'Edit'),
                            style: const TextStyle(
                              color: kHomeBlue,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 24),
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            'Student information',
                            style: TextStyle(
                              color: kHomeInk,
                              fontSize: 31,
                              height: 1.12,
                              letterSpacing: -0.9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              key: const Key('student-info-error-banner'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: const ShapeDecoration(
                                color: Color(0xFFFEF2F2),
                                shape: RoundedSuperellipseBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(14),
                                  ),
                                  side: BorderSide(color: Color(0xFFFECACA)),
                                ),
                              ),
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: kHomeAlertRed,
                                  fontSize: 13.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _StudentIdentityHeaderCard(
                          name: _student.fullName,
                          courseAndYear: courseAndYear,
                          studentNo: _student.studentNo,
                        ),
                        const _SectionHeader('Personal'),
                        _GroupedCard(
                          dividerIndent: 56,
                          children: [
                            _DetailRow(
                              iconAsset: 'assets/icons/info_person.svg',
                              label: 'Student name',
                              value: _student.fullName,
                              editing: _editing,
                              controller: _nameController,
                              fieldKey: const Key('student-info-name-field'),
                            ),
                            _DetailRow(
                              iconAsset: 'assets/icons/info_id_badge.svg',
                              label: 'ID number',
                              value: _student.studentNo,
                              tabular: true,
                              editing: false,
                              dimmed: _editing,
                            ),
                            _DetailRow(
                              iconAsset: 'assets/icons/info_religion.svg',
                              label: 'Religion',
                              value: religion.isEmpty ? 'Not set' : religion,
                              placeholder: 'e.g. Roman Catholic',
                              editing: _editing,
                              controller: _religionController,
                              fieldKey: const Key(
                                'student-info-religion-field',
                              ),
                            ),
                          ],
                        ),
                        const _SectionHeader('Academic'),
                        _GroupedCard(
                          dividerIndent: 56,
                          children: [
                            _DetailRow(
                              iconAsset: 'assets/icons/info_course.svg',
                              label: 'Course and year',
                              value: courseAndYear,
                              placeholder: 'e.g. BSIT — 3rd Year',
                              editing: _editing,
                              controller: _courseController,
                              fieldKey: const Key('student-info-course-field'),
                            ),
                            _DetailRow(
                              iconAsset: 'assets/icons/info_semester.svg',
                              label: 'Semester',
                              value: semester.isEmpty ? 'Not set' : semester,
                              placeholder: 'e.g. 1st Semester',
                              editing: _editing,
                              controller: _semesterController,
                              fieldKey: const Key(
                                'student-info-semester-field',
                              ),
                            ),
                            _DetailRow(
                              iconAsset: 'assets/icons/info_school_year.svg',
                              label: 'SY',
                              value: schoolYear.isEmpty
                                  ? 'Not set'
                                  : schoolYear,
                              placeholder: 'e.g. 2026–2027',
                              tabular: true,
                              editing: _editing,
                              controller: _syController,
                              fieldKey: const Key('student-info-sy-field'),
                            ),
                          ],
                        ),
                        if (widget.onOpenAttendance != null) ...[
                          const SizedBox(height: 16),
                          _GroupedCard(
                            children: [
                              _AttendanceLinkRow(
                                key: const Key('student-info-attendance-row'),
                                onTap: _saving
                                    ? null
                                    : () async {
                                        if (_editing) {
                                          final ok = await _saveEdits();
                                          if (ok && mounted) {
                                            widget.onOpenAttendance!();
                                          }
                                        } else {
                                          widget.onOpenAttendance!();
                                        }
                                      },
                              ),
                            ],
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.fromLTRB(6, 14, 6, 0),
                          child: Text(
                            "These details appear on your Attendance Activity Card. Contact the SMCTI Registrar's Office for official record updates.",
                            style: TextStyle(
                              color: kHomeSecondary,
                              fontSize: 13,
                              height: 1.35,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularBackButton extends StatelessWidget {
  const _CircularBackButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Semantics(
        label: 'Back',
        button: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: CupertinoColors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x0D0C193E),
                blurRadius: 12,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: SizedBox.square(
            dimension: 42,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/ui_chevron_left.svg',
                width: 20,
                height: 20,
                colorFilter: const ColorFilter.mode(kHomeInk, BlendMode.srcIn),
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentIdentityHeaderCard extends StatelessWidget {
  const _StudentIdentityHeaderCard({
    required this.name,
    required this.courseAndYear,
    required this.studentNo,
  });

  final String name;
  final String courseAndYear;
  final String studentNo;

  @override
  Widget build(BuildContext context) {
    final avatarRadius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipRSuperellipse(
              borderRadius: avatarRadius,
              child: SizedBox(
                width: 58,
                height: 68,
                child: SvgPicture.asset(
                  'assets/icons/profile_student_avatar.svg',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: kHomeInk,
                      fontSize: 18.5,
                      height: 1.2,
                      letterSpacing: -0.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    courseAndYear,
                    style: const TextStyle(
                      color: kHomeSecondary,
                      fontSize: 14,
                      height: 1.25,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: kHomeTileBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        'ID $studentNo',
                        style: const TextStyle(
                          color: kHomeBlue,
                          fontSize: 12.5,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: const TextStyle(
            color: kHomeInk,
            fontSize: 17.5,
            height: 1.2,
            letterSpacing: -0.3,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children, this.dividerIndent = 18});

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsets.only(left: dividerIndent),
                  child: const SizedBox(
                    height: 0.75,
                    width: double.infinity,
                    child: ColoredBox(color: kHomeSeparator),
                  ),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.iconAsset,
    required this.label,
    required this.value,
    required this.editing,
    this.placeholder,
    this.controller,
    this.fieldKey,
    this.tabular = false,
    this.dimmed = false,
  });

  final String iconAsset;
  final String label;
  final String value;
  final bool editing;
  final String? placeholder;
  final TextEditingController? controller;
  final Key? fieldKey;
  final bool tabular;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final valueStyle = TextStyle(
      color: dimmed ? kHomeSecondary : kHomeInk,
      fontSize: 16,
      height: 1.25,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 24,
              child: Center(
                child: SvgPicture.asset(
                  iconAsset,
                  width: 22,
                  height: 22,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: kHomeSecondary,
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (editing && controller != null)
                    CupertinoTextField.borderless(
                      key: fieldKey,
                      controller: controller,
                      placeholder: placeholder,
                      placeholderStyle: valueStyle.copyWith(
                        color: kHomeSecondary.withValues(alpha: 0.55),
                        fontWeight: FontWeight.w500,
                      ),
                      padding: EdgeInsets.zero,
                      style: valueStyle.copyWith(color: kHomeBlue),
                      cursorColor: kHomeBlue,
                    )
                  else
                    Text(value, style: valueStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (editing && controller != null) return row;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: row,
    );
  }
}

class _AttendanceLinkRow extends StatefulWidget {
  const _AttendanceLinkRow({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  State<_AttendanceLinkRow> createState() => _AttendanceLinkRowState();
}

class _AttendanceLinkRowState extends State<_AttendanceLinkRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'View attendance activity card',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _pressed ? _kPressedHighlight : CupertinoColors.transparent,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 24,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/profile_attendance.svg',
                    width: 22,
                    height: 22,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'View attendance activity card',
                  style: TextStyle(
                    color: kHomeInk,
                    fontSize: 16,
                    height: 1.24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SvgPicture.asset(
                'assets/icons/profile_chevron.svg',
                width: 15,
                height: 15,
                excludeFromSemantics: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
