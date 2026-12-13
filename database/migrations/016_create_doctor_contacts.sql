CREATE TABLE IF NOT EXISTS doctor_contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 120),
  phone text NOT NULL CHECK (length(trim(phone)) BETWEEN 7 AND 32)
    CHECK (length(regexp_replace(phone, '[^0-9]', '', 'g')) BETWEEN 7 AND 15),
  clinic_name text CHECK (clinic_name IS NULL OR length(clinic_name) <= 160),
  email text CHECK (email IS NULL OR length(email) <= 254),
  specialization text CHECK (specialization IS NULL OR length(specialization) <= 120),
  location text CHECK (location IS NULL OR length(location) <= 240),
  notes text CHECK (notes IS NULL OR length(notes) <= 2000),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, id)
);

CREATE UNIQUE INDEX IF NOT EXISTS doctor_contacts_user_phone_unique
  ON doctor_contacts (user_id, regexp_replace(phone, '[^0-9]', '', 'g'));

CREATE INDEX IF NOT EXISTS doctor_contacts_user_name_idx
  ON doctor_contacts (user_id, lower(name));

CREATE TABLE IF NOT EXISTS doctor_contact_preferences (
  user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  contact_id uuid NOT NULL,
  updated_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (user_id, contact_id)
    REFERENCES doctor_contacts(user_id, id) ON DELETE CASCADE
);
