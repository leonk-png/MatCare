# SQL learning examples for MatCare

Run these only against a development database after migrations. Values shown are examples.

## Tables, inserts and reads

```sql
-- CREATE TABLE defines columns and rules. Migrations already create this table.
CREATE TABLE example_notes (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), note text NOT NULL);

-- INSERT creates a row. RETURNING displays the new row.
INSERT INTO pregnancy_education (pregnancy_week, title, content, category)
VALUES (25, 'Hydration', 'Drink fluids regularly.', 'nutrition_care')
RETURNING id, title;

-- SELECT chooses columns; WHERE filters rows.
SELECT title, category FROM pregnancy_education WHERE pregnancy_week = 25;
-- Expected: the Hydration row.

-- ORDER BY controls output order.
SELECT appointment_date, title FROM appointments
WHERE user_id = '00000000-0000-0000-0000-000000000001'
ORDER BY appointment_date ASC;
```

## Changes and relationships

```sql
-- UPDATE changes matching rows. The trigger refreshes updated_at.
UPDATE appointments SET status = 'cancelled'
WHERE id = '00000000-0000-0000-0000-000000000010';

-- DELETE removes matching rows. Use a precise WHERE clause.
DELETE FROM appointments WHERE id = '00000000-0000-0000-0000-000000000010';

-- JOIN follows a foreign key to show related names.
SELECT a.title, a.appointment_date, u.full_name
FROM appointments a JOIN users u ON u.id = a.user_id
WHERE a.status = 'scheduled';

-- GROUP BY produces one count per status; COUNT is an aggregate.
SELECT status, COUNT(*) AS appointment_count
FROM appointments GROUP BY status ORDER BY appointment_count DESC;
```

## Constraints, indexes and transactions

```sql
-- A foreign key prevents an appointment from referencing a missing user.
-- The schema's appointments.user_id REFERENCES users(id) enforces this.

-- Indexes make common filters fast. This one already exists in migration 003.
CREATE INDEX appointments_upcoming_example_idx
ON appointments (user_id, appointment_date) WHERE status = 'scheduled';

-- A transaction makes several statements succeed or fail together.
BEGIN;
INSERT INTO users (external_auth_id, email, full_name)
VALUES ('user_example', 'mother@example.test', 'Example Mother') RETURNING id;
-- Use the returned id in a pregnancy_profiles insert in a real application.
COMMIT; -- Use ROLLBACK instead if any step fails.
```

`CREATE TABLE` defines structure; `INSERT`, `SELECT`, `UPDATE`, and `DELETE` are the basic create/read/update/delete operations. `WHERE` protects scope, `ORDER BY` makes results predictable, and joins use foreign-key relationships. Production Worker requests must always bind parameters instead of combining user text into SQL.
