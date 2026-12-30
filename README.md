# SMCTI AMS

The repository has two top-level project folders:

- `APP/` — Flutter student portal app (Home, Events, Alerts, Profile, Student Information, Activity Card) and ESP32 RFID scanner firmware.
- `WEB/backend/` — Supabase schema, migrations, Edge Function, and API documentation.
- `WEB/admin/` — Next.js (React + TypeScript) admin console.

## Windows setup

Open PowerShell in the repository root. Install the tools for the folders you need, then run the corresponding setup command. The script preserves existing local settings.

| Folder | Install first | Setup command | Dependency files |
| --- | --- | --- | --- |
| `APP` | Flutter 3.47+ with Dart 3.14.3 or newer in the 3.x series, Android SDK and emulator or phone | `.\setup.ps1 App` | `pubspec.yaml`, `pubspec.lock` |
| `WEB/backend` | Node.js 22 with npm | `.\setup.ps1 Backend` | `package.json`, `package-lock.json` |
| `APP/RFID_Scanner` | PlatformIO Core (`pio` on PATH) | `.\setup.ps1 Scanner` | `platformio.ini` |

Use `.\setup.ps1 All` with all three toolchains installed. If PowerShell blocks scripts, run the individual commands below.

## Run the Flutter app

Always launch the app with `--dart-define-from-file=.env` (or select **SMCTI APP (with local .env)** in VS Code and press **F5**). Running plain `flutter run` omits the build-time Supabase values and opens the missing-configuration warning screen.

```powershell
cd APP
if (!(Test-Path .env)) { Copy-Item .env.example .env }
notepad .env
flutter pub get
flutter devices
flutter run --dart-define-from-file=.env
```

For APK builds, pass the same flag:

```powershell
flutter build apk --debug --dart-define-from-file=.env
```

Get the project URL and public publishable or anon key from your Supabase project dashboard. Fill in both JSON strings in `APP/.env` and save before launching. Flutter embeds these values in the compiled app. Keep server keys private. Run `flutter doctor` to check your Android setup, and see [`APP/README.md`](APP/README.md) for Supabase Auth migrations and demo student accounts.

## Run the RFID simulation

From the repository root, prepare the local header and build the firmware.

```powershell
cd APP/RFID_Scanner
if (!(Test-Path include/SupabaseConfig.h)) {
    Copy-Item include/SupabaseConfig.example.h include/SupabaseConfig.h
}
notepad include/SupabaseConfig.h
pio run
```

For cloud scans, enter the same project URL and public key as the app and the device key configured on the backend. For physical hardware, enter your Wi-Fi credentials and run `pio run -t upload` with the board connected.

Open `APP/RFID_Scanner` as a PlatformIO project in VS Code, run **PlatformIO: Build**, then **Wokwi: Start Simulator**. The `wokwi.toml` file points to the firmware produced by the build.

The Wokwi wiring and launch files (`diagram.json` and `wokwi.toml`) are local-only and are intentionally excluded from Git. The repository keeps the scanner firmware source for hardware builds; a fresh clone will need local Wokwi files to run this simulation.

To enable a Supabase scan request, copy `APP/RFID_Scanner/include/SupabaseConfig.example.h` to `SupabaseConfig.h`. Set its project URL, publishable key, and local `RFID_DEVICE_KEY`. Configure the matching `RFID_DEVICE_KEY` as a Supabase Edge Function secret before expecting cloud writes.

## Backend

From the repository root, run `cd WEB/backend` and `npm ci` to install the Supabase CLI. For a new project, follow the deployment commands in [API.md](WEB/backend/API.md), prefixing each `supabase` command with `npx`. Get the project reference from the dashboard and generate a private device key for `RFID_DEVICE_KEY`. Supabase manages the server credentials in the hosted function.

The server-side scan endpoint and migration are under `WEB/backend/supabase`. See [`WEB/backend/API.md`](WEB/backend/API.md) for the contract and deployment setup. Run [`WEB/backend/supabase/demo_seed.sql`](WEB/backend/supabase/demo_seed.sql) in Supabase SQL Editor to create the demo app schema, insert students/events, and query scan-to-attendance records. Until the function and migration are deployed to your Supabase project, simulation can test RFID reads and serial output but cannot create cloud scan rows.


