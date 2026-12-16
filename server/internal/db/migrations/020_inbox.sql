-- The users' own notifications (the bell): something was shared with them, new people were found
-- in their photos, someone added photos to the shared space, their public link was opened.
-- Events with the same kind and key join one unread item (count grows) until it is read.
CREATE TABLE inbox (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind TEXT NOT NULL,
  key TEXT NOT NULL DEFAULT '',
  data TEXT NOT NULL DEFAULT '{}',
  count INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  read_at INTEGER
);
CREATE INDEX inbox_user ON inbox(user_id, updated_at DESC);
CREATE INDEX inbox_unread ON inbox(user_id, kind, key) WHERE read_at IS NULL;
