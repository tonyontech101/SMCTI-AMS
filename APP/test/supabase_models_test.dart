import 'package:flutter_test/flutter_test.dart';
import 'package:smcti_event_app/backend/models/alert_settings.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/supabase_service.dart';

import 'helpers/fake_portal_api.dart';

void main() {
  group('AlertSettings', () {
    test('fromMap applies defaults when fields are null or omitted', () {
      final settings = AlertSettings.fromMap({'reminder_leads': null});

      expect(settings.allowAlerts, isTrue);
      expect(settings.reminderLeads, {
        AlertReminderLead.oneDay,
        AlertReminderLead.oneHour,
      });
      expect(settings.requiredEvents, isTrue);
      expect(settings.tapReceipts, isTrue);
      expect(settings.schoolMemos, isTrue);
      expect(settings.quietHours, isFalse);
    });

    test('fromMap preserves explicit empty reminder_leads list', () {
      final settings = AlertSettings.fromMap({'reminder_leads': <String>[]});

      expect(settings.reminderLeads, isEmpty);
    });

    test('fromMap parses known reminder leads, ignores unknown values, and reads booleans', () {
      final settings = AlertSettings.fromMap({
        'allow_alerts': false,
        'reminder_leads': ['3_hours', 'unknown_lead', '15_minutes'],
        'required_events': false,
        'tap_receipts': false,
        'school_memos': false,
        'quiet_hours': true,
      });

      expect(settings.allowAlerts, isFalse);
      expect(settings.reminderLeads, {
        AlertReminderLead.threeHours,
        AlertReminderLead.fifteenMinutes,
      });
      expect(settings.requiredEvents, isFalse);
      expect(settings.tapReceipts, isFalse);
      expect(settings.schoolMemos, isFalse);
      expect(settings.quietHours, isTrue);
    });

    test('toMap serializes all columns and UTC updated_at timestamp', () {
      const settings = AlertSettings(
        allowAlerts: false,
        reminderLeads: {
          AlertReminderLead.threeHours,
          AlertReminderLead.fifteenMinutes,
        },
        requiredEvents: true,
        tapReceipts: false,
        schoolMemos: true,
        quietHours: true,
      );

      final before = DateTime.now().toUtc();
      final map = settings.toMap(studentId: 42);
      final after = DateTime.now().toUtc();

      expect(map['student_id'], 42);
      expect(map['allow_alerts'], isFalse);
      expect(map['reminder_leads'], unorderedEquals(['3_hours', '15_minutes']));
      expect(map['required_events'], isTrue);
      expect(map['tap_receipts'], isFalse);
      expect(map['school_memos'], isTrue);
      expect(map['quiet_hours'], isTrue);

      final updatedAtRaw = map['updated_at'];
      expect(updatedAtRaw, isA<String>());
      expect((updatedAtRaw as String).endsWith('Z'), isTrue);
      final updatedAt = DateTime.parse(updatedAtRaw);
      expect(updatedAt.isUtc, isTrue);
      expect(
        updatedAt.isAfter(before.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(updatedAt.isBefore(after.add(const Duration(seconds: 1))), isTrue);
    });
  });

  group('Student', () {
    test(
      'fromMap parses programHead and copyWith preserves or overrides it',
      () {
        final student = Student.fromMap({
          'id': 7,
          'student_no': '2024-00881',
          'full_name': 'Maria Clara Santos',
          'year_level': '2nd Year',
          'semester': ' 1st Semester ',
          'school_year': ' 2026-2027 ',
          'religion': ' Baptist ',
          'programs': {
            'code': 'BSIT',
            'name': 'Information Technology',
            'program_head': 'Engr. Roberto Santos',
          },
        });

        expect(student.programHead, 'Engr. Roberto Santos');
        expect(student.resolvedSemester, '1st Semester');
        expect(student.resolvedSchoolYear, '2026-2027');
        expect(student.resolvedReligion, 'Baptist');

        final preserved = student.copyWith(fullName: 'Maria Santos');
        expect(preserved.programHead, 'Engr. Roberto Santos');

        final overridden = student.copyWith(programHead: 'Dr. Elena Reyes');
        expect(overridden.programHead, 'Dr. Elena Reyes');
      },
    );

    test('resolved getters return empty string when unset or whitespace', () {
      const student = Student(
        id: 1,
        studentNo: '2023-01542',
        fullName: 'Juan Dela Cruz',
        semester: '   ',
        schoolYear: null,
        religion: ' ',
      );

      expect(student.resolvedSemester, '');
      expect(student.resolvedSchoolYear, '');
      expect(student.resolvedReligion, '');
    });
  });

  group('Announcement', () {
    test('fromMap parses id when present and allows null', () {
      final withId = Announcement.fromMap({
        'id': 'ann-123',
        'type': 'change',
        'title': 'Schedule update',
        'message': 'Moved to Friday.',
        'event_title': 'Foundation Day',
        'publish_at': '2026-12-12T08:00:00Z',
      });
      final withoutId = Announcement.fromMap({
        'type': 'reminder',
        'title': 'Reminder',
        'message': 'Starts soon.',
        'publish_at': '2026-12-12T08:00:00Z',
      });

      expect(withId.id, 'ann-123');
      expect(withoutId.id, isNull);
    });
  });

  group('SupabaseService.studentEmailForId', () {
    test('trims, lowercases, and appends local student domain', () {
      expect(
        SupabaseService.studentEmailForId('  2023-AB01542  '),
        '2023-ab01542@student.smcti.local',
      );
    });
  });

  group('SupabaseService.announcementAudiencesFor', () {
    test('returns all for null or blank programCode', () {
      expect(SupabaseService.announcementAudiencesFor(null), ['all']);
      expect(SupabaseService.announcementAudiencesFor(''), ['all']);
      expect(SupabaseService.announcementAudiencesFor('   '), ['all']);
    });

    test('deduplicates trimmed, uppercase, and legacy mixed-case variants', () {
      expect(SupabaseService.announcementAudiencesFor('BSIT'), ['all', 'BSIT']);
      expect(
        SupabaseService.announcementAudiencesFor('BSED'),
        unorderedEquals(['all', 'BSED', 'BSEd']),
      );
      expect(
        SupabaseService.announcementAudiencesFor('bsed'),
        unorderedEquals(['all', 'bsed', 'BSED', 'BSEd']),
      );
      expect(
        SupabaseService.announcementAudiencesFor('BSPSYCH'),
        unorderedEquals(['all', 'BSPSYCH', 'BSPsych']),
      );
      expect(
        SupabaseService.announcementAudiencesFor('BSCRIM'),
        unorderedEquals(['all', 'BSCRIM', 'BSCrim']),
      );
    });
  });

  group('SupabaseService.normalizeProgramCode', () {
    test(
      'trims and uppercases non-empty values without stripping literals',
      () {
        expect(SupabaseService.normalizeProgramCode(null), isNull);
        expect(SupabaseService.normalizeProgramCode(''), isNull);
        expect(SupabaseService.normalizeProgramCode('   '), isNull);
        expect(SupabaseService.normalizeProgramCode('  bsed  '), 'BSED');
        expect(SupabaseService.normalizeProgramCode('bs%'), 'BS%');
        expect(SupabaseService.normalizeProgramCode('bs_t'), 'BS_T');
      },
    );
  });

  group('FakePortalApi', () {
    test(
      'stores alert settings, reminders, registrations, reads, and profile',
      () async {
        final api = FakePortalApi();
        api.currentStudent = const Student(
          id: 9,
          studentNo: '2023-01542',
          fullName: 'Juan Dela Cruz',
        );

        expect((await api.getCurrentStudent())?.id, 9);

        const nextSettings = AlertSettings(
          allowAlerts: false,
          reminderLeads: {AlertReminderLead.oneHour},
          quietHours: true,
        );
        await api.saveAlertSettings(studentId: 9, settings: nextSettings);
        expect((await api.getAlertSettings(9)).allowAlerts, isFalse);
        expect((await api.getAlertSettings(9)).quietHours, isTrue);

        await api.setEventReminder(studentId: 9, eventId: 11, reminded: true);
        expect(await api.getEventReminders(9), {11});
        await api.setEventReminder(studentId: 9, eventId: 11, reminded: false);
        expect(await api.getEventReminders(9), isEmpty);

        await api.setEventRegistration(
          studentId: 9,
          eventId: 22,
          registered: true,
        );
        expect(await api.getEventRegistrations(9), {22});
        await api.setEventRegistration(
          studentId: 9,
          eventId: 22,
          registered: false,
        );
        expect(await api.getEventRegistrations(9), isEmpty);

        await api.markAlertsRead(
          studentId: 9,
          alertKeys: [' a1 ', '', '   ', 'a1', 'a2'],
        );
        expect(await api.getReadAlertIds(9), {'a1', 'a2'});

        final updated = await api.updateStudentProfile(
          studentId: 9,
          fullName: 'Juan M. Dela Cruz',
          programCode: 'BSIT',
          yearLevel: '3rd Year',
          semester: '1st Semester',
          schoolYear: '2026-2027',
          religion: 'Roman Catholic',
        );
        expect(updated.fullName, 'Juan M. Dela Cruz');
        expect(updated.programCode, 'BSIT');
        expect(updated.resolvedReligion, 'Roman Catholic');

        await api.signOut();
        expect(api.signedOut, isTrue);
        expect(await api.getCurrentStudent(), isNull);
      },
    );
  });
}
