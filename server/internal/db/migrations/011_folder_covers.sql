-- Folder covers chosen by hand. path is the real root-relative folder path (rewritten on API
-- renames/moves, dropped when the folder is trashed, pruned by the scanner when it vanished);
-- media_id is any item inside the folder's tree. Readers re-check that the item is still inside
-- the tree and visible to them, and fall back to the automatic cover otherwise.
CREATE TABLE folder_covers (
  path TEXT PRIMARY KEY,
  media_id INTEGER NOT NULL REFERENCES media(id) ON DELETE CASCADE,
  set_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
  set_at INTEGER NOT NULL
);
CREATE INDEX folder_covers_media ON folder_covers(media_id);
