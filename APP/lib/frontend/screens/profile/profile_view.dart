import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show RefreshIndicator;

import '../../../backend/models/student.dart';
import '../alerts/alert_settings_screen.dart';
import '../dashboard/home_widgets.dart';
import 'student_information_screen.dart';

const _kIdCardBlueTop = Color(0xFF1532FF);
const _kIdCardBlueMid = Color(0xFF041DF8);
const _kIdCardBlueBottom = Color(0xFF0011E8);
const _kIdCardNavyFooter = Color(0xFF061175);
const _kPressedHighlight = Color(0xFFF2F4FA);
const _kDestructiveHighlight = Color(0xFFFFF1F2);

class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.student,
    required this.attendedCount,
    required this.targetCount,
    required this.onRefresh,
    required this.onOpenAttendance,
    required this.onOpenFeedback,
    required this.onLogout,
    this.alertSettings = const AlertSettings(),
    this.loadAlertSettings,
    this.onSaveAlertSettings,
    this.onSaveStudentProfile,
    this.onStudentChanged,
  });

  final Student student;
  final int attendedCount;
  final int targetCount;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenFeedback;
  final VoidCallback onLogout;
  final AlertSettings alertSettings;
  final Future<AlertSettings>? loadAlertSettings;
  final Future<void> Function(AlertSettings next)? onSaveAlertSettings;
  final SaveStudentProfileCallback? onSaveStudentProfile;
  final ValueChanged<Student>? onStudentChanged;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  String get _attendanceSummary =>
      '${widget.attendedCount} of ${math.max(widget.targetCount, widget.attendedCount)}';

  String get _programSubtitle {
    final code = (widget.student.programCode ?? '').trim();
    final year = (widget.student.yearLevel ?? '').trim();
    final name = (widget.student.programName ?? '').trim();

    if (code.isNotEmpty && year.isNotEmpty) return '$code, $year';
    if (code.isNotEmpty && name.isNotEmpty) return '$code · $name';
    if (code.isNotEmpty) return code;
    if (name.isNotEmpty) return name;
    if (year.isNotEmpty) return year;
    return 'SMCTI Student';
  }

  void _openStudentInformation() {
    Navigator.of(context).push(
      CupertinoPageRoute<Student>(
        builder: (_) => StudentInformationScreen(
          student: widget.student,
          onSaveStudent: widget.onSaveStudentProfile,
          onStudentChanged: widget.onStudentChanged,
          onOpenAttendance: widget.onOpenAttendance,
        ),
      ),
    );
  }

  void _showDigitalSchoolIdSheet() {
    final student = widget.student;
    _showProfileModalSheet(
      title: 'Digital school ID',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StudentIdCard(student: student, programSubtitle: _programSubtitle),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: CupertinoColors.white,
              shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
              shadows: kHomeCardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                children: [
                  SizedBox(
                    height: 64,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _StudentBarcodePainter(code: student.studentNo),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    student.studentNo,
                    style: const TextStyle(
                      color: kHomeInk,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Present this digital ID for campus verification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: kHomeSecondary,
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openAlertSettings() {
    Navigator.of(context).push(
      CupertinoPageRoute<AlertSettings>(
        builder: (_) => AlertSettingsScreen(
          initialSettings: widget.alertSettings,
          loadSettings: widget.loadAlertSettings,
          onSave: widget.onSaveAlertSettings,
        ),
      ),
    );
  }

  void _showHelpAndSupportSheet() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: const Text('Help and ICT support'),
        message: const Text(
          "Need assistance with attendance records, RFID cards, or campus events?",
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(sheetContext).pop();
              widget.onOpenFeedback();
            },
            child: const Text('Send feedback or report an issue'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(sheetContext).pop();
              _showIctContactDialog();
            },
            child: const Text('ICT Support Office details'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _showIctContactDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('SMCTI ICT Support'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            "Visit the ICT Office at St. Mary's College of Tagum, Monday to Friday, 8:00 AM – 5:00 PM for school ID and account assistance.",
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout() {
    showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'You will need your Student ID and password to sign back in.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              widget.onLogout();
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  void _showProfileModalSheet({required String title, required Widget child}) {
    final radius = const BorderRadius.vertical(top: Radius.circular(28));
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
            ),
            child: ClipRSuperellipse(
              borderRadius: radius,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: kHomeBg,
                  shape: RoundedSuperellipseBorder(borderRadius: radius),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 36,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD2E1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: kHomeInk,
                                fontSize: 20,
                                height: 1.2,
                                letterSpacing: -0.4,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          CupertinoButton(
                            minimumSize: const Size(44, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text(
                              'Done',
                              style: TextStyle(
                                color: kHomeBlue,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: kHomeBlue,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          Semantics(
            header: true,
            child: const Text(
              'Profile',
              style: TextStyle(
                color: kHomeInk,
                fontSize: 32,
                height: 1.12,
                letterSpacing: -0.9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _StudentIdCard(
            student: widget.student,
            programSubtitle: _programSubtitle,
            onTap: _showDigitalSchoolIdSheet,
          ),
          const SizedBox(height: 16),
          _InsetGroupedCard(
            dividerIndent: 56,
            children: [
              _ProfileMenuRow(
                key: const Key('profile-student-info-row'),
                iconAsset: 'assets/icons/profile_student_info.svg',
                title: 'Student information',
                onTap: _openStudentInformation,
              ),
              _ProfileMenuRow(
                key: const Key('profile-digital-id-row'),
                iconAsset: 'assets/icons/profile_digital_id.svg',
                title: 'Digital school ID',
                onTap: _showDigitalSchoolIdSheet,
              ),
              _ProfileMenuRow(
                key: const Key('profile-attendance-row'),
                iconAsset: 'assets/icons/profile_attendance.svg',
                title: 'Attendance',
                trailingText: _attendanceSummary,
                onTap: widget.onOpenAttendance,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InsetGroupedCard(
            dividerIndent: 56,
            children: [
              _ProfileMenuRow(
                key: const Key('profile-alert-settings-row'),
                iconAsset: 'assets/icons/profile_alert_settings.svg',
                title: 'Alert settings',
                onTap: _openAlertSettings,
              ),
              _ProfileMenuRow(
                key: const Key('profile-help-support-row'),
                iconAsset: 'assets/icons/profile_help_support.svg',
                title: 'Help and ICT support',
                onTap: _showHelpAndSupportSheet,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LogOutCardButton(
            key: const Key('profile-logout-button'),
            onTap: _confirmLogout,
          ),
        ],
      ),
    );
  }
}

class _StudentIdCard extends StatelessWidget {
  const _StudentIdCard({
    required this.student,
    required this.programSubtitle,
    this.onTap,
  });

  final Student student;
  final String programSubtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: const ShapeDecoration(
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: [
          BoxShadow(
            color: Color(0x260115FA),
            blurRadius: 24,
            spreadRadius: -4,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x120C193E),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 0.55, 1.0],
                  colors: [
                    _kIdCardBlueTop,
                    _kIdCardBlueMid,
                    _kIdCardBlueBottom,
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: ClipOval(
                            child: Image.asset(
                              'assets/school_seal.png',
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            "St. Mary's College of Tagum",
                            style: TextStyle(
                              color: CupertinoColors.white,
                              fontSize: 15,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _StudentPortraitFrame(
                          key: const Key('profile-student-portrait'),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.fullName,
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 21,
                                  height: 1.18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.45,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                programSubtitle,
                                style: const TextStyle(
                                  color: Color(0xDEFFFFFF),
                                  fontSize: 15,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ColoredBox(
              color: _kIdCardNavyFooter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text(
                      student.studentNo,
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 16.5,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/profile_nfc.svg',
                          width: 19,
                          height: 19,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(width: 6),
                        const Flexible(
                          child: Text(
                            'Ready to tap',
                            style: TextStyle(
                              color: Color(0xEBFFFFFF),
                              fontSize: 13.5,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return card;
    return Semantics(
      button: true,
      label:
          'Student ID card for ${student.fullName}, $programSubtitle, ID ${student.studentNo}. Ready to tap. Open digital school ID.',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        child: card,
      ),
    );
  }
}

class _StudentPortraitFrame extends StatelessWidget {
  const _StudentPortraitFrame({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedSuperellipseBorder(
          borderRadius: radius,
          side: const BorderSide(color: Color(0x47FFFFFF), width: 1.2),
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x26061175),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRSuperellipse(
        borderRadius: radius,
        child: SizedBox(
          width: 78,
          height: 94,
          child: SvgPicture.asset(
            'assets/icons/profile_student_avatar.svg',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _InsetGroupedCard extends StatelessWidget {
  const _InsetGroupedCard({required this.children, this.dividerIndent = 18});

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

class _ProfileMenuRow extends StatefulWidget {
  const _ProfileMenuRow({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.onTap,
    this.trailingText,
  });

  final String iconAsset;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  State<_ProfileMenuRow> createState() => _ProfileMenuRowState();
}

class _ProfileMenuRowState extends State<_ProfileMenuRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final semanticsLabel = widget.trailingText != null
        ? '${widget.title}, ${widget.trailingText}'
        : widget.title;

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _pressed ? _kPressedHighlight : CupertinoColors.transparent,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 24,
                child: Center(
                  child: SvgPicture.asset(
                    widget.iconAsset,
                    width: 22,
                    height: 22,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: widget.trailingText == null
                    ? Text(
                        widget.title,
                        style: const TextStyle(
                          color: kHomeInk,
                          fontSize: 16.5,
                          height: 1.24,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.25,
                        ),
                      )
                    : Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: kHomeInk,
                              fontSize: 16.5,
                              height: 1.24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.25,
                            ),
                          ),
                          Text(
                            widget.trailingText!,
                            style: const TextStyle(
                              color: kHomeSecondary,
                              fontSize: 15,
                              height: 1.24,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.15,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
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

class _LogOutCardButton extends StatefulWidget {
  const _LogOutCardButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<_LogOutCardButton> createState() => _LogOutCardButtonState();
}

class _LogOutCardButtonState extends State<_LogOutCardButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log out',
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: CupertinoColors.white,
          shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
          shadows: kHomeCardShadow,
        ),
        child: ClipRSuperellipse(
          borderRadius: kHomeCardRadius,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onTap();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              color: _pressed
                  ? _kDestructiveHighlight
                  : CupertinoColors.transparent,
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              alignment: Alignment.center,
              child: const Text(
                'Log out',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kHomeAlertRed,
                  fontSize: 16.5,
                  height: 1.24,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentBarcodePainter extends CustomPainter {
  const _StudentBarcodePainter({required this.code});

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = kHomeInk;
    final seed = code.codeUnits.fold<int>(17, (acc, c) => acc * 31 + c);
    const barCount = 46;
    final unitWidth = size.width / (barCount * 1.45);
    var x = 0.0;

    for (var i = 0; i < barCount && x < size.width; i++) {
      final hash = ((seed ^ (i * 2654435761)) >> (i % 7)) & 0x7;
      final isGuard = i < 3 || i >= barCount - 3;
      final widthUnits = isGuard ? 1.0 : (hash % 3 == 0 ? 1.8 : 0.9);
      final gapUnits = isGuard ? 0.9 : (hash % 2 == 0 ? 0.85 : 1.15);
      final barWidth = math.min(widthUnits * unitWidth, size.width - x);
      if (barWidth > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 0, barWidth, size.height),
            const Radius.circular(1),
          ),
          paint,
        );
      }
      x += (widthUnits + gapUnits) * unitWidth;
    }
  }

  @override
  bool shouldRepaint(_StudentBarcodePainter oldDelegate) =>
      oldDelegate.code != code;
}
