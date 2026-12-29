# Full Supabase Integration & Removal of Static Dummy Data Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Wire every mobile feature in `APP/` to live Supabase Auth and PostgreSQL tables/views with strict per-student RLS, delete all hardcoded static dummy data from `APP/lib/`, and seed realistic demo data in `WEB/backend/supabase/demo_seed.sql`.

**Architecture:** Extend existing relational tables (`programs`, `students`, `events`, `attendance`, `student_attendance_summary`) and add four normalized per-student tables (`student_alert_settings`, `event_registrations`, `event_reminders`, `student_alert_reads`) protected by `auth.uid()` RLS and an immutable-column trigger. Keep the School ID + Password login UI by mapping `<lowercased-id>@student.smcti.local` to Supabase Auth, expand `StudentPortalApi` / `SupabaseService` to cover all screens, and delete all client-side dummy fallbacks.

**Tech Stack:** Flutter 3.50 / Dart 3.14, `supabase_flutter ^2.18.5`, `shared_preferences ^2.5.6`, `cupertino_ui ^1.1.8`, `material_ui ^1.1.0`, `flutter_svg ^2.1.0`, Supabase PostgreSQL + Auth + RLS.

**Spec:** [docs/superpowers/specs/2026-12-29-supabase-full-integration-design.md](../specs/2026-12-29-supabase-full-integration-design.md)

## Global Constraints

- **Scope:** Mobile app (`APP/`) + Supabase SQL migrations/permissions/seed/docs (`WEB/backend/supabase/`, `WEB/backend/API.md`, `APP/README.md`). Do NOT modify `WEB/admin/`.
- **RFID Scanner Untouched:** Do NOT modify `WEB/backend/supabase/functions/attendance-scan/index.ts` or anything in `APP/RFID_Scanner/`. Keep only today's live check-in event with `is_active = true` and use `is_published = true` for scheduled/past events so the untouched scanner still hits today's active event.
- **No Static Dummy Data in `APP/lib/`:** Delete `buildDummyEvents`, `mergeDummyEventsIfSparse`, `is_checked_in` dummy overrides, `buildDummyAlertEntries`, Home's `Demo · Missing tap-out`, hardcoded Event Detail copy, hardcoded `'Roman Catholic'` / date-invented `Student` fallbacks, and hardcoded `'Engr. Roberto Santos'`.
- **Supabase Auth Security:** Revoke `anon` read/write access to `students`, `attendance`, `event_feedback`, views, and all preference tables. Never expose PINs publicly; never put a service role key in Flutter.
- **No `Tap ID` button** anywhere on mobile screens.
- **Verification:** Windows PowerShell 5.1 commands (`Set-Location APP; flutter analyze --no-pub; flutter test --no-pub --reporter expanded`). Every task ends with green tests and a clean commit.

---

### Task 1: Supabase Migration, Auth RLS Policies, Demo Seed SQL & Docs

**Files:**
- Create: `WEB/backend/supabase/migrations/20261229000100_full_supabase_portal.sql`
- Modify: `WEB/backend/supabase/demo_permissions.sql`
- Modify: `WEB/backend/supabase/demo_seed.sql`
- Modify: `WEB/backend/demo_seed.sql`
- Modify: `WEB/backend/API.md`
- Modify: `APP/README.md`

**Interfaces:**
- Produces SQL schema objects consumed by `SupabaseService` (Task 2):
  - `public.programs(id, code, name, program_head)`
  - `public.students(id, auth_user_id, student_no, full_name, program_id, year_level, semester, school_year, religion, rfid_uid, pin, created_at)`
  - `public.events(id, title, event_type, points, event_date, end_time, tap_in_start, tap_in_cutoff, tap_out_start, tap_out_end, location, is_active, is_published, is_required, attire, organizer, created_at)`
  - `public.attendance(id, student_id, event_id, attended_at, checked_out_at, status, attendance_role, signature, device_id, card_uid)`
  - `public.student_attendance_summary(student_id, event_id, event_title, event_type, attended_at, checked_out_at, status, attendance_role, signature, points)`
  - `public.student_alert_settings(student_id, allow_alerts, reminder_leads, required_events, tap_receipts, school_memos, quiet_hours, updated_at)`
  - `public.event_registrations(student_id, event_id, registered_at)`
  - `public.event_reminders(student_id, event_id, created_at)`
  - `public.student_alert_reads(student_id, alert_key, read_at)`
  - Demo Auth accounts: `C240901`/`ALEX2026`, `C230902`/`JAMES2026`, `C220903`/`COLE2026` mapped to `<lowercased-id>@student.smcti.local`.

