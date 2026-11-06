CREATE TABLE pregnancy_education (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pregnancy_week smallint NOT NULL CHECK (pregnancy_week BETWEEN 1 AND 45),
  title text NOT NULL CHECK (length(trim(title)) > 0),
  content text NOT NULL CHECK (length(trim(content)) > 0),
  category text NOT NULL CHECK (category IN ('baby_growth', 'maternal_body', 'nutrition_care', 'weekly_insights')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (pregnancy_week, category, title)
);

CREATE INDEX pregnancy_education_week_category_idx
  ON pregnancy_education (pregnancy_week, category);
CREATE TRIGGER pregnancy_education_set_updated_at BEFORE UPDATE ON pregnancy_education
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
