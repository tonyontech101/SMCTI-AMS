# Full Supabase Integration & Removal of Static Dummy Data (Mobile App)

**Date:** 2026-12-29  
**Scope:** Flutter mobile app (`APP/`) + Supabase SQL migrations, RLS policies, and seed data (`WEB/backend/supabase/`).  
**Out of Scope:** `WEB/admin/` (Next.js admin console), `WEB/backend/supabase/functions/attendance-scan/index.ts`, and `APP/RFID_Scanner/` firmware (RFID scanner compatibility is preserved with zero changes).

---

## 1. Goals

1. Wire every mobile student portal feature (Authentication, Home, Events, Event Detail, Alerts, Alert Settings, Profile, Student Information, Attendance Activity Card, and Feedback) to live Supabase reads and writes through `StudentPortalApi` / `SupabaseService`.
2. Migrate mobile authentication from anonymous `students.pin` reads to **Supabase Auth** (`auth.users`) with strict per-student Row Level Security (`auth.uid()`).
3. Remove all hardcoded static dummy data and fallback generators from `APP/lib/` so screens render real Supabase data or clean empty/loading/error states.
4. Provide an idempotent Supabase SQL migration and demo seed script (`WEB/backend/supabase/demo_seed.sql`) populating realistic SMCTI programs, Auth-linked students, events, attendance records, announcements, and student preferences directly in Supabase.
5. Keep `attendance-scan` Edge Function and ESP32/Wokwi RFID scanner completely untouched and functional.

---

## 2. Database Schema, Auth & RLS (`WEB/backend/supabase/migrations/20261229000100_full_supabase_portal.sql`)

### 2.1 RFID Scanner Compatibility Guarantee
`WEB/backend/supabase/functions/attendance-scan/index.ts` runs using the `service_role` key (bypassing RLS), looks up `students.rfid_uid`, queries `events` with `is_active = true ORDER BY event_date DESC LIMIT 1`, and inserts `{ student_id, event_id, status: 'present', device_id, card_uid }` into `attendance`.

To preserve 100% compatibility without touching `attendance-scan`:
- All new columns added to `students`, `events`, and `attendance` are nullable or carry default values.
- `public.events` gains `is_published boolean not null default true`:
  - Only the current live check-in event has `is_active = true` (so the RFID scanner always targets it).
  - Scheduled future and completed past events have `is_active = false, is_published = true`, and the mobile app queries `is_published = true or is_active = true`.

### 2.2 Extensions to Existing Tables
- `public.programs`:
  - `program_head text`
- `public.students`:
  - `auth_user_id uuid unique references auth.users(id) on delete set null`
  - `year_level text`
  - `semester text`
  - `school_year text`
  - `religion text`
  - `alter column pin drop not null` (kept only for schema backward compatibility; never queried by the mobile app or exposed to `anon`).
- `public.events`:
  - `is_published boolean not null default true`
  - `end_time timestamptz`
  - `tap_in_start timestamptz`
  - `tap_in_cutoff timestamptz`
  - `tap_out_start timestamptz`
  - `tap_out_end timestamptz`
  - `is_required boolean not null default false`
  - `attire text`
  - `organizer text`
- `public.attendance`:
  - `checked_out_at timestamptz`
  - `attendance_role text check (attendance_role is null or attendance_role in ('participant', 'audience'))`
  - `signature text`
- `public.student_attendance_summary` view (`with (security_invoker = true)`):
  - Exposes `student_id`, `event_id`, `event_title`, `event_type`, `attended_at`, `checked_out_at`, `status`, `attendance_role`, `signature`, `points`.

### 2.3 New Per-Student Tables
All four tables reference `public.students(id) on delete cascade` (and `public.events(id) on delete cascade` where applicable):

1. `public.student_alert_settings`
   - `student_id integer primary key references public.students(id) on delete cascade`
   - `allow_alerts boolean not null default true`
   - `reminder_leads text[] not null default array['1_day', '1_hour']` (check constraint validating values subset of `['1_day', '3_hours', '1_hour', '15_minutes']`)
   - `required_events boolean not null default true`
   - `tap_receipts boolean not null default true`
   - `school_memos boolean not null default true`
   - `quiet_hours boolean not null default false`
   - `updated_at timestamptz not null default now()`
2. `public.event_registrations`
   - `student_id integer not null references public.students(id) on delete cascade`
   - `event_id integer not null references public.events(id) on delete cascade`
   - `registered_at timestamptz not null default now()`
   - `primary key (student_id, event_id)`
