-- Demo-only data for the current app login and RFID simulator.
-- The PINs are public test values, not production credentials.
-- The scanner maps these simulated UIDs to the students below.

insert into public.students (student_no, full_name, pin, rfid_uid)
values
  ('C240901', 'Alex',  'ALEX',  '01020304'), -- Green card
  ('C230902', 'James', 'JAMES', '11223344'), -- Red card
  ('C220903', 'Cole',  'COLE',  '55667788')  -- Yellow card
on conflict (student_no) do update set
  full_name = excluded.full_name,
  pin = excluded.pin,
  rfid_uid = excluded.rfid_uid;

-- Make Nutrition Month the active event for this demo scan session.
update public.events set is_active = false where is_active = true;
insert into public.events (title, event_type, points, event_date, location, is_active)
select 'Nutrition Month', 'Nutrition Month', 5, now(), 'SMCTI Campus', true
where not exists (
  select 1
  from public.events
  where title = 'Nutrition Month'
    and event_date::date = current_date
);
update public.events
set is_active = true
where title = 'Nutrition Month'
  and event_date::date = current_date;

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
