CREATE TABLE IF NOT EXISTS realtime_smoke_events (
  id uuid PRIMARY KEY,
  note text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