3. `public.event_reminders`
   - `student_id integer not null references public.students(id) on delete cascade`
   - `event_id integer not null references public.events(id) on delete cascade`
   - `created_at timestamptz not null default now()`
   - `primary key (student_id, event_id)`
4. `public.student_alert_reads`
   - `student_id integer not null references public.students(id) on delete cascade`
   - `alert_key text not null check (char_length(btrim(alert_key)) between 1 and 200)`
   - `read_at timestamptz not null default now()`
   - `primary key (student_id, alert_key)`

### 2.4 Authentication, Helper Function & Row Level Security
- Helper function `public.current_student_id() returns integer` (`language sql stable security definer set search_path = public`):
  - Returns `select id from public.students where auth_user_id = auth.uid() limit 1`.
- **Revoke `anon` access** from `students`, `attendance`, `event_feedback`, `student_attendance_summary`, `student_points_total`, and all four new tables. Drop legacy `demo_*` anon policies (`demo_students_read`, `demo_attendance_read`, `demo_feedback_insert`).
- **`authenticated` grants & policies:**
  - `programs`: `SELECT` (`using (true)`).
  - `events`: `SELECT` (`using (is_published = true or is_active = true)`).
  - `announcements`: keep existing `announcements_read_due` (`publish_at <= now()`) and admin policies.
  - `students`: `SELECT` and `UPDATE` strictly `using (auth_user_id = auth.uid())` / `with check (auth_user_id = auth.uid())`.
    - Add a `BEFORE UPDATE` trigger `public.protect_student_immutable_fields()` that rejects updates changing `id`, `auth_user_id`, `student_no`, `rfid_uid`, `pin`, or `created_at` when invoked by `authenticated` (`current_user` / `auth.role() = 'authenticated'`), allowing students to update only `full_name`, `program_id`, `year_level`, `semester`, `school_year`, and `religion`.
  - `attendance`: `SELECT` where `student_id = public.current_student_id()`.
  - `event_feedback`: `SELECT` and `INSERT` where `student_id = public.current_student_id()` and `event_id in (select id from public.events where is_published = true or is_active = true)`.
  - `student_alert_settings`: `SELECT`, `INSERT`, `UPDATE` where `student_id = public.current_student_id()`.
  - `event_registrations`, `event_reminders`, `student_alert_reads`: `SELECT`, `INSERT`, `DELETE` where `student_id = public.current_student_id()`.

---

## 3. Flutter Architecture & Removal of Static Dummy Data

### 3.1 Auth & Session Lifecycle
- **School ID to Email Mapping:** `SupabaseService.studentEmailForId(String studentNo)` maps `studentNo.trim().toLowerCase()` → `<id>@student.smcti.local` (e.g., `C240901` → `c240901@student.smcti.local`).
- **Sign In (`LoginScreen`):**
  - Keeps the **School ID + Password** UI.
  - Removes forced `.toUpperCase()` and `TextCapitalization.characters` on the password field so standard Supabase Auth passwords work reliably.
  - Calls `api.loginWithStudentId(studentNo: studentNo, password: password, keepSignedIn: _keepSignedIn)`.
  - `SupabaseService` signs in via `auth.signInWithPassword(email: email, password: password)`, persists the `keep_signed_in` flag using `shared_preferences` (added as an explicit dependency in `APP/pubspec.yaml`, matching the version already locked by `supabase_flutter`), and fetches the authenticated `Student` row via `auth_user_id = auth.uid()`.
  - User-facing errors stay safe and clear (e.g., `"Invalid School ID or password."` for auth rejection; never exposing stack traces or internal SQL errors).
- **Session Restore & Logout (`SmctiApp`, `DashboardScreen`):**
  - On startup in `SmctiApp`, after splash + initialization complete, call `api.getCurrentStudent()`.
  - If `keep_signed_in` was saved as `false`, `getCurrentStudent()` signs out any leftover session and returns `null`.
  - If a valid authenticated session and student row exist, `SmctiApp` opens `DashboardScreen(student: student)` directly instead of `OnboardingScreen`.
  - On **Log out**, `DashboardScreen` calls `await _api.signOut()` before navigating to `LoginScreen`.

