class Student {
  const Student({
    required this.id,
    required this.studentNo,
    required this.fullName,
    this.programCode,
    this.programName,
    this.yearLevel,
    this.semester,
    this.schoolYear,
    this.religion,
    this.rfidUid,
  });

  final int id;
  final String studentNo;
  final String fullName;
  final String? programCode;
  final String? programName;
  final String? yearLevel;
  final String? semester;
  final String? schoolYear;
  final String? religion;
  final String? rfidUid;

  factory Student.fromMap(Map<String, dynamic> map) {
    final program = map['programs'];
    final programMap = program is Map<String, dynamic>
        ? program
        : (program is Map ? Map<String, dynamic>.from(program) : null);

    return Student(
      id: _asInt(map['id']),
      studentNo: (map['student_no'] ?? '').toString(),
      fullName: (map['full_name'] ?? 'Student').toString(),
      programCode: programMap?['code']?.toString(),
      programName: programMap?['name']?.toString(),
      yearLevel: map['year_level']?.toString(),
      semester: map['semester']?.toString(),
      schoolYear: (map['school_year'] ?? map['sy'])?.toString(),
      religion: map['religion']?.toString(),
      rfidUid: map['rfid_uid']?.toString(),
    );
  }

  Student copyWith({
    String? studentNo,
    String? fullName,
    String? programCode,
    String? programName,
    String? yearLevel,
    String? semester,
    String? schoolYear,
    String? religion,
    String? rfidUid,
  }) {
    return Student(
      id: id,
      studentNo: studentNo ?? this.studentNo,
      fullName: fullName ?? this.fullName,
      programCode: programCode ?? this.programCode,
      programName: programName ?? this.programName,
      yearLevel: yearLevel ?? this.yearLevel,
      semester: semester ?? this.semester,
      schoolYear: schoolYear ?? this.schoolYear,
      religion: religion ?? this.religion,
      rfidUid: rfidUid ?? this.rfidUid,
    );
  }

  String get courseAndYear {
    final code = (programCode ?? '').trim();
    final name = (programName ?? '').trim();
    final year = (yearLevel ?? '').trim();
    final course = code.isNotEmpty
        ? code
        : (name.isNotEmpty ? name : 'SMCTI Student');
    if (year.isNotEmpty) return '$course — $year';
    return course;
  }

  String resolvedSemester(DateTime reference) {
    final explicit = (semester ?? '').trim();
    if (explicit.isNotEmpty) return explicit;
    if (reference.month >= 8) return '1st Semester';
    if (reference.month <= 5) return '2nd Semester';
    return 'Summer Term';
  }

  String resolvedSchoolYear(DateTime reference) {
    final explicit = (schoolYear ?? '').trim();
    if (explicit.isNotEmpty) return explicit;
    final startYear = reference.month >= 8
        ? reference.year
        : reference.year - 1;
    return '$startYear–${startYear + 1}';
  }

  // ponytail: religion defaults to Roman Catholic until the students table
  // carries a dedicated religion column.
  String get resolvedReligion {
    final explicit = (religion ?? '').trim();
    return explicit.isNotEmpty ? explicit : 'Roman Catholic';
  }

  String get programLabel {
    if ((programCode == null || programCode!.isEmpty) &&
        (programName == null || programName!.isEmpty)) {
      return 'No program';
    }
    final code = (programCode ?? '').trim();
    final name = (programName ?? '').trim();
    if (code.isEmpty) return name;
    if (name.isEmpty) return code;
    return '$code - $name';
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.parse(value.toString());
  }
}
