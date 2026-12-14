-- Partner Portal enhancements: partner profile attributes, phone invitations,
-- additional granular sharing permissions, and sensitive data access logging.

ALTER TABLE users
  ADD COLUMN IF NOT EXISTS phone_number text,
  ADD COLUMN IF NOT EXISTS country text,
  ADD COLUMN IF NOT EXISTS relationship_to_mother text,
  ADD COLUMN IF NOT EXISTS avatar_url text,
  ADD COLUMN IF NOT EXISTS notification_preferences jsonb NOT NULL DEFAULT '{
    "pregnancyUpdates": true,
    "appointments": true,
    "milestones": true,
    "permissionChanges": true
  }'::jsonb,
  ADD COLUMN IF NOT EXISTS privacy_settings jsonb NOT NULL DEFAULT '{
    "showPhoneToMother": true,
    "showEmailToMother": true
  }'::jsonb;

CREATE INDEX IF NOT EXISTS users_phone_number_idx
  ON users (phone_number)
  WHERE phone_number IS NOT NULL;

ALTER TABLE partner_links
  ADD COLUMN IF NOT EXISTS invited_phone text,
  ADD COLUMN IF NOT EXISTS share_estimated_due_date boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS share_milestones boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS share_nutrition boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS share_medical_info boolean NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS partner_links_invited_phone_idx
  ON partner_links (invited_phone)
  WHERE invited_phone IS NOT NULL AND status = 'pending_partner';

CREATE TABLE IF NOT EXISTS partner_access_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  link_id uuid NOT NULL REFERENCES partner_links(id) ON DELETE CASCADE,
  partner_user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  mother_user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  resource text NOT NULL,
  accessed_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS partner_access_logs_link_idx
  ON partner_access_logs (link_id, accessed_at DESC);
