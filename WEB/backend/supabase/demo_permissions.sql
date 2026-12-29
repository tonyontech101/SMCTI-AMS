-- Authenticated per-student RLS permissions aligned with
-- migrations/20261229000100_full_supabase_portal.sql.
-- Run in Supabase SQL Editor after all migrations (20261221000100,
-- 20261226000100, 20261229000100). Safe to re-run; never grants anon access
-- to student records or PINs.

create or replace function public.current_student_id()
returns integer
language sql
stable
security definer
set search_path = public, auth
as $$
  select id from public.students where auth_user_id = auth.uid() limit 1;
$$;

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

-- Drop legacy anon demo policies if present.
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
