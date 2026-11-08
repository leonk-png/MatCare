CREATE TABLE maternal_health_profiles (
  user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  blood_type text CHECK (blood_type IN ('A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−', 'unknown')),
  height_cm numeric(5, 2) CHECK (height_cm > 0 AND height_cm < 300),
  allergies text[] DEFAULT '{}',
  pre_existing_conditions text[] DEFAULT '{}',
  emergency_contact_name text,
  emergency_contact_phone text,
  emergency_contact_relation text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TRIGGER maternal_health_profiles_set_updated_at BEFORE UPDATE ON maternal_health_profiles
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE blood_pressure_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  systolic smallint NOT NULL CHECK (systolic BETWEEN 40 AND 300),
  diastolic smallint NOT NULL CHECK (diastolic BETWEEN 20 AND 200),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX blood_pressure_logs_user_date_idx ON blood_pressure_logs (user_id, recorded_at DESC);

CREATE TABLE weight_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  value numeric(5, 2) NOT NULL CHECK (value > 0),
  unit text NOT NULL CHECK (unit IN ('kg', 'lb')),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX weight_logs_user_date_idx ON weight_logs (user_id, recorded_at DESC);

CREATE TABLE mood_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  mood text NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX mood_logs_user_date_idx ON mood_logs (user_id, recorded_at DESC);

CREATE TABLE symptom_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  symptoms text[] NOT NULL DEFAULT '{}',
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX symptom_logs_user_date_idx ON symptom_logs (user_id, recorded_at DESC);

CREATE TABLE kick_counter_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  count integer NOT NULL CHECK (count >= 0),
  duration_seconds integer CHECK (duration_seconds IS NULL OR duration_seconds >= 0),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX kick_counter_logs_user_date_idx ON kick_counter_logs (user_id, recorded_at DESC);

CREATE TABLE contraction_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  duration_seconds integer NOT NULL CHECK (duration_seconds > 0),
  interval_seconds integer CHECK (interval_seconds IS NULL OR interval_seconds >= 0),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX contraction_logs_user_date_idx ON contraction_logs (user_id, recorded_at DESC);

