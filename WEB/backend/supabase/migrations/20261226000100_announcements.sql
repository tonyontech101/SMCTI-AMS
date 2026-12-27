-- Announcements written by the web console and read by the student app. Safe to run again.
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('change', 'reminder', 'tapout')),
  title text not null check (char_length(btrim(title)) between 1 and 80),
  message text not null check (char_length(btrim(message)) between 1 and 300),
  event_title text check (char_length(event_title) <= 80), -- web events are not in the database yet
  audience text not null default 'all' check (audience in ('all', 'BSTM', 'BSEd', 'BSN', 'BSPsych', 'BSHM', 'BSCrim', 'BSCS', 'BSCE', 'BSBA')),
  platforms text[] not null check (cardinality(platforms) > 0 and platforms <@ array['android', 'ios']),
  publish_at timestamptz not null default now(), -- later than now = scheduled
  created_at timestamptz not null default now()
);
create index if not exists announcements_publish_at on public.announcements (publish_at desc);

alter table public.announcements enable row level security;
revoke all on public.announcements from anon, authenticated;
grant select on public.announcements to anon, authenticated;
grant insert on public.announcements to authenticated;

-- The publishable key ships inside the app, so everyone holding it may only read what is due.
drop policy if exists announcements_read_due on public.announcements;
create policy announcements_read_due on public.announcements
  for select to anon, authenticated using (publish_at <= now());

-- app_metadata can only be set on the server; user_metadata could be edited by the user.
drop policy if exists announcements_admin_read on public.announcements;
create policy announcements_admin_read on public.announcements
  for select to authenticated using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
drop policy if exists announcements_admin_send on public.announcements;
create policy announcements_admin_send on public.announcements
  for insert to authenticated with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');