- [ ] **Step 1: Create idempotent Supabase migration `WEB/backend/supabase/migrations/20261229000100_full_supabase_portal.sql`**

```sql
-- Full Supabase Auth + Student Portal schema migration.
-- Idempotent: safe to run multiple times in Supabase SQL Editor.
-- Preserves attendance-scan Edge Function & RFID scanner compatibility.

create extension if not exists pgcrypto;

-- 1. Extend existing core tables (all new columns nullable or defaulted).
alter table public.programs
  add column if not exists program_head text;

alter table public.students
  add column if not exists auth_user_id uuid unique references auth.users(id) on delete set null,
  add column if not exists year_level text,
  add column if not exists semester text,
  add column if not exists school_year text,
  add column if not exists religion text;

alter table public.students
  alter column pin drop not null;

alter table public.events
  add column if not exists is_published boolean not null default true,
  add column if not exists end_time timestamptz,
  add column if not exists tap_in_start timestamptz,
  add column if not exists tap_in_cutoff timestamptz,
  add column if not exists tap_out_start timestamptz,
  add column if not exists tap_out_end timestamptz,
  add column if not exists is_required boolean not null default false,
  add column if not exists attire text,
  add column if not exists organizer text;

alter table public.attendance
  add column if not exists checked_out_at timestamptz,
  add column if not exists attendance_role text,
  add column if not exists signature text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'attendance_role_valid'
      and conrelid = 'public.attendance'::regclass
  ) then
    alter table public.attendance
      add constraint attendance_role_valid
      check (attendance_role is null or attendance_role in ('participant', 'audience'));
  end if;
end
$$;

-- 2. Recreate student_attendance_summary view with full Activity Card columns.
drop view if exists public.student_attendance_summary;
create view public.student_attendance_summary
with (security_invoker = true) as
select
  attendance.student_id,
  attendance.event_id,
  events.title as event_title,
  events.event_type,
  attendance.attended_at,
  attendance.checked_out_at,
  attendance.status,
  attendance.attendance_role,
  attendance.signature,
  events.points
from public.attendance
join public.events on events.id = attendance.event_id;

-- 3. New normalized per-student tables.
create table if not exists public.student_alert_settings (
  student_id integer primary key references public.students(id) on delete cascade,
  allow_alerts boolean not null default true,
  reminder_leads text[] not null default array['1_day', '1_hour']
    check (reminder_leads <@ array['1_day', '3_hours', '1_hour', '15_minutes']),
  required_events boolean not null default true,
  tap_receipts boolean not null default true,
  school_memos boolean not null default true,
  quiet_hours boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.event_registrations (
  student_id integer not null references public.students(id) on delete cascade,
  event_id integer not null references public.events(id) on delete cascade,
  registered_at timestamptz not null default now(),
  primary key (student_id, event_id)
);

create table if not exists public.event_reminders (
  student_id integer not null references public.students(id) on delete cascade,
  event_id integer not null references public.events(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (student_id, event_id)
);

create table if not exists public.student_alert_reads (
  student_id integer not null references public.students(id) on delete cascade,
  alert_key text not null check (char_length(btrim(alert_key)) between 1 and 200),
  read_at timestamptz not null default now(),
  primary key (student_id, alert_key)
);

create index if not exists event_registrations_event_idx
  on public.event_registrations (event_id);
create index if not exists event_reminders_event_idx
  on public.event_reminders (event_id);

-- 4. Auth helper & immutable-column guard for student self-updates.
create or replace function public.current_student_id()
returns integer
language sql
stable
security definer
set search_path = public
as $$
  select id from public.students where auth_user_id = auth.uid() limit 1;
$$;

create or replace function public.protect_student_immutable_fields()
returns trigger
language plpgsql
as $$
begin
  if auth.role() = 'authenticated' then
    if new.id is distinct from old.id
       or new.auth_user_id is distinct from old.auth_user_id
       or new.student_no is distinct from old.student_no
       or new.rfid_uid is distinct from old.rfid_uid
       or new.pin is distinct from old.pin
       or new.created_at is distinct from old.created_at then
      raise exception 'Immutable student fields cannot be modified by students.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_student_immutable_fields on public.students;
create trigger trg_protect_student_immutable_fields
  before update on public.students
  for each row execute function public.protect_student_immutable_fields();

-- 5. Strict Supabase Auth RLS (revoke anon student/PIN exposure).
revoke all on public.students, public.attendance, public.event_feedback,
  public.student_attendance_summary, public.student_points_total,
  public.student_alert_settings, public.event_registrations,
  public.event_reminders, public.student_alert_reads
  from anon;

grant usage on schema public to authenticated;
grant select on public.programs, public.events, public.attendance,
  public.student_attendance_summary, public.student_points_total
  to authenticated;
grant select, update on public.students to authenticated;
grant select, insert on public.event_feedback to authenticated;
grant select, insert, update on public.student_alert_settings to authenticated;
grant select, insert, delete on public.event_registrations,
  public.event_reminders, public.student_alert_reads
  to authenticated;
grant execute on function public.current_student_id() to authenticated;

alter table public.programs enable row level security;
alter table public.students enable row level security;
alter table public.events enable row level security;
alter table public.attendance enable row level security;
alter table public.event_feedback enable row level security;
alter table public.student_alert_settings enable row level security;
alter table public.event_registrations enable row level security;
alter table public.event_reminders enable row level security;
alter table public.student_alert_reads enable row level security;

-- Drop legacy anon demo policies.
drop policy if exists demo_programs_read on public.programs;
drop policy if exists demo_students_read on public.students;
drop policy if exists active_events_read on public.events;
drop policy if exists demo_attendance_read on public.attendance;
drop policy if exists demo_feedback_insert on public.event_feedback;

-- Authenticated per-student policies.
drop policy if exists auth_programs_read on public.programs;
create policy auth_programs_read on public.programs
  for select to authenticated using (true);

drop policy if exists auth_students_read_own on public.students;
create policy auth_students_read_own on public.students
  for select to authenticated using (auth_user_id = auth.uid());

drop policy if exists auth_students_update_own on public.students;
create policy auth_students_update_own on public.students
  for update to authenticated
  using (auth_user_id = auth.uid())
  with check (auth_user_id = auth.uid());

drop policy if exists auth_events_read_published on public.events;
create policy auth_events_read_published on public.events
  for select to authenticated using (is_published = true or is_active = true);

drop policy if exists auth_attendance_read_own on public.attendance;
create policy auth_attendance_read_own on public.attendance
  for select to authenticated using (student_id = public.current_student_id());

drop policy if exists auth_feedback_read_own on public.event_feedback;
create policy auth_feedback_read_own on public.event_feedback
  for select to authenticated using (student_id = public.current_student_id());

drop policy if exists auth_feedback_insert_own on public.event_feedback;
create policy auth_feedback_insert_own on public.event_feedback
  for insert to authenticated
  with check (
    student_id = public.current_student_id()
    and event_id in (select id from public.events where is_published = true or is_active = true)
  );

drop policy if exists auth_alert_settings_own on public.student_alert_settings;
create policy auth_alert_settings_own on public.student_alert_settings
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_event_registrations_own on public.event_registrations;
create policy auth_event_registrations_own on public.event_registrations
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_event_reminders_own on public.event_reminders;
create policy auth_event_reminders_own on public.event_reminders
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_alert_reads_own on public.student_alert_reads;
create policy auth_alert_reads_own on public.student_alert_reads
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());
```

