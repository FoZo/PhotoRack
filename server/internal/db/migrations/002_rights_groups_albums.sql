-- Groups, per-folder shared ACL with rights sets, shares to users or groups,
-- albums (collections of media ids) and album public links.

CREATE TABLE user_groups (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  builtin INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
);
CREATE UNIQUE INDEX user_groups_name ON user_groups(name COLLATE NOCASE);
INSERT INTO user_groups(id, name, builtin, created_at) VALUES(1, 'Everyone', 1, strftime('%s','now'));

CREATE TABLE group_members (
  group_id INTEGER NOT NULL REFERENCES user_groups(id) ON DELETE CASCADE,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  PRIMARY KEY (group_id, user_id)
);
CREATE INDEX group_members_user ON group_members(user_id);

-- Rights are a bitmask: read=1 create=2 edit=4 move=8 delete=16 share=32 (0 = explicit deny).
CREATE TABLE shared_rules (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  path TEXT NOT NULL,                  -- real path: 'shared' or 'shared/<...>'
  subject_type TEXT NOT NULL CHECK (subject_type IN ('user','group')),
  subject_id INTEGER NOT NULL,
  rights INTEGER NOT NULL,
  UNIQUE (path, subject_type, subject_id)
);
CREATE INDEX shared_rules_subject ON shared_rules(subject_type, subject_id);

-- Convert the old per-user entries: read -> [read], write -> Manager preset, none -> [].
INSERT INTO shared_rules(path, subject_type, subject_id, rights)
  SELECT path, 'user', user_id, CASE permission WHEN 'write' THEN 63 WHEN 'read' THEN 1 ELSE 0 END FROM shared_acl;
DROP TABLE shared_acl;

CREATE TRIGGER user_groups_rules_cleanup AFTER DELETE ON user_groups BEGIN
  DELETE FROM shared_rules WHERE subject_type = 'group' AND subject_id = OLD.id;
END;
CREATE TRIGGER users_rules_cleanup AFTER DELETE ON users BEGIN
  DELETE FROM shared_rules WHERE subject_type = 'user' AND subject_id = OLD.id;
END;

-- Shares: grantee is a user or a group, permission becomes a rights bitmask
-- (old read -> read, old write -> read+create+edit+move+delete; share is never grantable).
CREATE TABLE shares_new (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  grantee_user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  grantee_group_id INTEGER REFERENCES user_groups(id) ON DELETE CASCADE,
  path TEXT NOT NULL,
  rights INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  CHECK ((grantee_user_id IS NULL) <> (grantee_group_id IS NULL))
);
INSERT INTO shares_new(id, owner_id, grantee_user_id, path, rights, created_at)
  SELECT id, owner_id, grantee_id, path, CASE permission WHEN 'write' THEN 31 ELSE 1 END, created_at FROM shares;
DROP TABLE shares;
ALTER TABLE shares_new RENAME TO shares;
CREATE UNIQUE INDEX shares_uq_user ON shares(owner_id, grantee_user_id, path) WHERE grantee_user_id IS NOT NULL;
CREATE UNIQUE INDEX shares_uq_group ON shares(owner_id, grantee_group_id, path) WHERE grantee_group_id IS NOT NULL;
CREATE INDEX shares_grantee ON shares(grantee_user_id);
CREATE INDEX shares_group ON shares(grantee_group_id);
CREATE INDEX shares_path ON shares(path);

-- Albums.
CREATE TABLE albums (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  cover_id INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE INDEX albums_owner ON albums(owner_id, updated_at DESC);

-- No foreign key to media on purpose: the scanner deletes and re-inserts rows with
-- the same id when it sees a move in two halves, which must not drop album membership.
-- Rows pointing at deleted media are invisible (every query joins media) and are
-- purged by the maintenance job.
CREATE TABLE album_items (
  album_id INTEGER NOT NULL REFERENCES albums(id) ON DELETE CASCADE,
  media_id INTEGER NOT NULL,
  added_at INTEGER NOT NULL,
  PRIMARY KEY (album_id, media_id)
);
CREATE INDEX album_items_media ON album_items(media_id);

CREATE TABLE album_shares (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  album_id INTEGER NOT NULL REFERENCES albums(id) ON DELETE CASCADE,
  grantee_user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  grantee_group_id INTEGER REFERENCES user_groups(id) ON DELETE CASCADE,
  permission TEXT NOT NULL CHECK (permission IN ('read','write')),
  created_at INTEGER NOT NULL,
  CHECK ((grantee_user_id IS NULL) <> (grantee_group_id IS NULL))
);
CREATE UNIQUE INDEX album_shares_uq_user ON album_shares(album_id, grantee_user_id) WHERE grantee_user_id IS NOT NULL;
CREATE UNIQUE INDEX album_shares_uq_group ON album_shares(album_id, grantee_group_id) WHERE grantee_group_id IS NOT NULL;
CREATE INDEX album_shares_user ON album_shares(grantee_user_id);
CREATE INDEX album_shares_group ON album_shares(grantee_group_id);

-- Links may point at an album instead of a path.
CREATE TABLE links_new (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token TEXT NOT NULL UNIQUE,
  path TEXT,                     -- real path relative to data dir (NULL for album links)
  album_id INTEGER REFERENCES albums(id) ON DELETE CASCADE,
  expires_at INTEGER,
  password_hash TEXT,
  allow_download INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  views INTEGER NOT NULL DEFAULT 0,
  CHECK ((path IS NULL) <> (album_id IS NULL))
);
INSERT INTO links_new(id, owner_id, token, path, expires_at, password_hash, allow_download, created_at, views)
  SELECT id, owner_id, token, path, expires_at, password_hash, allow_download, created_at, views FROM links;
DROP TABLE links;
ALTER TABLE links_new RENAME TO links;
CREATE INDEX links_owner ON links(owner_id);
CREATE INDEX links_path ON links(path);
CREATE INDEX links_album ON links(album_id);
