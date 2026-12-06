-- Partner linking, granular sharing permissions, blood sugar tracking, and partner notifications.

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS role text NOT NULL DEFAULT 'mother'
  CHECK (role IN ('mother', 'partner'));

CREATE TABLE IF NOT EXISTS partner_links (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  mother_user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  partner_user_id uuid REFERENCES users(id) ON DELETE CASCADE,
  invite_code text NOT NULL UNIQUE,
  invited_email text CHECK (invited_email IS NULL OR invited_email = lower(invited_email)),
  relationship_label text NOT NULL DEFAULT 'Partner',
  status text NOT NULL DEFAULT 'pending_partner'
    CHECK (status IN ('pending_partner', 'pending_approval', 'approved', 'revoked', 'declined')),
  share_pregnancy_overview boolean NOT NULL DEFAULT true,
  share_blood_pressure boolean NOT NULL DEFAULT false,
  share_weight boolean NOT NULL DEFAULT false,
  share_blood_sugar boolean NOT NULL DEFAULT false,
  share_symptoms boolean NOT NULL DEFAULT false,
  share_mood boolean NOT NULL DEFAULT false,
  share_health_updates boolean NOT NULL DEFAULT false,
  share_visit_summaries boolean NOT NULL DEFAULT false,
  share_appointments boolean NOT NULL DEFAULT true,
  share_baby_development boolean NOT NULL DEFAULT true,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '7 days'),
  approved_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (partner_user_id IS NULL OR partner_user_id <> mother_user_id)
);

CREATE INDEX IF NOT EXISTS partner_links_mother_idx
  ON partner_links (mother_user_id, status, created_at DESC);

CREATE INDEX IF NOT EXISTS partner_links_partner_idx
  ON partner_links (partner_user_id, status, created_at DESC);

CREATE INDEX IF NOT EXISTS partner_links_invited_email_idx
  ON partner_links (invited_email)
  WHERE invited_email IS NOT NULL AND status = 'pending_partner';

CREATE TRIGGER partner_links_set_updated_at
  BEFORE UPDATE ON partner_links
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TABLE IF NOT EXISTS blood_sugar_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  value_mg_dl numeric(6, 2) NOT NULL CHECK (value_mg_dl > 0 AND value_mg_dl < 1500),
  reading_context text NOT NULL DEFAULT 'random'
    CHECK (reading_context IN ('fasting', 'post_meal', 'random')),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS blood_sugar_logs_user_date_idx
  ON blood_sugar_logs (user_id, recorded_at DESC);

CREATE TABLE IF NOT EXISTS partner_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  link_id uuid REFERENCES partner_links(id) ON DELETE CASCADE,
  category text NOT NULL CHECK (category IN (
    'pregnancy_update',
    'appointment',
    'health_alert',
    'shared_data',
    'missed_appointment'
  )),
  title text NOT NULL CHECK (length(trim(title)) > 0),
  body text NOT NULL CHECK (length(trim(body)) > 0),
  is_read boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS partner_notifications_recipient_idx
  ON partner_notifications (recipient_user_id, is_read, created_at DESC);
