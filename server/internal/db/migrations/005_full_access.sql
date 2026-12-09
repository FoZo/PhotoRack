-- Full access (superuser) flag. It only takes effect while the account has TOTP enabled.
ALTER TABLE users ADD COLUMN full_access INTEGER NOT NULL DEFAULT 0;
-- Existing installations: give the flag to the oldest administrator unless somebody has it already.
UPDATE users SET full_access=1
 WHERE id = (SELECT id FROM users WHERE is_admin=1 ORDER BY created_at, id LIMIT 1)
   AND NOT EXISTS (SELECT 1 FROM users WHERE full_access=1);
