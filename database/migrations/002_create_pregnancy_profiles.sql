CREATE TABLE pregnancy_profiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pregnancy_start_date date,
  estimated_due_date date,
  pregnancy_status text NOT NULL DEFAULT 'active'
    CHECK (pregnancy_status IN ('active', 'completed', 'loss', 'archived')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (estimated_due_date IS NULL OR pregnancy_start_date IS NULL
    OR estimated_due_date >= pregnancy_start_date)
);

CREATE INDEX pregnancy_profiles_user_status_idx
  ON pregnancy_profiles (user_id, pregnancy_status);
CREATE TRIGGER pregnancy_profiles_set_updated_at BEFORE UPDATE ON pregnancy_profiles
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Derive week when reading; do not store a value that becomes stale.
CREATE VIEW pregnancy_profile_timeline AS
SELECT p.*, CASE WHEN p.pregnancy_start_date IS NULL THEN NULL
  ELSE greatest(1, floor((current_date - p.pregnancy_start_date) / 7.0)::integer + 1)
END AS pregnancy_week
FROM pregnancy_profiles p;
