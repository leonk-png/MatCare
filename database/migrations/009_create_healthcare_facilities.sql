CREATE TABLE healthcare_facilities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 180),
  facility_type TEXT NOT NULL CHECK (facility_type IN ('hospital', 'clinic', 'maternity', 'pharmacy', 'doctor')),
  address TEXT,
  latitude DOUBLE PRECISION NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude DOUBLE PRECISION NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  phone TEXT,
  website TEXT,
  source TEXT NOT NULL DEFAULT 'MatCare',
  verified BOOLEAN NOT NULL DEFAULT FALSE,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX healthcare_facilities_type_active_idx ON healthcare_facilities (facility_type, active);
CREATE INDEX healthcare_facilities_coordinates_idx ON healthcare_facilities (latitude, longitude) WHERE active = TRUE;