- [ ] **Step 2: Update `WEB/backend/supabase/demo_permissions.sql` to mirror the authenticated RLS policies (removing stale anon student/PIN policies)**
- [ ] **Step 3: Write idempotent Supabase demo seed script in `WEB/backend/supabase/demo_seed.sql` (and mirror to `WEB/backend/demo_seed.sql`)**

Include:
  1. `public.programs`: `BSIT` (`Engr. Roberto Santos`), `BSCS` (`Prof. Clarissa Mendoza`), `BSN` (`Dr. Marites Villanueva`), `BSBA`, `BSED`, `BSHM`, `BSTM`, `BSCRIM`, `BSPSYCH`, `BSCE`.
  2. Helper `DO $$ ... $$` block creating/updating Supabase Auth users in `auth.users` and `auth.identities` (with `crypt(..., gen_salt('bf'))`, `email_confirmed_at = now()`, `aud = 'authenticated'`, `role = 'authenticated'`) for:
     - `c240901@student.smcti.local` / `ALEX2026` → `C240901` (*Alex M. Dela Cruz*, `BSIT`, `3rd Year`, `1st Semester`, `2026–2027`, `Roman Catholic`, RFID `11223344`)
     - `c230902@student.smcti.local` / `JAMES2026` → `C230902` (*James R. Villanueva*, `BSCS`, `2nd Year`, `1st Semester`, `2026–2027`, `Roman Catholic`, RFID `AABBCCDD`)
     - `c220903@student.smcti.local` / `COLE2026` → `C220903` (*Cole T. Navarro*, `BSN`, `4th Year`, `1st Semester`, `2026–2027`, `Evangelical Christian`, RFID `55667788`)
  3. Events (`public.events`):
     - Set previous `is_active = true` rows to `is_active = false`, then upsert today's single active live event (`is_active = true, is_published = true`) **Foundation Day 2026 Grand Opening** (`SMCT Gymnasium, Gate 2`, tap-in `7:30–8:00 AM`, tap-out `11:30 AM–12:00 PM`, `is_required = true`, `attire = 'Official SMCT uniform'`, `organizer = 'Office of Student Affairs'`).
     - Upsert 9 upcoming published events (`is_active = false, is_published = true`): *Marian Thanksgiving Mass* (+1d), *Career Fair 2026* (+3d), *Basketball Finals* (+4d), *Research Colloquium* (+5d), *Women's Volleyball Semifinals* (+7d), *Student Leaders General Assembly* (+10d), *AI & Computing Symposium* (+22d), *Intramurals Opening Parade* (+28d), *Community Outreach Day* (+35d).
     - Upsert 3 completed past events (`is_active = false, is_published = true`): *Nutrition Month* (-14d), *Buwan ng Wika* (-35d), *Student Assembly* (-60d).
  4. `public.attendance`: upsert realistic attendance rows for Alex, James, and Cole across today's Foundation Day Opening + past events (`checked_out_at`, `attendance_role`, `signature = 'OSAS Verified'`).
  5. `public.announcements` (guarded with `to_regclass('public.announcements') is not null`): insert sample `change`, `reminder`, and `tapout` announcements if not already present.
  6. `public.student_alert_settings`, `public.event_reminders`, and `public.event_registrations`: upsert initial defaults for seeded students.