### 3.2 Expanded `StudentPortalApi` Contract (`APP/lib/backend/services/student_portal_api.dart`)
```dart
abstract interface class StudentPortalApi {
  Future<Student?> getCurrentStudent();
  Future<Student?> loginWithStudentId({
    required String studentNo,
    required String password,
    bool keepSignedIn = true,
  });
  Future<void> signOut();
  Future<Student> updateStudentProfile({
    required int studentId,
    required String fullName,
    String? programCode,
    String? yearLevel,
    String? semester,
    String? schoolYear,
    String? religion,
  });

  Future<Map<String, dynamic>> getStudentTotals(int studentId);
  Future<List<Map<String, dynamic>>> getAttendanceHistory(int studentId);
  Future<List<Map<String, dynamic>>> getActiveEvents();
  Future<List<Announcement>> getAnnouncements({String? programCode});

  Future<AlertSettings> getAlertSettings(int studentId);
  Future<void> saveAlertSettings({
    required int studentId,
    required AlertSettings settings,
  });

  Future<Set<int>> getEventReminders(int studentId);
  Future<void> setEventReminder({
    required int studentId,
    required int eventId,
    required bool reminded,
  });

  Future<Set<int>> getEventRegistrations(int studentId);
  Future<void> setEventRegistration({
    required int studentId,
    required int eventId,
    required bool registered,
  });

  Future<Set<String>> getReadAlertIds(int studentId);
  Future<void> markAlertsRead({
    required int studentId,
    required Iterable<String> alertKeys,
  });

  Future<void> submitFeedback({
    required int eventId,
    required int studentId,
    required String type,
    required String message,
    int? rating,
  });
}
```

### 3.3 Models Updated
- **`Student` (`APP/lib/backend/models/student.dart`):**
  - Add `programHead` (`programs.program_head`).
  - Remove hardcoded `'Roman Catholic'` and date-invented fallbacks from `Student`: `resolvedReligion`, `resolvedSemester`, and `resolvedSchoolYear` return the trimmed DB value when present and `''` when unset (displaying `'Not set'` on `StudentInformationScreen` and empty underline on the Activity Card).
- **`Announcement` (`APP/lib/backend/models/announcement.dart`):**
  - Add optional `id` (`String?`) parsed from `map['id']` so alert read keys (`ann:<id>`) are stable across refreshes.

### 3.4 Complete Removal of Static Dummy Data Across Screens
| Screen / File | Static Dummy Data Removed | Live Supabase Behavior |
| --- | --- | --- |
| `dashboard_screen.dart` (Home) | `showDemo` & synthetic `Demo · Missing tap-out` alert; `buildDummyAlertEntries` fallback; `mergeDummyEventsIfSparse` fallback | Reads live events, attendance, announcements, reminders, registrations, read alert keys, and alert settings from `StudentPortalApi` |
| `events_view.dart` | `buildDummyEvents`, `mergeDummyEventsIfSparse`, `is_checked_in` dummy check | Renders live events from `getActiveEvents()`, real `attendanceHistory` check-in badges, persisted reminder bells (`setEventReminder`), and clean empty state when 0 events |
| `event_detail_screen.dart` | Hardcoded `Foundation Day 2026 Grand Opening`, tap windows (`7:30 AM` / `11:30 AM`), venue, uniform attire, organizer, no-op buttons | Accepts live `event` map, `isRegistered`, `isReminded`, `onToggleRegister`, `onToggleReminder`; hides optional fields cleanly when null; persists Register & Reminder to Supabase; Share copies formatted event summary to clipboard |
| `alerts_view.dart` | `buildDummyAlertEntries` | Renders live `announcements` + `attendanceHistory` (or `"No alerts yet."` empty state); persists read state via `markAlertsRead` |
| `alert_settings_screen.dart` & `profile_view.dart` | Local-only `AlertSettings` state | Loads from `getAlertSettings(studentId)` and persists via `saveAlertSettings`; shows inline error message and reverts toggle on failure |
| `student_information_screen.dart` | Local-only edits, editable `ID number`, hardcoded `'Roman Catholic'` | Keeps `ID number` read-only (matching DB trigger); persists `fullName`, `programCode`, `yearLevel`, `semester`, `schoolYear`, `religion` via `updateStudentProfile`, showing saving/error feedback |
| `attendance_history_screen.dart` | Hardcoded `'Engr. Roberto Santos'` for BSIT | Displays `student.programHead` from `programs.program_head` alongside the fixed SMCTI OSAS coordinator signatory, plus all 6 live `Student` fields and live `checked_out_at`, `attendance_role`, `signature` from `student_attendance_summary` |
| `feedback_screen.dart` | Direct `AppApi.instance` coupling | Accepts optional `StudentPortalApi? api` defaulting to `AppApi.instance` |

