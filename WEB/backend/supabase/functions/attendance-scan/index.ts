import { corsHeaders } from "../_shared/cors.ts";

const uidPattern = /^[0-9A-F]{8,20}$/;
const devicePattern = /^[A-Za-z0-9._-]{1,80}$/;

function jsonResponse(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function getSecretKey(): { key: string; isLegacyJwt: boolean } | null {
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (legacy) return { key: legacy, isLegacyJwt: legacy.startsWith("eyJ") };

  const secretKeys = Deno.env.get("SUPABASE_SECRET_KEYS");
  if (!secretKeys) return null;
  try {
    const keys = JSON.parse(secretKeys) as Record<string, string>;
    const key = keys.default;
    return key ? { key, isLegacyJwt: false } : null;
  } catch {
    return null;
  }
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse(405, { code: "method_not_allowed" });
  }

  const expectedDeviceKey = Deno.env.get("RFID_DEVICE_KEY");
  const suppliedDeviceKey = request.headers.get("x-device-key");
  if (!expectedDeviceKey || !suppliedDeviceKey || suppliedDeviceKey !== expectedDeviceKey) {
    return jsonResponse(401, { code: "device_unauthorized" });
  }

  let payload: { card_uid?: unknown; device_id?: unknown; scanned_at?: unknown };
  try {
    payload = await request.json();
  } catch {
    return jsonResponse(400, { code: "invalid_json" });
  }

  const cardUid = String(payload.card_uid ?? "").replaceAll(":", "").toUpperCase();
  const deviceId = String(payload.device_id ?? "");
  const scannedAtText = String(payload.scanned_at ?? new Date().toISOString());
  const scannedAt = new Date(scannedAtText);
  if (!uidPattern.test(cardUid) || !devicePattern.test(deviceId) || !Number.isFinite(scannedAt.getTime())) {
    return jsonResponse(400, { code: "invalid_scan" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serverKey = getSecretKey();
  if (!supabaseUrl || !serverKey) {
    console.error("Missing server-side Supabase configuration");
    return jsonResponse(500, { code: "server_not_configured" });
  }

  const headers: Record<string, string> = {
    apikey: serverKey.key,
    "Content-Type": "application/json",
    Prefer: "return=representation",
  };
  if (serverKey.isLegacyJwt) headers.Authorization = `Bearer ${serverKey.key}`;

  const studentsUrl = new URL(`${supabaseUrl}/rest/v1/students`);
  studentsUrl.searchParams.set("select", "id");
  studentsUrl.searchParams.set("rfid_uid", `eq.${cardUid}`);
  const studentResponse = await fetch(studentsUrl, { headers });
  if (!studentResponse.ok) {
    console.error("Student card lookup failed", studentResponse.status);
    return jsonResponse(502, { code: "student_lookup_failed" });
  }
  const students = await studentResponse.json();
  const studentId = Array.isArray(students) && students.length > 0
    ? Number(students[0].id)
    : null;

  let eventId: number | null = null;
  let attendanceId: number | null = null;
  let scanStatus: "recorded" | "duplicate" | "unknown_card" | "no_active_event" = "unknown_card";

  if (studentId !== null) {
    const eventsUrl = new URL(`${supabaseUrl}/rest/v1/events`);
    eventsUrl.searchParams.set("select", "id");
    eventsUrl.searchParams.set("is_active", "eq.true");
    eventsUrl.searchParams.set("order", "event_date.desc");
    eventsUrl.searchParams.set("limit", "1");
    const eventResponse = await fetch(eventsUrl, { headers });
    if (!eventResponse.ok) {
      console.error("Active event lookup failed", eventResponse.status);
      return jsonResponse(502, { code: "event_lookup_failed" });
    }
    const events = await eventResponse.json();
    if (Array.isArray(events) && events.length > 0) {
      eventId = Number(events[0].id);
      const attendanceHeaders = {
        ...headers,
        Prefer: "resolution=ignore-duplicates,return=representation",
      };
      const attendanceResponse = await fetch(
        `${supabaseUrl}/rest/v1/attendance?on_conflict=student_id%2Cevent_id`,
        {
          method: "POST",
          headers: attendanceHeaders,
          body: JSON.stringify({
            student_id: studentId,
            event_id: eventId,
            status: "present",
            device_id: deviceId,
            card_uid: cardUid,
          }),
        },
      );
      if (!attendanceResponse.ok) {
        console.error("Attendance insert failed", attendanceResponse.status);
        return jsonResponse(502, { code: "attendance_write_failed" });
      }
      const attendanceRows = await attendanceResponse.json();
      const attendanceRow = Array.isArray(attendanceRows) ? attendanceRows[0] : null;
      attendanceId = attendanceRow?.id == null ? null : Number(attendanceRow.id);
      scanStatus = attendanceId === null ? "duplicate" : "recorded";
    } else {
      scanStatus = "no_active_event";
    }
  }

  const insertResponse = await fetch(`${supabaseUrl}/rest/v1/rfid_scan_events`, {
    method: "POST",
    headers,
    body: JSON.stringify({
      student_id: studentId,
      event_id: eventId,
      attendance_id: attendanceId,
      status: scanStatus,
      card_uid: cardUid,
      device_id: deviceId,
      scanned_at: scannedAt.toISOString(),
    }),
  });
  if (!insertResponse.ok) {
    console.error("Scan event insert failed", insertResponse.status);
    return jsonResponse(502, { code: "scan_write_failed" });
  }

  const rows = await insertResponse.json();
  const row = Array.isArray(rows) ? rows[0] : null;
  return jsonResponse(201, {
    code: scanStatus,
    scan_id: row?.id ?? null,
    student_id: studentId,
    event_id: eventId,
    attendance_id: attendanceId,
    received_at: row?.received_at ?? new Date().toISOString(),
  });
});



