CREATE TABLE appointments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pregnancy_profile_id uuid REFERENCES pregnancy_profiles(id) ON DELETE SET NULL,
  title text NOT NULL CHECK (length(trim(title)) > 0),
  appointment_type text NOT NULL DEFAULT 'antenatal',
  appointment_date date NOT NULL,
  appointment_time time,
  location text,
  notes text,
  status text NOT NULL DEFAULT 'scheduled'
    CHECK (status IN ('scheduled', 'completed', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX appointments_upcoming_idx
  ON appointments (user_id, appointment_date, appointment_time)
  WHERE status = 'scheduled';
CREATE INDEX appointments_profile_idx ON appointments (pregnancy_profile_id);
CREATE TRIGGER appointments_set_updated_at BEFORE UPDATE ON appointments
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
