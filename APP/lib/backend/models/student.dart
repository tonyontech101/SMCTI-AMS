class Student {
  const Student({
    required this.id,
    required this.studentNo,
    required this.fullName,
    this.programCode,
    this.programName,
    this.yearLevel,
    this.rfidUid,
  });

  final int id;
  final String studentNo;
  final String fullName;
  final String? programCode;
  final String? programName;
  final String? yearLevel;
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
      rfidUid: map['rfid_uid']?.toString(),
    );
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
