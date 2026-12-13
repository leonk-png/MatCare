CREATE TABLE IF NOT EXISTS health_summary_shares (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  share_medical boolean NOT NULL DEFAULT true,
  share_emergency_contact boolean NOT NULL DEFAULT false,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 days'),
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS health_summary_shares_user_active_idx
  ON health_summary_shares (user_id, expires_at DESC)
  WHERE revoked_at IS NULL;
