-- Canonical idempotent demo seed script for SMCTI Student Portal & RFID simulator.
-- Run in Supabase SQL Editor AFTER all migrations in order:
--   1. supabase/migrations/20261221000100_rfid_scan_events.sql
--   2. supabase/migrations/20261226000100_announcements.sql
--   3. supabase/migrations/20261229000100_full_supabase_portal.sql
-- Safe to re-run repeatedly. Demo passwords below are public test values,
-- never production credentials.

-- 1. Programs
insert into public.programs (code, name, program_head)
values
  ('BSIT',    'Bachelor of Science in Information Technology',  'Engr. Roberto Santos'),
  ('BSCS',    'Bachelor of Science in Computer Science',        'Prof. Clarissa Mendoza'),
  ('BSN',     'Bachelor of Science in Nursing',                 'Dr. Marites Villanueva'),
  ('BSBA',    'Bachelor of Science in Business Administration', 'Prof. Elena Ramos'),
  ('BSED',    'Bachelor of Secondary Education',                'Dr. Lourdes Pascual'),
  ('BSHM',    'Bachelor of Science in Hospitality Management',  'Prof. Marco Bautista'),
  ('BSTM',    'Bachelor of Science in Tourism Management',      'Prof. Teresa Aquino'),
  ('BSCRIM',  'Bachelor of Science in Criminology',             'Dr. Victor Reyes'),
  ('BSPSYCH', 'Bachelor of Science in Psychology',              'Dr. Hannah Soriano'),
  ('BSCE',    'Bachelor of Science in Civil Engineering',       'Engr. Mateo Salazar')
on conflict (code) do update set
  name = excluded.name,
  program_head = excluded.program_head;

-- 2. Demo Supabase Auth users (auth.users + auth.identities) linked to public.students.
-- Maps School ID -> <lowercased-id>@student.smcti.local for signInWithPassword:
--   C240901 / ALEX2026
--   C230902 / JAMES2026
--   C220903 / COLE2026
do $$
declare
  rec record;
  v_user_id uuid;
  v_program_id integer;