---

## 4. Supabase Seed Script & Docs (`WEB/backend/supabase/demo_seed.sql`)

An idempotent SQL seed script (safe to run repeatedly in Supabase SQL Editor after migrations, mirrored in `WEB/backend/demo_seed.sql`):

1. **Programs (`public.programs`):** `BSIT` (`Engr. Roberto Santos`), `BSCS` (`Prof. Clarissa Mendoza`), `BSN` (`Dr. Marites Villanueva`), `BSBA`, `BSED`, `BSHM`, `BSTM`, `BSCRIM`, `BSPSYCH`, `BSCE`.
2. **Demo Auth Users (`auth.users` + `auth.identities`) & Linked `public.students`:**
   - `C240901` / `ALEX2026` (`c240901@student.smcti.local`) — *Alex M. Dela Cruz*, `BSIT`, `3rd Year`, `1st Semester`, `2026–2027`, `Roman Catholic`, RFID `11223344`
   - `C230902` / `JAMES2026` (`c230902@student.smcti.local`) — *James R. Villanueva*, `BSCS`, `2nd Year`, `1st Semester`, `2026–2027`, `Roman Catholic`, RFID `AABBCCDD`
   - `C220903` / `COLE2026` (`c220903@student.smcti.local`) — *Cole T. Navarro*, `BSN`, `4th Year`, `1st Semester`, `2026–2027`, `Evangelical Christian`, RFID `55667788`
3. **Events (`public.events`):**
   - Active live event for today (`is_active = true, is_published = true` for untouched RFID scanner): *Foundation Day 2026 Grand Opening* (`SMCT Gymnasium, Gate 2`, tap-in `7:30–8:00 AM`, tap-out `11:30 AM–12:00 PM`, `is_required = true`, `attire = 'Official SMCT uniform'`, `organizer = 'Office of Student Affairs'`).
   - Published upcoming events (`is_active = false, is_published = true`): *Marian Thanksgiving Mass*, *Career Fair 2026*, *Basketball Finals*, *Research Colloquium*, *Women's Volleyball Semifinals*, *Student Leaders General Assembly*, *AI & Computing Symposium*, *Intramurals Opening Parade*, *Community Outreach Day*.
   - Published past events (`is_active = false, is_published = true`): *Nutrition Month*, *Buwan ng Wika*, *Student Assembly*.
4. **Attendance (`public.attendance`):** Sample present/late records for Alex, James, and Cole across today's and past events with `checked_out_at`, `attendance_role`, and `signature`.
5. **Announcements (`public.announcements`):** Sample `change`, `reminder`, and `tapout` rows due now for `all` and `BSIT` across `['android', 'ios']`.
6. **Preferences:** Initial `student_alert_settings`, `event_reminders`, and `event_registrations` rows for seeded students.

`WEB/backend/supabase/demo_permissions.sql`, `WEB/backend/API.md`, and `APP/README.md` are updated to document the Supabase Auth migration, SQL Editor setup order, and demo credentials (`C240901` / `ALEX2026`, `C230902` / `JAMES2026`, `C220903` / `COLE2026`).

---

## 5. Testing & Verification

- Shared fake API helper in `APP/test/helpers/fake_portal_api.dart` implementing the full `StudentPortalApi` contract cleanly so tests stay focused and DRY.
- Update all existing widget tests and add focused coverage for:
  - School ID → Auth email mapping, session restoration on startup, `keepSignedIn = false` behavior, and `signOut()` on logout.
  - Empty Supabase responses on Home, Events, and Alerts rendering clean empty states with zero static dummy data.
  - `EventDetailScreen` rendering real event data from Supabase, persisting Register/Reminder toggles, and handling null optional fields.
  - `AlertSettingsScreen` loading/saving via API and surfacing save errors cleanly.
  - `StudentInformationScreen` persisting edits via `updateStudentProfile`, keeping `ID number` read-only, and syncing updates to Profile and Attendance Activity Card.
  - `AlertsView` persisting read keys via `markAlertsRead`.
- Final verification gate: `dart format`, `flutter analyze --no-pub` (0 issues), and `flutter test --no-pub --reporter expanded` (all tests green).
