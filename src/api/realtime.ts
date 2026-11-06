import { createRealtime, rawSql } from "@neon/realtime/server";

export type AppointmentLiveRow = {
  id: string;
  title: string;
  appointment_date: string;
  appointment_time: string | null;
  location: string | null;
  notes: string | null;
  status: string;
};

export async function sealAppointmentsLiveQuery(userId: string) {
  const secret = process.env.NEON_REALTIME_SECRET;
  const connectionString = process.env.DATABASE_URL;
  if (!secret || !connectionString) {
    throw new Error("Neon Realtime server configuration is missing");
  }

  const database = decodeURIComponent(new URL(connectionString).pathname.slice(1));
  const realtime = createRealtime({ secret, db: database });
  const query = rawSql<AppointmentLiveRow>(
    `SELECT id, title, appointment_date::text AS appointment_date,
            appointment_time::text AS appointment_time, location, notes, status
       FROM appointments
      WHERE user_id = $1
      ORDER BY appointment_date, appointment_time NULLS LAST`,
    [userId],
  );
  return realtime.seal({ query });
}