begin
  -- Support pgcrypto installed in either public or Supabase's extensions schema.
  perform set_config('search_path', 'public, extensions, auth', true);

  -- Clear demo RFID UIDs atomically before reassigning so migrating from the
  -- legacy WEB/backend/demo_seed.sql mapping never hits students_rfid_uid_key.
  update public.students
  set rfid_uid = null
  where student_no in ('C240901', 'C230902', 'C220903');

  for rec in
    select *
    from (values
      ('c240901@student.smcti.local', 'ALEX2026',  'C240901', 'Alex M. Dela Cruz',   'BSIT', '3rd Year', '1st Semester', '2026–2027', 'Roman Catholic',        '11223344'),
      ('c230902@student.smcti.local', 'JAMES2026', 'C230902', 'James R. Villanueva', 'BSCS', '2nd Year', '1st Semester', '2026–2027', 'Roman Catholic',        'AABBCCDD'),
      ('c220903@student.smcti.local', 'COLE2026',  'C220903', 'Cole T. Navarro',     'BSN',  '4th Year', '1st Semester', '2026–2027', 'Evangelical Christian', '55667788')
    ) as seed(email, password, student_no, full_name, program_code, year_level, semester, school_year, religion, rfid_uid)
  loop
    select id into v_user_id
    from auth.users
    where lower(email) = lower(rec.email)
    limit 1;

    if v_user_id is null then
      v_user_id := gen_random_uuid();
      insert into auth.users (
        instance_id,
        id,
        aud,
        role,
        email,
        encrypted_password,
        email_confirmed_at,
        raw_app_meta_data,
        raw_user_meta_data,
        confirmation_token,
        recovery_token,
        email_change_token_new,
        email_change,
        created_at,
        updated_at
      )
      values (
        '00000000-0000-0000-0000-000000000000'::uuid,
        v_user_id,
        'authenticated',
        'authenticated',
        rec.email,
        crypt(rec.password, gen_salt('bf')),
        now(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        '{}'::jsonb,
        '',
        '',
        '',
        '',
        now(),
        now()
      );
    else
      update auth.users
      set
        aud = 'authenticated',
        role = 'authenticated',
        encrypted_password = crypt(rec.password, gen_salt('bf')),
        email_confirmed_at = coalesce(email_confirmed_at, now()),
        raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
        raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb),
        confirmation_token = coalesce(confirmation_token, ''),
        recovery_token = coalesce(recovery_token, ''),
        email_change_token_new = coalesce(email_change_token_new, ''),
        email_change = coalesce(email_change, ''),
        updated_at = now()
      where id = v_user_id;
    end if;

    if exists (
      select 1 from auth.identities
      where provider = 'email'
        and (provider_id = v_user_id::text or user_id = v_user_id)
    ) then
      update auth.identities
      set
        provider_id = v_user_id::text,
        identity_data = jsonb_build_object(
          'sub', v_user_id::text,
          'email', rec.email,
          'email_verified', true,
          'phone_verified', false
        ),
        updated_at = now()
      where provider = 'email'
        and (provider_id = v_user_id::text or user_id = v_user_id);
    else
      insert into auth.identities (
        id,
        user_id,
        identity_data,
        provider,
        provider_id,
        last_sign_in_at,
        created_at,
        updated_at
      )
      values (
        gen_random_uuid(),
        v_user_id,
        jsonb_build_object(
          'sub', v_user_id::text,
          'email', rec.email,
          'email_verified', true,
          'phone_verified', false
        ),
        'email',
        v_user_id::text,
        now(),
        now(),
        now()
      );
    end if;

    select id into v_program_id
    from public.programs
    where code = rec.program_code
    limit 1;

    insert into public.students (
      auth_user_id,
      student_no,
      full_name,
      program_id,
      year_level,
      semester,
      school_year,
      religion,
      rfid_uid,
      pin
    )
    values (
      v_user_id,
      rec.student_no,
      rec.full_name,
      v_program_id,
      rec.year_level,
      rec.semester,
      rec.school_year,
      rec.religion,
      rec.rfid_uid,
      null
    )
    on conflict (student_no) do update set
      auth_user_id = excluded.auth_user_id,
      full_name = excluded.full_name,
      program_id = excluded.program_id,
      year_level = excluded.year_level,
      semester = excluded.semester,
      school_year = excluded.school_year,
      religion = excluded.religion,
      rfid_uid = excluded.rfid_uid,
      pin = null;
  end loop;
end
$$;

-- 3. Events (anchored to Asia/Manila campus date).
-- Keep ONLY today's live check-in event with is_active = true so the untouched
-- attendance-scan Edge Function always targets Foundation Day 2026 Grand Opening.
do $$
declare
  v_today date := (now() at time zone 'Asia/Manila')::date;
  rec record;
  v_event_id integer;
