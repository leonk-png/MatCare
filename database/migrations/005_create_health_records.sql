-- Metadata only. storage_key will point to a future Cloudflare R2 object.
CREATE TABLE health_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pregnancy_profile_id uuid REFERENCES pregnancy_profiles(id) ON DELETE SET NULL,
  title text NOT NULL CHECK (length(trim(title)) > 0),
  record_type text NOT NULL CHECK (record_type IN ('antenatal_card', 'lab_result', 'scan', 'prescription', 'other')),
  storage_key text NOT NULL UNIQUE,
  uploaded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX health_records_user_uploaded_idx ON health_records (user_id, uploaded_at DESC);
CREATE INDEX health_records_profile_idx ON health_records (pregnancy_profile_id);