- [ ] **Step 4: Update `WEB/backend/API.md` and `APP/README.md` with migration order, Supabase Auth setup, and demo credentials (`C240901`/`ALEX2026`, `C230902`/`JAMES2026`, `C220903`/`COLE2026`)**
- [ ] **Step 5: Verify SQL files are clean and commit Task 1**

Run: `git status --short; git add WEB/backend/supabase/migrations/20261229000100_full_supabase_portal.sql WEB/backend/supabase/demo_permissions.sql WEB/backend/supabase/demo_seed.sql WEB/backend/demo_seed.sql WEB/backend/API.md APP/README.md; git commit -m "feat(supabase): add Auth RLS migration and full demo seed data"`

---

### Task 2: Models, `shared_preferences`, `StudentPortalApi` & `SupabaseService`

**Files:**
- Create: `APP/lib/backend/models/alert_settings.dart`
- Modify: `APP/lib/backend/models/student.dart`
- Modify: `APP/lib/backend/models/announcement.dart`
- Modify: `APP/lib/frontend/screens/alerts/alert_settings_screen.dart` (import & export `alert_settings.dart` instead of defining duplicate types)
- Modify: `APP/pubspec.yaml` (add `shared_preferences: ^2.5.6`)
- Modify: `APP/lib/backend/services/student_portal_api.dart`
- Modify: `APP/lib/backend/services/supabase_service.dart`
- Create: `APP/test/helpers/fake_portal_api.dart`
- Create: `APP/test/supabase_models_test.dart`

