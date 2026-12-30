enum AlertReminderLead {
  oneDay('1_day', '1 day before'),
  threeHours('3_hours', '3 hours before'),
  oneHour('1_hour', '1 hour before'),
  fifteenMinutes('15_minutes', '15 minutes before');

  const AlertReminderLead(this.keyId, this.label);

  final String keyId;
  final String label;
}

class AlertSettings {
  const AlertSettings({
    this.allowAlerts = true,
    this.reminderLeads = const {
      AlertReminderLead.oneDay,
      AlertReminderLead.oneHour,
    },
    this.requiredEvents = true,
    this.tapReceipts = true,
    this.schoolMemos = true,
    this.quietHours = false,
  });

  final bool allowAlerts;
  final Set<AlertReminderLead> reminderLeads;
  final bool requiredEvents;
  final bool tapReceipts;
  final bool schoolMemos;
  final bool quietHours;

  factory AlertSettings.fromMap(Map<String, dynamic> map) {
    return AlertSettings(
      allowAlerts: _asBool(map['allow_alerts'], fallback: true),
      reminderLeads: _parseReminderLeads(map['reminder_leads']),
      requiredEvents: _asBool(map['required_events'], fallback: true),
      tapReceipts: _asBool(map['tap_receipts'], fallback: true),
      schoolMemos: _asBool(map['school_memos'], fallback: true),
      quietHours: _asBool(map['quiet_hours'], fallback: false),
    );
  }

  Map<String, dynamic> toMap({required int studentId}) => {
    'student_id': studentId,
    'allow_alerts': allowAlerts,
    'reminder_leads': reminderLeads.map((lead) => lead.keyId).toList(),
    'required_events': requiredEvents,
    'tap_receipts': tapReceipts,
    'school_memos': schoolMemos,
    'quiet_hours': quietHours,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  AlertSettings copyWith({
    bool? allowAlerts,
    Set<AlertReminderLead>? reminderLeads,
    bool? requiredEvents,
    bool? tapReceipts,
    bool? schoolMemos,
    bool? quietHours,
  }) {
    return AlertSettings(
      allowAlerts: allowAlerts ?? this.allowAlerts,
      reminderLeads: reminderLeads ?? this.reminderLeads,
      requiredEvents: requiredEvents ?? this.requiredEvents,
      tapReceipts: tapReceipts ?? this.tapReceipts,
      schoolMemos: schoolMemos ?? this.schoolMemos,
      quietHours: quietHours ?? this.quietHours,
    );
  }

  static bool _asBool(dynamic value, {required bool fallback}) =>
      value is bool ? value : fallback;

  static Set<AlertReminderLead> _parseReminderLeads(dynamic raw) {
    if (raw == null || raw is! List) {
      return const {AlertReminderLead.oneDay, AlertReminderLead.oneHour};
    }
    final byKey = {
      for (final lead in AlertReminderLead.values) lead.keyId: lead,
    };
    return {for (final item in raw) ?byKey[item?.toString()]};
  }
}
