# Architecture and team workflow

```text
Flutter APP ─┐
             ├── Supabase Auth + Edge Function API ── Postgres (RLS)
WEB admin ───┤
             │
ESP32 RFID ──┘
```

## Folder map

```text
SMCTI-AMS/
├── APP/                         Flutter app and RFID firmware
│   ├── lib/
│   │   ├── frontend/            screens and UI widgets
│   │   ├── backend/
│   │   │   ├── config/          runtime configuration
│   │   │   ├── models/          app-facing data models
│   │   │   └── services/        Supabase/API adapter; no widgets
│   │   ├── app.dart             app shell, theme, route entry
│   │   └── main.dart            bootstrap and config validation
│   └── RFID_Scanner/            ESP32 firmware / PlatformIO
└── WEB/                         browser admin and shared backend
    ├── admin/                   Next.js + React + TypeScript admin console
    ├── backend/
    │   ├── API.md               shared client/device contract
    │   └── supabase/
    │       ├── functions/       server-side endpoints and rules
    │       └── migrations/      schema and RLS history
    └── ARCHITECTURE.md          architecture and team workflow
```

## Should we create an API?

Yes. A documented API gives the Flutter, web, and firmware contributors a stable agreement while they build separately. Start with the scanner write endpoint as a Supabase Edge Function; Supabase already supplies Postgres and Auth, so this avoids maintaining a separate server framework at the start. The current Flutter service layer is the adapter boundary; migrate individual operations to the documented API contract as those endpoints are implemented. The scanner should never receive a service role key.

## Parallel work

1. Agree on endpoint payloads, response codes, and auth in `WEB/backend/API.md`.
2. Backend work implements the contract and database migrations.
3. App and web work use a small adapter/service layer and mocked responses until the endpoint is ready.
4. Firmware work handles RFID, device identity, and network retries, using the same request contract.
5. Keep database schema changes in migrations and coordinate contract changes before merging.

### Flutter layer rules

- `APP/lib/frontend/` may call app services, but should not build raw database queries.
- `APP/lib/backend/models/` defines data used by the app, not widget state.
- `APP/lib/backend/services/` owns network and Supabase calls and translates transport errors into app-level results.
- `APP/lib/backend/config/` reads build-time settings. Never commit local `env.json`.

### Backend layer rules

- `WEB/backend/supabase/functions/` validates input, authenticates callers, enforces roles/device identity, and applies business rules.
- `WEB/backend/supabase/migrations/` contains schema and row-level security history.
- Return only data each client needs; scanner responses should not expose student details.