**Interfaces:**
- Produces:
  - `AlertReminderLead`, `AlertSettings` (`fromMap`, `toMap`) in `APP/lib/backend/models/alert_settings.dart`
  - `Student` (`programHead`, `resolvedReligion`, `resolvedSemester`, `resolvedSchoolYear` with zero hardcoded `'Roman Catholic'` or date-invented defaults)
  - `Announcement` (`id`)
  - Full `StudentPortalApi` interface & `SupabaseService` implementation (`studentEmailForId`, `getCurrentStudent`, `loginWithStudentId`, `signOut`, `updateStudentProfile`, `getAlertSettings`, `saveAlertSettings`, `getEventReminders`, `setEventReminder`, `getEventRegistrations`, `setEventRegistration`, `getReadAlertIds`, `markAlertsRead`)
  - Reusable `FakePortalApi` in `APP/test/helpers/fake_portal_api.dart`

- [ ] **Step 1: Write failing unit tests in `APP/test/supabase_models_test.dart`**

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smcti_event_app/backend/models/alert_settings.dart';
import 'package:smcti_event_app/backend/models/announcement.dart';
import 'package:smcti_event_app/backend/models/student.dart';
import 'package:smcti_event_app/backend/services/supabase_service.dart';

void main() {
  test('studentEmailForId normalizes School ID to deterministic Auth email', () {
    expect(
      SupabaseService.studentEmailForId(' C240901 '),
      'c240901@student.smcti.local',
    );
    expect(
      SupabaseService.studentEmailForId('2023-01542'),
      '2023-01542@student.smcti.local',
    );
  });

  test('Student parses programHead and does not invent default religion/semester/SY', () {
    final bare = Student.fromMap({
      'id': 1,
      'student_no': 'C240901',
      'full_name': 'Alex Dela Cruz',
      'programs': {
        'code': 'BSIT',
        'name': 'Information Technology',
        'program_head': 'Engr. Roberto Santos',
      },
    });
    expect(bare.programHead, 'Engr. Roberto Santos');
    expect(bare.resolvedReligion, '');
    expect(bare.resolvedSemester, '');
    expect(bare.resolvedSchoolYear, '');
  });

  test('AlertSettings round-trips through Supabase map representation', () {
    final parsed = AlertSettings.fromMap({
      'allow_alerts': false,
      'reminder_leads': ['3_hours', '15_minutes'],
      'required_events': false,
      'tap_receipts': true,
      'school_memos': false,
      'quiet_hours': true,
    });
    expect(parsed.allowAlerts, isFalse);
    expect(parsed.reminderLeads, {
      AlertReminderLead.threeHours,
      AlertReminderLead.fifteenMinutes,
    });
    expect(parsed.quietHours, isTrue);

    final map = parsed.toMap(studentId: 42);
    expect(map['student_id'], 42);
    expect(map['allow_alerts'], isFalse);
    expect(map['reminder_leads'], containsAll(['3_hours', '15_minutes']));
  });

  test('Announcement parses optional id from Supabase map', () {
    final ann = Announcement.fromMap({
      'id': 'uuid-123',
      'type': 'change',
      'title': 'Venue update',
      'message': 'Moved to AVR Hall',
      'publish_at': '2026-12-29T08:00:00Z',
    });
    expect(ann.id, 'uuid-123');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `Set-Location APP; flutter test --no-pub test/supabase_models_test.dart`
Expected: FAIL (missing `alert_settings.dart`, `studentEmailForId`, `programHead`, `Announcement.id`).

- [ ] **Step 3: Add `shared_preferences: ^2.5.6` to `APP/pubspec.yaml` and run `flutter pub get --offline`**
- [ ] **Step 4: Create `APP/lib/backend/models/alert_settings.dart` and re-export it from `APP/lib/frontend/screens/alerts/alert_settings_screen.dart`**
- [ ] **Step 5: Update `Student` (`programHead`, no hardcoded `'Roman Catholic'` or date-invented `resolvedSemester`/`resolvedSchoolYear`) and `Announcement` (optional `id`)**
- [ ] **Step 6: Expand `StudentPortalApi` and implement every method in `SupabaseService`**
  - `studentEmailForId` maps `<lowercased-id>@student.smcti.local`.
  - `loginWithStudentId` signs in via `_client.auth.signInWithPassword(email: email, password: trimmedPassword)`, saves `keep_signed_in` in `SharedPreferences`, fetches student joined with `programs(code, name, program_head)` by `auth_user_id = user.id`, and throws friendly errors on `AuthException` (never leaking raw internals).
  - `getCurrentStudent` checks `SharedPreferences` `keep_signed_in`; if `false`, calls `signOut()` and returns `null`; otherwise queries `students` by `auth_user_id = currentUser.id`.
  - `signOut` calls `_client.auth.signOut()`.
  - `updateStudentProfile` looks up `program_id` from `programs` when `programCode` is non-empty, updates `full_name`, `program_id`, `year_level`, `semester`, `school_year`, `religion` on `students` where `id = studentId`, and returns `Student.fromMap(row)`.
  - `getActiveEvents` queries `events` with `.or('is_published.eq.true,is_active.eq.true')` selecting all event detail columns.
  - `getAnnouncements` selects `id, type, title, message, event_title, publish_at`.
  - `getAlertSettings` / `saveAlertSettings` read/upsert `student_alert_settings`.
  - `getEventReminders` / `setEventReminder` read/upsert/delete `event_reminders`.
  - `getEventRegistrations` / `setEventRegistration` read/upsert/delete `event_registrations`.
  - `getReadAlertIds` / `markAlertsRead` read/upsert `student_alert_reads`.
- [ ] **Step 7: Create `APP/test/helpers/fake_portal_api.dart` implementing the full `StudentPortalApi` contract with configurable in-memory state + call tracking**
- [ ] **Step 8: Run `flutter test --no-pub test/supabase_models_test.dart` to verify GREEN, then commit Task 2**

Run: `Set-Location APP; flutter test --no-pub test/supabase_models_test.dart --reporter expanded`
Expected: PASS (4/4).

---

### Task 3: Auth Session Restore & Login/Logout Wiring (`app.dart`, `login_screen.dart`, `dashboard_screen.dart`)

**Files:**
- Modify: `APP/lib/app.dart`
- Modify: `APP/lib/frontend/screens/onboarding/onboarding_screen.dart` (pass optional `api` through to `LoginScreen`)
- Modify: `APP/lib/frontend/screens/login/login_screen.dart`
- Modify: `APP/lib/frontend/screens/dashboard/dashboard_screen.dart` (`_logout` calls `_api.signOut()`, passes `api` to `LoginScreen`)
- Modify: `APP/test/login_test.dart`
- Modify: `APP/test/widget_test.dart`

**Interfaces:**
- Consumes: `StudentPortalApi.getCurrentStudent`, `loginWithStudentId({studentNo, password, keepSignedIn})`, `signOut()`.
- Produces: `SmctiApp({initialize, configured, api})`, `OnboardingScreen({api})`, `LoginScreen({api})`.

- [ ] **Step 1: Update `APP/test/login_test.dart` and `APP/test/widget_test.dart` to use `FakePortalApi` and test:**
  - Password preserves exact case (e.g. `'Alex@2026'` is NOT forced uppercase), trims outer spaces, and forwards `keepSignedIn`.
  - `SmctiApp` restores an authenticated student from `api.getCurrentStudent()` directly into `DashboardScreen` (skipping Onboarding/Login).
  - Logging out from Profile calls `api.signOut()` before showing `LoginScreen`.
- [ ] **Step 2: Run tests to verify RED**

Run: `Set-Location APP; flutter test --no-pub test/login_test.dart test/widget_test.dart`
Expected: FAIL (`SmctiApp` has no `api` / session restore, `LoginScreen` uppercases password).

- [ ] **Step 3: Implement auth session restore in `app.dart`, pass `api` through `OnboardingScreen`, update `LoginScreen` password handling & help text, and call `_api.signOut()` in `DashboardScreen._logout()`**
- [ ] **Step 4: Run `flutter test --no-pub test/login_test.dart test/widget_test.dart` to verify GREEN, then commit Task 3**

---

### Task 4: Live Events & Event Detail Screen (Remove Static Dummy Events & Hardcoded Copy)

**Files:**
- Modify: `APP/lib/frontend/screens/events/events_view.dart`
- Modify: `APP/lib/frontend/screens/event_detail/event_detail_screen.dart`
- Modify: `APP/lib/frontend/screens/dashboard/dashboard_screen.dart`
- Modify: `APP/test/events_test.dart`
- Modify: `APP/test/event_detail_test.dart`

**Interfaces:**
- Consumes: `StudentPortalApi.getActiveEvents`, `getEventReminders`, `setEventReminder`, `getEventRegistrations`, `setEventRegistration`.
- Produces:
  - `EventsView` with zero static dummy builders (`buildDummyEvents`, `mergeDummyEventsIfSparse` deleted; `isEventCheckedIn` uses `attendanceHistory` only).
  - `EventDetailScreen({required event, isRegistered, isReminded, onToggleRegister, onToggleReminder})` rendering live Supabase event fields.

- [ ] **Step 1: Update `APP/test/events_test.dart` and `APP/test/event_detail_test.dart` to test:**
  - Empty `getActiveEvents()` renders clean empty state (`'No active events scheduled yet.'`) with ZERO hardcoded dummy events (`Foundation Day Opening` not present).
  - Toggling reminder bell in Events calls `setEventReminder` and persists via `StudentPortalApi`.
  - `EventDetailScreen` renders real event title, required/category chips, tap-in/tap-out windows, date, venue, attire, organizer from the passed `event` map (omitting optional rows cleanly when null), toggles **Register / Registered** and **Reminder** via callbacks, and copies event info on **Share**.
- [ ] **Step 2: Run tests to verify RED**

Run: `Set-Location APP; flutter test --no-pub test/events_test.dart test/event_detail_test.dart`
Expected: FAIL.

- [ ] **Step 3: Delete `buildDummyEvents`, `mergeDummyEventsIfSparse`, and `event['is_checked_in']` check in `events_view.dart`; pass live `snap.data ?? const []` in `dashboard_screen.dart`**
- [ ] **Step 4: Refactor `EventDetailScreen` to render the passed `event` map with working Register, Reminder, and Share controls, and wire `getEventReminders`/`setEventReminder` and `getEventRegistrations`/`setEventRegistration` in `DashboardScreen`**
- [ ] **Step 5: Run `flutter test --no-pub test/events_test.dart test/event_detail_test.dart` to verify GREEN, then commit Task 4**

---

### Task 5: Live Home & Alerts (Remove Static Dummy Alerts & Persist Read State)

**Files:**
- Modify: `APP/lib/frontend/screens/alerts/alerts_view.dart`
- Modify: `APP/lib/frontend/screens/dashboard/dashboard_screen.dart`
- Modify: `APP/test/alerts_test.dart`
- Modify: `APP/test/dashboard_test.dart`

**Interfaces:**
- Consumes: `StudentPortalApi.getAnnouncements`, `getAttendanceHistory`, `getReadAlertIds`, `markAlertsRead`.
- Produces: `buildAlertEntries` using stable `ann:${a.id}` keys when `a.id` is present; zero `buildDummyAlertEntries` or `Demo · Missing tap-out` fallbacks.

- [ ] **Step 1: Update `APP/test/alerts_test.dart` and `APP/test/dashboard_test.dart` to test:**
  - Empty `announcements` + empty `attendanceHistory` renders `'No alerts yet.'` with ZERO static dummy entries.
  - Quiet day on Home with zero `tapout` announcements does NOT render `'Demo · Missing tap-out'`.
  - Tapping an unread alert or **Mark all read** calls `api.markAlertsRead` and restores read status from `api.getReadAlertIds`.
- [ ] **Step 2: Run tests to verify RED**

Run: `Set-Location APP; flutter test --no-pub test/alerts_test.dart test/dashboard_test.dart`
Expected: FAIL.

- [ ] **Step 3: Delete `buildDummyAlertEntries` from `alerts_view.dart`, remove `showDemo` / `Demo · Missing tap-out` from `dashboard_screen.dart`, and wire `getReadAlertIds` + `markAlertsRead` into `DashboardScreen`**
- [ ] **Step 4: Run `flutter test --no-pub test/alerts_test.dart test/dashboard_test.dart` to verify GREEN, then commit Task 5**

---

### Task 6: Live Alert Settings, Student Information, Attendance Activity Card & Feedback

**Files:**
- Modify: `APP/lib/frontend/screens/alerts/alert_settings_screen.dart`
- Modify: `APP/lib/frontend/screens/profile/profile_view.dart`
- Modify: `APP/lib/frontend/screens/profile/student_information_screen.dart`
- Modify: `APP/lib/frontend/screens/attendance_history/attendance_history_screen.dart`
- Modify: `APP/lib/frontend/screens/feedback/feedback_screen.dart`
- Modify: `APP/lib/frontend/screens/dashboard/dashboard_screen.dart`
- Modify: `APP/test/alert_settings_test.dart`
- Modify: `APP/test/student_information_test.dart`
- Modify: `APP/test/profile_test.dart`

**Interfaces:**
- Consumes: `StudentPortalApi.getAlertSettings`, `saveAlertSettings`, `updateStudentProfile`, `getAttendanceHistory`, `submitFeedback`.
- Produces: Full Supabase persistence across Alert Settings, Student Information, Attendance Activity Card (`student.programHead`), and Feedback (`api` injection).

- [ ] **Step 1: Update `APP/test/alert_settings_test.dart`, `APP/test/student_information_test.dart`, and `APP/test/profile_test.dart` to test:**
  - `AlertSettingsScreen` loads persisted settings from `api.getAlertSettings`, persists changes via `api.saveAlertSettings`, and reverts + shows an inline error banner if saving fails.
  - `StudentInformationScreen` keeps `ID number` read-only (no `student-info-id-field` editable input), persists edits via `api.updateStudentProfile`, updates Profile & Attendance Activity Card, and displays `'Not set'` when optional fields are null (no hardcoded `'Roman Catholic'`).
  - `AttendanceHistoryScreen` renders `student.programHead` from `Student` rather than hardcoded `'Engr. Roberto Santos'`.
- [ ] **Step 2: Run tests to verify RED**

Run: `Set-Location APP; flutter test --no-pub test/alert_settings_test.dart test/student_information_test.dart test/profile_test.dart`
Expected: FAIL.

- [ ] **Step 3: Wire `AlertSettingsScreen`, `StudentInformationScreen`, `ProfileView`, `AttendanceHistoryScreen`, `FeedbackScreen`, and `DashboardScreen` to live `StudentPortalApi` methods**
- [ ] **Step 4: Run full verification gate (`dart format`, `flutter analyze --no-pub`, `flutter test --no-pub --reporter expanded`) and confirm ZERO remaining `buildDummy` / `Demo ·` / static dummy references in `APP/lib/`**

Run: `Set-Location APP; dart format lib test; flutter analyze --no-pub; flutter test --no-pub --reporter expanded`
Expected: 0 analyzer issues, all tests pass.

- [ ] **Step 5: Commit Task 6**
