# API contract and SQL setup

The database is relational: `students` and `events` are parent records; `attendance` links one student to one event; `event_feedback` links feedback to both; `rfid_scan_events` keeps a record of every scan attempt and links it to the student, event, and attendance row when possible. The app reads `student_attendance_summary` and `student_points_total` views.

## RFID endpoint

`POST /functions/v1/attendance-scan`

Headers: `apikey: <publishable key>`, `x-device-key: <device secret>`, and `Content-Type: application/json`.

```json
{
  "card_uid": "01:02:03:04",
  "device_id": "ESP32-RFID-SCANNER-01"
}
```

The function normalizes the UID, looks up `students.rfid_uid`, chooses the latest active event, writes one unique `(student_id, event_id)` row to `attendance`, then writes a scan audit row. Its result code is `recorded`, `duplicate`, `unknown_card`, or `no_active_event`. Firmware never sends a student name or attendance status.

## SQL Editor setup

For the Supabase project where you previously ran only the scan table SQL, paste the full contents of `supabase/migrations/20261221000100_rfid_scan_events.sql` into SQL Editor and run it again. The script is idempotent for the scan table and creates the core app tables/views as well. Then run `supabase/demo_seed.sql` to add Alex, James, and Cole with their green/red/yellow Wokwi UIDs, and activate Nutrition Month for scans. The final query in the seed file shows scan, student, event, and attendance IDs together.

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

The migration protects raw scan rows with RLS and gives the app demo-only policies for the three fictional seeded students, active events, attendance summaries, and feedback inserts. The demo policy permits these sample PINs to be read by a public client, so do not add real students under this policy. Replace the legacy last-name login and policies with authenticated per-student access before using real data or publishing a live service.



## Announcements

Table `announcements` (migration `20261226000100_announcements.sql`). The console inserts rows; the app reads rows whose `publish_at` has passed. This is an in-app list, not a push notification.

To turn it on:

1. Run the migration in the Supabase SQL Editor.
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
