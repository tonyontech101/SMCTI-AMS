# SMCTI Event Attendance App

Flutter app for students to view attendance and points, track events and alerts, manage preferences, and send event feedback. Android and iOS Flutter targets are included; the sign-in page adapts to phone and tablet widths.

## App layers

- `lib/frontend/` — screens and widgets.
- `lib/backend/models/` — app data objects.
- `lib/backend/services/student_portal_api.dart` — app API contract for auth, profile, attendance, events, announcements, preferences, and feedback.
- `lib/backend/services/app_api.dart` — one switch point for selecting the API implementation.
- `lib/backend/services/supabase_service.dart` — Supabase Auth + PostgreSQL implementation.
- `lib/backend/config/app_config.dart` — build-time public Supabase configuration.
- `RFID_Scanner/` — ESP32 PlatformIO/Wokwi project.

## Backend setup (Supabase)

Run the SQL migrations in order, then seed the demo data in the Supabase SQL Editor (see `../WEB/backend/API.md` for details):

1. `../WEB/backend/supabase/migrations/20261221000100_rfid_scan_events.sql`
2. `../WEB/backend/supabase/migrations/20261226000100_announcements.sql`
3. `../WEB/backend/supabase/migrations/20261229000100_full_supabase_portal.sql`
4. `../WEB/backend/supabase/demo_seed.sql` (canonical seed script; `../WEB/backend/demo_seed.sql` points here)

### Demo student accounts

The app maps School IDs to `<lowercased-id>@student.smcti.local` for Supabase Auth sign-in (`signInWithPassword`):

| School ID | Password | Auth email | Program | RFID UID |
| --- | --- | --- | --- | --- |
| `C240901` | `ALEX2026` | `c240901@student.smcti.local` | `BSIT` | `11223344` |
| `C230902` | `JAMES2026` | `c230902@student.smcti.local` | `BSCS` | `AABBCCDD` |
| `C220903` | `COLE2026` | `c220903@student.smcti.local` | `BSN` | `55667788` |

## Run on a phone or emulator

Always launch with `--dart-define-from-file=.env` (or use the **SMCTI APP (with local .env)** launch configuration in VS Code). Running plain `flutter run` omits the build-time Supabase settings and triggers the missing-configuration warning screen.

```powershell
Copy-Item .env.example .env
# Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in the JSON file .env
flutter pub get
flutter devices
flutter run --dart-define-from-file=.env
```

When building an APK, pass the same flag:

```powershell
flutter build apk --debug --dart-define-from-file=.env
```

Git ignores `.env`; it is not committed. Build-time values are still inside the app binary and can be extracted. A publishable/anon key is designed to be public. Protect data using Supabase Auth and row-level security; never put a service role key in Flutter or device firmware.

## RFID simulation

Open `RFID_Scanner` as a PlatformIO project in VS Code. Build with PlatformIO, then select **Wokwi: Start Simulator**. The simulator reads the firmware/ELF paths in `RFID_Scanner/wokwi.toml`. Demo card UIDs are in `RFID_Scanner/src/StudentRegistry.cpp`.

`RFID_Scanner/diagram.json` and `RFID_Scanner/wokwi.toml` are local-only and ignored by Git. A fresh clone can build the firmware source, but needs those local Wokwi files to run the simulation.

For cloud scan writes, copy `RFID_Scanner/include/SupabaseConfig.example.h` to the ignored `SupabaseConfig.h`, fill the local project URL/publishable key and set `RFID_DEVICE_KEY`. Use the same device key as the Edge Function secret. The `attendance-scan` Edge Function requires no changes and targets the single `is_active = true` event (`Foundation Day 2026 Grand Opening`). See `../WEB/backend/API.md` for backend setup.

## Security & publishing status

Student access is protected by Supabase Auth and per-student RLS (`auth.uid()` and `public.current_student_id()`). Anonymous access to student records, attendance, feedback, views, programs, events, and preference tables is revoked, and student immutable columns (`id`, `auth_user_id`, `student_no`, `rfid_uid`, `pin`, `created_at`) are guarded by database trigger. Demo account passwords in `demo_seed.sql` are public test values; replace or remove them before serving real student data.