begin
  update public.events set is_active = false where is_active = true;

  for rec in
    select *
    from (values
      -- 1 live active event for today
      ('Foundation Day 2026 Grand Opening', 'Institutional', 10,   0, '08:00', '12:00', '07:30', '08:00', '11:30', '12:00', 'SMCT Gymnasium, Gate 2', true,  true, true,  'Official SMCT uniform',                    'Office of Student Affairs'),
      -- 9 upcoming published events
      ('Marian Thanksgiving Mass',          'Institutional', 10,   1, '07:30', '09:30', '07:00', '07:30', '09:15', '09:45', 'St. Mary''s Chapel',     false, true, true,  'Official SMCT uniform',                    'Campus Ministry Office'),
      ('Career Fair 2026',                  'Academic',       5,   3, '09:00', '16:00', '08:30', '09:15', '15:30', '16:15', 'Covered Court',          false, true, false, 'Smart casual or school uniform',           'Guidance & Placement Office'),
      ('Basketball Finals',                 'Sports',         5,   4, '15:00', '17:30', '14:30', '15:15', '17:15', '17:45', 'Gym Court A',            false, true, false, 'Department shirt or PE attire',            'Sports & Athletics Office'),
      ('Research Colloquium',               'Academic',       8,   5, '13:00', '16:30', '12:30', '13:15', '16:15', '16:45', 'AVR Hall',               false, true, false, 'Official SMCT uniform',                    'Research & Development Office'),
      ('Women''s Volleyball Semifinals',    'Sports',         5,   7, '14:00', '16:30', '13:30', '14:15', '16:15', '16:45', 'Gym Court B',            false, true, false, 'Department shirt or PE attire',            'Sports & Athletics Office'),
      ('Student Leaders General Assembly',  'Institutional', 10,  10, '10:00', '12:00', '09:30', '10:00', '11:45', '12:15', 'Main Auditorium',        false, true, true,  'Official SMCT uniform',                    'Supreme Student Council'),
      ('AI & Computing Symposium',          'Academic',       8,  22, '09:30', '12:00', '09:00', '09:45', '11:45', '12:15', 'IT Innovation Lab',      false, true, false, 'Official SMCT uniform',                    'College of Computing Studies'),
      ('Intramurals Opening Parade',        'Sports',        10,  28, '07:00', '11:00', '06:30', '07:00', '10:30', '11:15', 'Campus Oval',            false, true, true,  'Department intramurals shirt',             'Office of Student Affairs'),
      ('Community Outreach Day',            'Institutional', 10,  35, '08:00', '14:00', '07:30', '08:00', '13:30', '14:15', 'Tagum Civic Plaza',      false, true, false, 'NSTP / Outreach shirt',                    'Community Extension Office'),
      -- 3 completed past events
      ('Nutrition Month',                   'Institutional',  5, -14, '08:00', '11:30', '07:30', '08:00', '11:15', '11:45', 'SMCTI Campus',           false, true, true,  'Official SMCT uniform',                    'Office of Student Affairs'),
      ('Buwan ng Wika',                     'Institutional',  5, -35, '09:00', '12:00', '08:30', '09:00', '11:45', '12:15', 'SMCT Gymnasium',         false, true, true,  'Filipiniana / Barong or school uniform',   'College of Arts and Sciences'),
      ('Student Assembly',                  'Institutional',  5, -60, '13:00', '15:30', '12:30', '13:00', '15:15', '15:45', 'Main Auditorium',        false, true, true,  'Official SMCT uniform',                    'Office of Student Affairs')
    ) as seed(
      title, event_type, points, day_offset,
      start_t, end_t, tap_in_s, tap_in_c, tap_out_s, tap_out_e,
      location, is_active, is_published, is_required, attire, organizer
    )
  loop
    select id into v_event_id
    from public.events
    where title = rec.title
    order by id desc
    limit 1;

    if v_event_id is null then
      insert into public.events (
        title, event_type, points,
        event_date, end_time, tap_in_start, tap_in_cutoff, tap_out_start, tap_out_end,
        location, is_active, is_published, is_required, attire, organizer
      )
      values (
        rec.title,
        rec.event_type,
        rec.points,
        ((v_today + rec.day_offset) + rec.start_t::time) at time zone 'Asia/Manila',
        ((v_today + rec.day_offset) + rec.end_t::time) at time zone 'Asia/Manila',
        ((v_today + rec.day_offset) + rec.tap_in_s::time) at time zone 'Asia/Manila',
        ((v_today + rec.day_offset) + rec.tap_in_c::time) at time zone 'Asia/Manila',
        ((v_today + rec.day_offset) + rec.tap_out_s::time) at time zone 'Asia/Manila',
        ((v_today + rec.day_offset) + rec.tap_out_e::time) at time zone 'Asia/Manila',
        rec.location,
        rec.is_active,
        rec.is_published,
        rec.is_required,
        rec.attire,
        rec.organizer
      );
    else
      update public.events
      set
        event_type = rec.event_type,
        points = rec.points,
        event_date = ((v_today + rec.day_offset) + rec.start_t::time) at time zone 'Asia/Manila',
        end_time = ((v_today + rec.day_offset) + rec.end_t::time) at time zone 'Asia/Manila',
        tap_in_start = ((v_today + rec.day_offset) + rec.tap_in_s::time) at time zone 'Asia/Manila',
        tap_in_cutoff = ((v_today + rec.day_offset) + rec.tap_in_c::time) at time zone 'Asia/Manila',
        tap_out_start = ((v_today + rec.day_offset) + rec.tap_out_s::time) at time zone 'Asia/Manila',
        tap_out_end = ((v_today + rec.day_offset) + rec.tap_out_e::time) at time zone 'Asia/Manila',
        location = rec.location,
        is_active = rec.is_active,
        is_published = rec.is_published,
        is_required = rec.is_required,
        attire = rec.attire,
        organizer = rec.organizer
      where id = v_event_id;
    end if;
  end loop;
