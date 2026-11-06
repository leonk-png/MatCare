import pg from "pg";

process.loadEnvFile(".env.local");

const eventId = process.argv[2];
const connectionString = process.env.DATABASE_URL_UNPOOLED;
if (!eventId || !connectionString) {
  console.error("Usage: node scripts/insert-realtime-smoke-event.mjs <event-uuid>");
  process.exit(2);
}

const client = new pg.Client({ connectionString, connectionTimeoutMillis: 15000 });
try {
  await client.connect();
  const result = await client.query(
    `INSERT INTO realtime_smoke_events (id, note)
     VALUES ($1, $2)
     ON CONFLICT (id) DO UPDATE SET note = EXCLUDED.note, created_at = now()
     RETURNING id, note`,
    [eventId, "Neon Realtime live change verified"],
  );
  console.log(`INSERTED ${JSON.stringify(result.rows[0])}`);
} finally {
  await client.end();
}
