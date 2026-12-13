ALTER TABLE users
  ADD COLUMN IF NOT EXISTS onboarding_completed boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS onboarding_completed_at timestamptz;

-- Preserve existing patients as complete when their existing profile data
-- demonstrates that onboarding was already saved.
UPDATE users u
SET onboarding_completed = true,
    onboarding_completed_at = COALESCE(u.updated_at, now())
WHERE EXISTS (
  SELECT 1 FROM pregnancy_profiles p WHERE p.user_id = u.id
)
OR EXISTS (
  SELECT 1 FROM maternal_health_profiles h WHERE h.user_id = u.id
);
