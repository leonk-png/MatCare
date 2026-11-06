-- Development only. Never run this in production.
INSERT INTO pregnancy_education (pregnancy_week, title, content, category)
VALUES
  (24, 'Baby growth', 'Your baby continues to grow and develop this week.', 'baby_growth'),
  (24, 'Nutrition and care', 'Choose varied meals, safe water and regular antenatal care.', 'nutrition_care')
ON CONFLICT (pregnancy_week, category, title) DO UPDATE
SET content = EXCLUDED.content, updated_at = now();
