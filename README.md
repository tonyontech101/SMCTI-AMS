# SMCTI AMS

The repository has two top-level project folders:

- `APP/` — Flutter student app and ESP32 RFID scanner firmware.
- `WEB/backend/` — Supabase schema, Edge Function, and API documentation. `WEB/admin/` is the Next.js (React + TypeScript) admin console (intro and sign-in screen so far).

## Run the Flutter app

```powershell
cd APP
Copy-Item .env.example .env
# Add SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to .env
flutter pub get
flutter devices
flutter run --dart-define-from-file=.env
```

The `.env` file is JSON because Flutter reads it with `--dart-define-from-file`. Git ignores `.env`. These values are still included in the compiled app; only use a public Supabase publishable/anon key, never a service role or secret key.

## Run the RFID simulation

Open `APP/RFID_Scanner` as a PlatformIO project in VS Code, run **PlatformIO: Build**, then **Wokwi: Start Simulator**. The `wokwi.toml` file points to the firmware produced by the build.

The Wokwi wiring and launch files (`diagram.json` and `wokwi.toml`) are local-only and are intentionally excluded from Git. The repository keeps the scanner firmware source for hardware builds; a fresh clone will need local Wokwi files to run this simulation.

To enable a Supabase scan request, copy `APP/RFID_Scanner/include/SupabaseConfig.example.h` to `SupabaseConfig.h`. Set its project URL, publishable key, and local `RFID_DEVICE_KEY`. Configure the matching `RFID_DEVICE_KEY` as a Supabase Edge Function secret before expecting cloud writes.

## Backend

The server-side scan endpoint and migration are under `WEB/backend/supabase`. See [`WEB/backend/API.md`](WEB/backend/API.md) for the contract and deployment setup. Run [`WEB/backend/supabase/demo_seed.sql`](WEB/backend/supabase/demo_seed.sql) in Supabase SQL Editor to create the demo app schema, insert students/events, and query scan-to-attendance records. Until the function and migration are deployed to your Supabase project, simulation can test RFID reads and serial output but cannot create cloud scan rows.


