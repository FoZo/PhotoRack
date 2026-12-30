-- How a session was made: with a passkey (counts as a second factor for full access), and for an
-- administrator who signed in as another user the administrator's own session, with which it ends.
ALTER TABLE sessions ADD COLUMN passkey INTEGER NOT NULL DEFAULT 0;
ALTER TABLE sessions ADD COLUMN parent_id TEXT REFERENCES sessions(id) ON DELETE CASCADE;
CREATE INDEX sessions_parent ON sessions(parent_id);
