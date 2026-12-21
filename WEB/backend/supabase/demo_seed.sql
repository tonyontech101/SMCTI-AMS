-- Demo-only data for the current app login and RFID simulator.
-- Run after the schema migration. These PINs are public test values,
-- not production credentials.

insert into public.students (student_no, full_name, pin, rfid_uid)
values
  ('C240901', 'Alex',  'ALEX',  '11223344'),
  ('C230902', 'James', 'JAMES', 'AABBCCDD'),
  ('C220903', 'Cole',  'COLE',  '55667788')
on conflict (student_no) do update set
  full_name = excluded.full_name,
  pin = excluded.pin,
  rfid_uid = excluded.rfid_uid;

-- Keep this demo as the single active event because the scanner API records
-- scans against the latest active event.
update public.events set is_active = false where is_active = true;

insert into public.events (title, event_type, points, event_date, location, is_active)
select 'Nutrition Month', 'Nutrition Month', 1, now(), 'Wokwi Simulation', true
where not exists (
  select 1
  from public.events
  where title = 'Nutrition Month'
    and event_date::date = current_date
);

update public.events
set is_active = true
where title = 'Nutrition Month' and event_date::date = current_date;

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


