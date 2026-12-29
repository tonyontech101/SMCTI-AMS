import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../backend/models/student.dart';
import '../../../backend/services/app_api.dart';
import '../../../backend/services/student_portal_api.dart';
import 'activity_register.dart';

const _navy = Color(0xff101991);
const _blue = Color(0xff101eb6);

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({
    super.key,
    required this.student,
    this.api,
    this.now,
  });

  final Student student;
  final StudentPortalApi? api;
  final DateTime? now;

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  Future<List<Map<String, dynamic>>> _load() =>
      (widget.api ?? AppApi.instance).getAttendanceHistory(widget.student.id);

  late Future<List<Map<String, dynamic>>> _history = _load();

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _history = request);
    // The FutureBuilder displays a retry action for this same request.
    await request.then<void>((_) {}, onError: (Object _, StackTrace _) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffeff2f8),
      appBar: AppBar(
        title: const Text('Attendance'),
        backgroundColor: const Color(0xffeff2f8),
        foregroundColor: _navy,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    elevation: 1,
                    shadowColor: const Color(0x55435178),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        const _Wave(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 13),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Image.asset(
                                    'assets/school_seal.png',
                                    width: 55,
                                    height: 55,
                                    excludeFromSemantics: true,
                                  ),
                                  const SizedBox(width: 5),
                                  const Expanded(
                                    child: Column(
                                      children: [
                                        _SchoolText(
                                          "St. Mary's College of Tagum, Inc.",
                                          bold: true,
                                          size: 14,
                                        ),
                                        _SchoolText(
                                          'Tagum City, Davao del Norte',
                                        ),
                                        SizedBox(height: 3),
                                        _SchoolText(
                                          'Office of the Student Affairs & Services',
                                          bold: true,
                                          color: _blue,
                                        ),
                                        _SchoolText(
                                          'Higher Education Department',
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Transform(
                                transform: Matrix4.skewX(-.4),
                                alignment: Alignment.center,
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    border: Border.symmetric(
                                      vertical: BorderSide(
                                        color: Color(0xff68a8fa),
                                        width: 8,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: ColoredBox(
                                      color: _navy,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 5,
                                        ),
                                        child: Transform(
                                          transform: Matrix4.skewX(.4),
                                          alignment: Alignment.center,
                                          child: const _SchoolText(
                                            'Activity card',
                                            bold: true,
                                            color: Colors.white,
                                            size: 15,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _StudentFields(
                                widget.student,
                                now: widget.now ?? DateTime.now(),
                              ),
                              const SizedBox(height: 10),
                              FutureBuilder<List<Map<String, dynamic>>>(
                                future: _history,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                          ConnectionState.waiting &&
                                      !snapshot.hasData) {
                                    return const Padding(
                                      padding: EdgeInsets.all(28),
                                      child: CircularProgressIndicator(
                                        semanticsLabel: 'Loading attendance',
                                      ),
                                    );
                                  }
                                  if (snapshot.hasError) {
                                    return Column(
                                      children: [
                                        const Text(
                                          'Attendance could not be loaded.',
                                        ),
                                        TextButton(
                                          onPressed: _refresh,
                                          child: const Text('Try again'),
                                        ),
                                      ],
                                    );
                                  }
                                  return ActivityRegister(
                                    records: snapshot.data ?? const [],
                                  );
                                },
                              ),
                              const SizedBox(height: 22),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Expanded(
                                    child: _Signatory(
                                      'Sr. Maria Elena, RVM',
                                      'Student Affairs Coordinator',
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    child: _Signatory(
                                      widget.student.programCode
                                                  ?.toUpperCase() ==
                                              'BSIT'
                                          ? 'Engr. Roberto Santos'
                                          : '',
                                      [
                                        'Program Head',
                                        if ((widget.student.programCode ?? '')
                                            .isNotEmpty)
                                          widget.student.programCode!,
                                      ].join(', '),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const RotatedBox(quarterTurns: 2, child: _Wave()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchoolText extends StatelessWidget {
  const _SchoolText(
    this.text, {
    this.bold = false,
    this.color = const Color(0xff141420),
    this.size = 11,
  });
  final String text;
  final bool bold;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: size,
      color: color,
      height: 1.25,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
    ),
  );
}

class _StudentFields extends StatelessWidget {
  const _StudentFields(this.student, {required this.now});
  final Student student;
  final DateTime now;

  Widget field(String label, [String value = '']) => Container(
    padding: const EdgeInsets.symmetric(vertical: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(width: .7)),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label  ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(color: _blue, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      style: const TextStyle(color: Colors.black, fontSize: 11.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final course = student.courseAndYear;
    final semester = student.resolvedSemester(now);
    final schoolYear = student.resolvedSchoolYear(now);
    final religion = student.resolvedReligion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field('Name', student.fullName),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(flex: 3, child: field('Course and year', course)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: field('Semester', semester)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: field('SY', schoolYear)),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(flex: 2, child: field('ID no.', student.studentNo)),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: field('Religion', religion)),
          ],
        ),
      ],
    );
  }
}

class _Signatory extends StatelessWidget {
  const _Signatory(this.name, this.role);
  final String name;
  final String role;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _SchoolText(name.isEmpty ? ' ' : name, bold: true, color: _blue),
      const Divider(height: 5, thickness: .7, color: Colors.black),
      _SchoolText(role),
    ],
  );
}

class _Wave extends StatelessWidget {
  const _Wave();
  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 21,
    width: double.infinity,
    child: CustomPaint(painter: _WavePainter()),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    for (final (color, inset) in [
      (const Color(0xff92baff), 0.0),
      (_navy, 5.0),
    ]) {
      final y = math.max(0.0, size.height - inset);
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, y - 10)
        ..cubicTo(w * .66, y + 6, w * .39, y - 18, 0, y)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => false;
}
