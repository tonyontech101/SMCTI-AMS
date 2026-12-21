# Supabase backend

- `API.md` documents the shared client/device API and deployment steps.
- `supabase/functions/attendance-scan/` receives authenticated device scan events.
- `supabase/migrations/` creates the private scan event table and enables Realtime publication.
- `supabase/config.toml` disables JWT verification for this one function because it authenticates devices with `x-device-key` in function code.

The function requires the hosted Supabase server key from its runtime environment and `RFID_DEVICE_KEY` configured as a function secret. No server key belongs in the mobile app, firmware, or Git.
