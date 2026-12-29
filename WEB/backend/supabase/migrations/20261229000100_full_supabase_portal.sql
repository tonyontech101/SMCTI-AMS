-- Full Supabase Auth + Student Portal schema migration.
-- Idempotent: safe to run multiple times in Supabase SQL Editor.
-- Preserves attendance-scan Edge Function & RFID scanner compatibility.

create extension if not exists pgcrypto;

-- 1. Extend existing core tables (all new columns nullable or defaulted).
alter table public.programs
  add column if not exists program_head text;

alter table public.students
  add column if not exists auth_user_id uuid unique references auth.users(id) on delete set null,
  add column if not exists year_level text,
  add column if not exists semester text,
  add column if not exists school_year text,
  add column if not exists religion text;

alter table public.students
  alter column pin drop not null;

alter table public.events
  add column if not exists is_published boolean not null default true,
  add column if not exists end_time timestamptz,
  add column if not exists tap_in_start timestamptz,
  add column if not exists tap_in_cutoff timestamptz,
  add column if not exists tap_out_start timestamptz,
  add column if not exists tap_out_end timestamptz,
  add column if not exists is_required boolean not null default false,
  add column if not exists attire text,
  add column if not exists organizer text;

alter table public.attendance
  add column if not exists checked_out_at timestamptz,
  add column if not exists attendance_role text,
  add column if not exists signature text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'attendance_role_valid'
      and conrelid = 'public.attendance'::regclass
  ) then
    alter table public.attendance
      add constraint attendance_role_valid
      check (attendance_role is null or attendance_role in ('participant', 'audience'));
  end if;
end
$$;

-- Allow BSIT (and uppercase program codes) in announcements while preserving
-- existing admin console audience values.
do $$
begin
  if to_regclass('public.announcements') is not null then
    alter table public.announcements
      drop constraint if exists announcements_audience_check;
    alter table public.announcements
      add constraint announcements_audience_check
      check (audience in (
        'all',
        'BSIT', 'BSTM', 'BSEd', 'BSED', 'BSN', 'BSPsych', 'BSPSYCH',
        'BSHM', 'BSCrim', 'BSCRIM', 'BSCS', 'BSCE', 'BSBA'
      ));
  end if;
end
$$;

-- 2. Recreate student_attendance_summary view with full Activity Card columns.
-- Drop first because adding/reordering columns fails with create or replace view.
drop view if exists public.student_attendance_summary;
create view public.student_attendance_summary
with (security_invoker = true) as
select
  attendance.student_id,
  attendance.event_id,
  events.title as event_title,
  events.event_type,
  attendance.attended_at,
  attendance.checked_out_at,
  attendance.status,
  attendance.attendance_role,
  attendance.signature,
  events.points
from public.attendance
join public.events on events.id = attendance.event_id;

