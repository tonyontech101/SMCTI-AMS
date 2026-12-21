# SMCTI Event Attendance App

Flutter app for students to view attendance and points and send event feedback. Android and iOS Flutter targets are included; the sign-in page adapts to phone and tablet widths.

## App layers

- `lib/frontend/` — screens and widgets.
- `lib/backend/models/` — app data objects.
- `lib/backend/services/student_portal_api.dart` — app API contract for login, attendance, events, and feedback.
- `lib/backend/services/app_api.dart` — one switch point for selecting the API implementation.
- `lib/backend/services/supabase_service.dart` — current Supabase implementation.
- `lib/backend/config/app_config.dart` — build-time public Supabase configuration.
- `RFID_Scanner/` — ESP32 PlatformIO/Wokwi project.

## Run on a phone or emulator

```powershell
Copy-Item .env.example .env
# Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in the JSON file .env
flutter pub get
flutter devices
flutter run --dart-define-from-file=.env
```

Git ignores `.env`; it is not committed. Build-time values are still inside the app binary and can be extracted. A publishable/anon key is designed to be public. Protect data using Supabase Auth and row-level security; never put a service role key in Flutter or device firmware.

## RFID simulation

Open `RFID_Scanner` as a PlatformIO project in VS Code. Build with PlatformIO, then select **Wokwi: Start Simulator**. The simulator reads the firmware/ELF paths in `RFID_Scanner/wokwi.toml`. Demo card UIDs are in `RFID_Scanner/src/StudentRegistry.cpp`.

`RFID_Scanner/diagram.json` and `RFID_Scanner/wokwi.toml` are local-only and ignored by Git. A fresh clone can build the firmware source, but needs those local Wokwi files to run the simulation.

For cloud scan writes, copy `RFID_Scanner/include/SupabaseConfig.example.h` to the ignored `SupabaseConfig.h`, fill the local project URL/publishable key and set `RFID_DEVICE_KEY`. Use the same device key as the Edge Function secret. See `../WEB/backend/API.md` for backend setup.

## Publishing status

The UI and source layout are ready for a public demo repository. The current last-name student login is legacy demo behavior and is not strong production authentication. Before a public live service, replace it with authenticated server-side login and review row-level security and device authorization.