end
$$;

-- 4. Attendance records (Alex, James, Cole across today + 3 completed events).
-- Today's Foundation Day Opening leaves checked_out_at null (live tap-in, awaiting tap-out).
do $$
declare
  v_today date := (now() at time zone 'Asia/Manila')::date;
  rec record;
  v_student_id integer;
  v_event_id integer;
  v_card_uid text;
begin
  for rec in
    select *
    from (values
      -- Alex (C240901)
      ('C240901', 'Foundation Day 2026 Grand Opening',   0, '07:42', null,    'present', 'participant'),
      ('C240901', 'Nutrition Month',                   -14, '07:48', '11:24', 'present', 'participant'),
      ('C240901', 'Buwan ng Wika',                     -35, '09:12', '11:56', 'late',    'audience'),
      ('C240901', 'Student Assembly',                  -60, '12:51', '15:22', 'present', 'audience'),
      -- James (C230902)
      ('C230902', 'Foundation Day 2026 Grand Opening',   0, '07:38', null,    'present', 'audience'),
      ('C230902', 'Nutrition Month',                   -14, '07:52', '11:28', 'present', 'audience'),
      ('C230902', 'Buwan ng Wika',                     -35, '09:18', '11:58', 'late',    'participant'),
      ('C230902', 'Student Assembly',                  -60, '12:46', '15:25', 'present', 'participant'),
      -- Cole (C220903)
      ('C220903', 'Foundation Day 2026 Grand Opening',   0, '07:55', null,    'present', 'participant'),
      ('C220903', 'Nutrition Month',                   -14, '07:44', '11:30', 'present', 'participant'),
      ('C220903', 'Buwan ng Wika',                     -35, '09:07', '12:01', 'late',    'audience'),
      ('C220903', 'Student Assembly',                  -60, '12:40', '15:20', 'present', 'audience')
    ) as seed(student_no, event_title, day_offset, in_t, out_t, status, attendance_role)
  loop
    select id, rfid_uid into v_student_id, v_card_uid
    from public.students
    where student_no = rec.student_no
    limit 1;

    select id into v_event_id
    from public.events
    where title = rec.event_title
    order by id desc
    limit 1;

    if v_student_id is not null and v_event_id is not null then
      insert into public.attendance (
        student_id,
        event_id,
        attended_at,
        checked_out_at,
        status,
        attendance_role,
        signature,
        device_id,
        card_uid
      )
      values (
        v_student_id,
        v_event_id,
        ((v_today + rec.day_offset) + rec.in_t::time) at time zone 'Asia/Manila',
        case
          when rec.out_t is null then null
          else ((v_today + rec.day_offset) + rec.out_t::time) at time zone 'Asia/Manila'
        end,
        rec.status,
        rec.attendance_role,
        'OSAS Verified',
        'ESP32-RFID-SCANNER-01',
        v_card_uid
      )
      on conflict (student_id, event_id) do update set
        attended_at = excluded.attended_at,
        checked_out_at = excluded.checked_out_at,
        status = excluded.status,
        attendance_role = excluded.attendance_role,
        signature = excluded.signature,
        device_id = excluded.device_id,
        card_uid = excluded.card_uid;
    end if;
  end loop;
end
$$;