-- 3. New normalized per-student tables.
create table if not exists public.student_alert_settings (
  student_id integer primary key references public.students(id) on delete cascade,
  allow_alerts boolean not null default true,
  reminder_leads text[] not null default array['1_day', '1_hour']
    check (reminder_leads <@ array['1_day', '3_hours', '1_hour', '15_minutes']),
  required_events boolean not null default true,
  tap_receipts boolean not null default true,
  school_memos boolean not null default true,
  quiet_hours boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.event_registrations (
  student_id integer not null references public.students(id) on delete cascade,
  event_id integer not null references public.events(id) on delete cascade,
  registered_at timestamptz not null default now(),
  primary key (student_id, event_id)
);

create table if not exists public.event_reminders (
  student_id integer not null references public.students(id) on delete cascade,
  event_id integer not null references public.events(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (student_id, event_id)
);

create table if not exists public.student_alert_reads (
  student_id integer not null references public.students(id) on delete cascade,
  alert_key text not null check (char_length(btrim(alert_key)) between 1 and 200),
  read_at timestamptz not null default now(),
  primary key (student_id, alert_key)
);

create index if not exists event_registrations_event_idx
  on public.event_registrations (event_id);
create index if not exists event_reminders_event_idx
  on public.event_reminders (event_id);

-- 4. Auth helper & immutable-column guard for student self-updates.
create or replace function public.current_student_id()
returns integer
language sql
stable
security definer
set search_path = public, auth
as $$
  select id from public.students where auth_user_id = auth.uid() limit 1;
$$;

create or replace function public.protect_student_immutable_fields()
returns trigger
language plpgsql
set search_path = public, auth
as $$
begin
  if auth.role() = 'authenticated' then
    if new.id is distinct from old.id
       or new.auth_user_id is distinct from old.auth_user_id
       or new.student_no is distinct from old.student_no
       or new.rfid_uid is distinct from old.rfid_uid
       or new.pin is distinct from old.pin
       or new.created_at is distinct from old.created_at then
      raise exception 'Immutable student fields cannot be modified by students.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_student_immutable_fields on public.students;
create trigger trg_protect_student_immutable_fields
  before update on public.students
  for each row execute function public.protect_student_immutable_fields();

-- 5. Strict Supabase Auth RLS (revoke anon access to student/core tables & views).
-- Keeps public.announcements policies intact (due-only anon/auth read + admin send).
revoke all on public.programs, public.students, public.events, public.attendance,
  public.event_feedback, public.student_attendance_summary,
  public.student_points_total, public.student_alert_settings,
  public.event_registrations, public.event_reminders, public.student_alert_reads
  from anon, authenticated;
revoke all on function public.current_student_id() from public, anon;

grant usage on schema public to authenticated;
grant select on public.programs, public.events, public.attendance,
  public.student_attendance_summary, public.student_points_total
  to authenticated;
grant select, update on public.students to authenticated;
grant select, insert on public.event_feedback to authenticated;
grant select, insert, update on public.student_alert_settings to authenticated;
grant select, insert, delete on public.event_registrations,
  public.event_reminders, public.student_alert_reads
  to authenticated;
grant execute on function public.current_student_id() to authenticated;

alter table public.programs enable row level security;
alter table public.students enable row level security;
alter table public.events enable row level security;
alter table public.attendance enable row level security;
alter table public.event_feedback enable row level security;
alter table public.student_alert_settings enable row level security;
alter table public.event_registrations enable row level security;
alter table public.event_reminders enable row level security;
alter table public.student_alert_reads enable row level security;

-- Drop legacy anon demo policies.
drop policy if exists demo_programs_read on public.programs;
drop policy if exists demo_students_read on public.students;
drop policy if exists active_events_read on public.events;
drop policy if exists demo_attendance_read on public.attendance;
drop policy if exists demo_feedback_insert on public.event_feedback;

-- Authenticated per-student policies.
drop policy if exists auth_programs_read on public.programs;
create policy auth_programs_read on public.programs
  for select to authenticated using (true);

drop policy if exists auth_students_read_own on public.students;
create policy auth_students_read_own on public.students
  for select to authenticated using (auth_user_id = auth.uid());

drop policy if exists auth_students_update_own on public.students;
create policy auth_students_update_own on public.students
  for update to authenticated
  using (auth_user_id = auth.uid())
  with check (auth_user_id = auth.uid());

drop policy if exists auth_events_read_published on public.events;
create policy auth_events_read_published on public.events
  for select to authenticated using (is_published = true or is_active = true);

drop policy if exists auth_attendance_read_own on public.attendance;
create policy auth_attendance_read_own on public.attendance
  for select to authenticated using (student_id = public.current_student_id());

drop policy if exists auth_feedback_read_own on public.event_feedback;
create policy auth_feedback_read_own on public.event_feedback
  for select to authenticated using (student_id = public.current_student_id());

drop policy if exists auth_feedback_insert_own on public.event_feedback;
create policy auth_feedback_insert_own on public.event_feedback
  for insert to authenticated
  with check (
    student_id = public.current_student_id()
    and event_id in (select id from public.events where is_published = true or is_active = true)
  );

drop policy if exists auth_alert_settings_own on public.student_alert_settings;
create policy auth_alert_settings_own on public.student_alert_settings
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_event_registrations_own on public.event_registrations;
create policy auth_event_registrations_own on public.event_registrations
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_event_reminders_own on public.event_reminders;
create policy auth_event_reminders_own on public.event_reminders
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());

drop policy if exists auth_alert_reads_own on public.student_alert_reads;
create policy auth_alert_reads_own on public.student_alert_reads
  for all to authenticated
  using (student_id = public.current_student_id())
  with check (student_id = public.current_student_id());
