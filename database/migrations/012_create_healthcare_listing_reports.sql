CREATE TABLE healthcare_listing_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  facility_id UUID REFERENCES healthcare_facilities(id) ON DELETE SET NULL,
  facility_name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN (
    'inaccurate_details',
    'incorrect_phone',
    'incorrect_services',
    'moved_or_closed',
    'other'
  )),
  details TEXT NOT NULL CHECK (length(trim(details)) BETWEEN 10 AND 1000),
  status TEXT NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'reviewing', 'resolved', 'dismissed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reviewed_at TIMESTAMPTZ
);

CREATE INDEX healthcare_listing_reports_status_created_idx
  ON healthcare_listing_reports (status, created_at);
