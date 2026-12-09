-- Per-user favorite folders (real root-relative path) and live folder sources of albums.
-- Paths are rewritten on API renames/moves; favorites are dropped when the folder is trashed
-- and pruned by the scanner when the folder vanished. Album sources stay (reported missing).
CREATE TABLE folder_favorites (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  path TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (user_id, path)
);
CREATE INDEX folder_favorites_path ON folder_favorites(path);

CREATE TABLE album_folders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  album_id INTEGER NOT NULL REFERENCES albums(id) ON DELETE CASCADE,
  path TEXT NOT NULL,
  recursive INTEGER NOT NULL DEFAULT 0,
  added_by INTEGER,
  created_at INTEGER NOT NULL,
  UNIQUE (album_id, path)
);
CREATE INDEX album_folders_path ON album_folders(path);
