import { createRealtime, rawSql } from "@neon/realtime/server";
import { createRealtimeClient } from "@neon/realtime/client";

const eventId = process.argv[2];
const secret = process.env.NEON_REALTIME_SECRET;
const realtimeUrl = process.env.NEON_REALTIME_URL;
const databaseUrl = process.env.DATABASE_URL;

if (!eventId || !secret || !realtimeUrl || !databaseUrl) {
  console.error("Usage: npm run realtime:smoke -- <event-uuid>");
  process.exit(2);
}

const database = decodeURIComponent(new URL(databaseUrl).pathname.slice(1));
const server = createRealtime({ secret, db: database });
const query = rawSql(
  "SELECT id, note, created_at FROM realtime_smoke_events WHERE id = $1",
  [eventId],
);
const sealedQuery = await server.seal({ query });

// The client receives only the short-lived sealed query and public Realtime URL.
const client = createRealtimeClient({ url: realtimeUrl });
const subscription = client.subscribe(sealedQuery);

let initialSeen = false;
let resolveInitial;
let resolveInserted;
let fail;
const initial = new Promise((resolve, reject) => {
  resolveInitial = resolve;
  void reject;
});
const inserted = new Promise((resolve, reject) => {
  resolveInserted = resolve;
  void reject;
});
const failed = new Promise((_, reject) => {
  fail = reject;
});

subscription.onChange(({ data, status, error }) => {
  if (error) {
    fail(new Error(error.message));
    return;
  }
  if (status !== "live" || data === undefined) return;

  if (!initialSeen) {
    initialSeen = true;
    console.log(`BEFORE ${JSON.stringify(data)}`);
    console.log(`READY ${eventId}`);
    resolveInitial();
    return;
  }

  const row = data.find((item) => item.id === eventId);
  if (row) {
    console.log(`AFTER ${JSON.stringify(row)}`);
    resolveInserted();
  }
});
const stopState = subscription.onStateChange((state) => {
  if (state.status === "error") {
    fail(new Error(state.error?.message ?? "Realtime subscription failed"));
  }
});

try {
  await Promise.race([
    initial,
    failed,
    new Promise((_, reject) => {
      const timer = setTimeout(() => reject(new Error("Timed out waiting for initial snapshot")), 30_000);
      timer.unref();
    }),
  ]);
  await Promise.race([
    inserted,
    failed,
    new Promise((_, reject) => {
      const timer = setTimeout(() => reject(new Error("Timed out waiting for inserted row")), 60_000);
      timer.unref();
    }),
  ]);
} finally {
  stopState();
  subscription.unsubscribe();
  client.close();
}
