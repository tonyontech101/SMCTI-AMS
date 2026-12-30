# API contract and SQL setup

The database is relational: `programs`, `students`, and `events` are parent records; `attendance` links one student to one event; `event_feedback` links feedback to both; `rfid_scan_events` keeps a record of every scan attempt and links it to the student, event, and attendance row when possible. Per-student preferences live in `student_alert_settings`, `event_registrations`, `event_reminders`, and `student_alert_reads`. The app reads `student_attendance_summary` and `student_points_total` views (`security_invoker = true`).

## RFID endpoint

`POST /functions/v1/attendance-scan`

Headers: `apikey: <publishable key>`, `x-device-key: <device secret>`, and `Content-Type: application/json`.

```json
{
  "card_uid": "01:02:03:04",
  "device_id": "ESP32-RFID-SCANNER-01"
}
```

The function normalizes the UID, looks up `students.rfid_uid`, chooses the latest active event (`is_active = true`), writes one unique `(student_id, event_id)` row to `attendance`, then writes a scan audit row. Its result code is `recorded`, `duplicate`, `unknown_card`, or `no_active_event`. Firmware never sends a student name or attendance status.

No changes are required to `attendance-scan` or the ESP32/Wokwi firmware. Keep only today's live check-in event with `is_active = true` (`Foundation Day 2026 Grand Opening`); scheduled and completed events use `is_active = false, is_published = true`. Note that `supabase/demo_seed.sql` seeds attendance rows for the three demo students on today's event, so scanning their seeded UIDs against that event returns `duplicate` unless testing with an unrecorded card/event or removing that attendance row first.

## SQL Editor setup

Run the migrations in order, then run the canonical demo seed script in the Supabase SQL Editor (all scripts are idempotent and safe to re-run):

1. `supabase/migrations/20261221000100_rfid_scan_events.sql` — core tables, views, and `rfid_scan_events`.
2. `supabase/migrations/20261226000100_announcements.sql` — `announcements` table and admin/due-read policies.
3. `supabase/migrations/20261229000100_full_supabase_portal.sql` — extended portal columns, `student_attendance_summary` view, per-student preference tables, immutable-field trigger on `students`, and strict Supabase Auth RLS policies (also expands `announcements_audience_check` to allow `BSIT`).
4. `supabase/demo_seed.sql` — canonical seed script (`WEB/backend/demo_seed.sql` only points here). Seeds 10 SMCTI programs, 3 Supabase Auth demo accounts linked to `public.students`, 1 active + 9 upcoming + 3 past events, attendance rows, 4 due announcements, and default alert settings/reminders/registrations. The final query shows scan, student, event, and attendance IDs together.

`supabase/demo_permissions.sql` mirrors the authenticated RLS grants and policies from `20261229000100_full_supabase_portal.sql` and never re-introduces anonymous access to student rows or PINs.

## Student authentication & demo accounts

The mobile app signs in with **Supabase Auth** (`signInWithPassword`) by mapping the student's School ID to `<lowercased-id>@student.smcti.local` (for example, `C240901` → `c240901@student.smcti.local`).

| School ID | Password | Auth email | Program | RFID UID |
| --- | --- | --- | --- | --- |
| `C240901` | `ALEX2026` | `c240901@student.smcti.local` | `BSIT` | `11223344` |
| `C230902` | `JAMES2026` | `c230902@student.smcti.local` | `BSCS` | `AABBCCDD` |
| `C220903` | `COLE2026` | `c220903@student.smcti.local` | `BSN` | `55667788` |

These demo passwords are public test values, not production credentials.

### Access control summary

- `anon` has all privileges revoked on `programs`, `students`, `events`, `attendance`, `event_feedback`, `student_attendance_summary`, `student_points_total`, and all four per-student tables. PINs are never exposed publicly.
- `authenticated` can read `programs`, published/active `events`, and only its own rows via `auth.uid()` and `public.current_student_id()`.
- Students may update their own editable profile columns on `public.students`; trigger `trg_protect_student_immutable_fields` blocks changes to `id`, `auth_user_id`, `student_no`, `rfid_uid`, `pin`, and `created_at`.
- `announcements` retains `announcements_read_due` (`publish_at <= now()`) and admin-only send policies.

## Deploying Edge Functions

From `WEB/backend`, use the Supabase CLI:

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
supabase secrets set RFID_DEVICE_KEY=YOUR_LONG_RANDOM_DEVICE_KEY
supabase functions deploy attendance-scan
```

Set the same random key in local ignored `APP/RFID_Scanner/include/SupabaseConfig.h`. The function uses the server-side Supabase key from its hosted runtime; do not put a service role/secret key in the app or firmware.

## Announcements

Table `announcements` (migration `20261226000100_announcements.sql`; audience constraint extended in `20261229000100_full_supabase_portal.sql`). The console inserts rows; the app reads rows whose `publish_at` has passed. This is an in-app list, not a push notification.

To turn it on:

1. Run the migrations in the Supabase SQL Editor (listed above).
2. In Authentication, add a user for the office, then give it the admin role (put the real email in):

```sql
update auth.users
set raw_app_meta_data = raw_app_meta_data || '{"role":"admin"}'
where email = 'office@example.com';
```

3. Put the project values in `WEB/admin/.env.local` (never the service role key), then restart the dev server:

```
NEXT_PUBLIC_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```

4. Put the same two values in `APP/.env` as `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, then sign in to the console again with the office account.
