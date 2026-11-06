-- Store metadata for private R2 objects; file bytes never belong in PostgreSQL.
ALTER TABLE health_records
  ADD COLUMN original_filename text,
  ADD COLUMN mime_type text,
  ADD COLUMN file_size bigint,
  ADD COLUMN updated_at timestamptz NOT NULL DEFAULT now(),
  ADD COLUMN deleted_at timestamptz;

ALTER TABLE health_records
  ADD CONSTRAINT health_records_filename_length
    CHECK (original_filename IS NULL OR length(original_filename) BETWEEN 1 AND 255),
  ADD CONSTRAINT health_records_mime_type_supported
    CHECK (mime_type IS NULL OR mime_type IN ('application/pdf', 'image/jpeg', 'image/png', 'image/webp')),
  ADD CONSTRAINT health_records_file_size_positive
    CHECK (file_size IS NULL OR file_size > 0);

CREATE INDEX health_records_user_type_uploaded_idx
  ON health_records (user_id, record_type, uploaded_at DESC)
  WHERE deleted_at IS NULL;

CREATE TRIGGER health_records_set_updated_at BEFORE UPDATE ON health_records
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
