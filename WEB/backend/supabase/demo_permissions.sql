-- Demo-only API permissions for the three fictional seed accounts.
-- Run in Supabase SQL Editor after the core schema migration.
-- Do not use this policy with real student records.

grant usage on schema public to anon, authenticated;
grant select on public.programs, public.students, public.events, public.attendance
  to anon, authenticated;
grant select on public.student_attendance_summary, public.student_points_total
  to anon, authenticated;
grant insert on public.event_feedback to anon, authenticated;

alter table public.programs enable row level security;
alter table public.students enable row level security;
alter table public.events enable row level security;
alter table public.attendance enable row level security;
alter table public.event_feedback enable row level security;

drop policy if exists demo_programs_read on public.programs;
create policy demo_programs_read on public.programs
  for select to anon, authenticated using (true);

drop policy if exists demo_students_read on public.students;
create policy demo_students_read on public.students
  for select to anon, authenticated
  using (student_no in ('C240901', 'C230902', 'C220903'));

drop policy if exists active_events_read on public.events;
create policy active_events_read on public.events
  for select to anon, authenticated using (is_active = true);

drop policy if exists demo_attendance_read on public.attendance;
create policy demo_attendance_read on public.attendance
  for select to anon, authenticated
  using (student_id in (
    select id from public.students
    where student_no in ('C240901', 'C230902', 'C220903')
  ));

drop policy if exists demo_feedback_insert on public.event_feedback;
create policy demo_feedback_insert on public.event_feedback
  for insert to anon, authenticated
  with check (
    student_id in (
      select id from public.students
      where student_no in ('C240901', 'C230902', 'C220903')
    )
    and event_id in (select id from public.events where is_active = true)
  );