-- 5. Announcements (guarded in case announcements migration has not run).
do $$
begin
  if to_regclass('public.announcements') is not null then
    insert into public.announcements (
      type, title, message, event_title, audience, platforms, publish_at
    )
    select
      v.type,
      v.title,
      v.message,
      v.event_title,
      v.audience,
      v.platforms,
      v.publish_at
    from (values
      (
        'change',
        'Gate 2 entrance opens early',
        'Please enter through Gate 2 starting at 7:30 AM for Foundation Day 2026 Grand Opening RFID check-in.',
        'Foundation Day 2026 Grand Opening',
        'all',
        array['android', 'ios'],
        now() - interval '2 hours'
      ),
      (
        'reminder',
        'Bring your SMCTI ID tomorrow',
        'Marian Thanksgiving Mass starts at 7:30 AM at St. Mary''s Chapel. Attendance is required; tap in before 7:30 AM.',
        'Marian Thanksgiving Mass',
        'all',
        array['android', 'ios'],
        now() - interval '90 minutes'
      ),
      (
        'tapout',
        'Tap out before leaving the gym',
        'Remember to tap out between 11:30 AM and 12:00 PM at Gate 2 to complete your Foundation Day attendance record.',
        'Foundation Day 2026 Grand Opening',
        'all',
        array['android', 'ios'],
        now() - interval '30 minutes'
      ),
      (
        'change',
        'BSIT room update for colloquium',
        'Research Colloquium seating for BSIT delegates has moved to the front section of AVR Hall. Arrive by 12:45 PM.',
        'Research Colloquium',
        'BSIT',
        array['android', 'ios'],
        now() - interval '10 minutes'
      )
    ) as v(type, title, message, event_title, audience, platforms, publish_at)
    where not exists (
      select 1
      from public.announcements as existing
      where existing.type = v.type
        and existing.title = v.title
        and coalesce(existing.event_title, '') = coalesce(v.event_title, '')
        and existing.audience = v.audience
    );
  end if;
end
$$;

-- 6. Default per-student alert settings, event reminders, and event registrations.
-- Uses do nothing on conflict so re-running preserves student edits.
insert into public.student_alert_settings (
  student_id, allow_alerts, reminder_leads, required_events,
  tap_receipts, school_memos, quiet_hours
)
select
  students.id,
  true,
  array['1_day', '1_hour'],
  true,
  true,
  true,
  false
from public.students
where students.student_no in ('C240901', 'C230902', 'C220903')
on conflict (student_id) do nothing;

insert into public.event_reminders (student_id, event_id)
select students.id, events.id
from (values
  ('C240901', 'Career Fair 2026'),
  ('C240901', 'Marian Thanksgiving Mass'),
  ('C230902', 'Career Fair 2026'),
  ('C220903', 'Career Fair 2026')
) as pair(student_no, event_title)
join public.students on students.student_no = pair.student_no
join (
  select distinct on (title) id, title
  from public.events
  order by title, id desc
) as events on events.title = pair.event_title
on conflict (student_id, event_id) do nothing;

insert into public.event_registrations (student_id, event_id)
select students.id, events.id
from (values
  ('C240901', 'Foundation Day 2026 Grand Opening'),
  ('C240901', 'AI & Computing Symposium'),
  ('C230902', 'Foundation Day 2026 Grand Opening'),
  ('C220903', 'Foundation Day 2026 Grand Opening')
) as pair(student_no, event_title)
join public.students on students.student_no = pair.student_no
join (
  select distinct on (title) id, title
  from public.events
  order by title, id desc
) as events on events.title = pair.event_title
on conflict (student_id, event_id) do nothing;

-- Paste this select into SQL Editor after scanning in Wokwi.
select
  scan.id as scan_id,
  scan.status as scan_status,
  scan.card_uid,
  student.student_no,
  student.full_name,
  ev.title as event_title,
  scan.attendance_id,
  scan.device_id,
  scan.scanned_at,
  scan.received_at
from public.rfid_scan_events as scan
left join public.students as student on student.id = scan.student_id
left join public.events as ev on ev.id = scan.event_id
order by scan.received_at desc
limit 100;
