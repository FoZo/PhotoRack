CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL DEFAULT '',
  password_hash TEXT NOT NULL,
  is_admin INTEGER NOT NULL DEFAULT 0,
  disabled INTEGER NOT NULL DEFAULT 0,
  totp_secret_enc BLOB,
  totp_pending_enc BLOB,
  totp_enabled INTEGER NOT NULL DEFAULT 0,
  totp_last_step INTEGER NOT NULL DEFAULT 0,
  quota_bytes INTEGER,
  settings TEXT NOT NULL DEFAULT '{}',
  created_at INTEGER NOT NULL
);

CREATE TABLE recovery_codes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  code_hash TEXT NOT NULL,
  used_at INTEGER
);
CREATE INDEX recovery_codes_user ON recovery_codes(user_id);

CREATE TABLE sessions (
  id TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT NOT NULL UNIQUE,
  client TEXT NOT NULL,
  device_name TEXT NOT NULL DEFAULT '',
  ip TEXT NOT NULL DEFAULT '',
  user_agent TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  last_seen_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);
CREATE INDEX sessions_user ON sessions(user_id);

CREATE TABLE shared_acl (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  path TEXT NOT NULL,            -- 'shared' or 'shared/<Top>'
  permission TEXT NOT NULL,      -- none | read | write
  PRIMARY KEY (user_id, path)
);

CREATE TABLE shares (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  grantee_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  path TEXT NOT NULL,            -- real path relative to data dir
  permission TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  UNIQUE(owner_id, grantee_id, path)
);
CREATE INDEX shares_grantee ON shares(grantee_id);

CREATE TABLE links (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token TEXT NOT NULL UNIQUE,
  path TEXT NOT NULL,            -- real path relative to data dir
  expires_at INTEGER,
  password_hash TEXT,
  allow_download INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  views INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE media (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  path TEXT NOT NULL UNIQUE,     -- real path relative to data dir
  dir TEXT NOT NULL,
  name TEXT NOT NULL,
  stem TEXT NOT NULL,            -- lower-case name without extension
  ext TEXT NOT NULL,
  category TEXT NOT NULL,        -- image | raw | video
  size INTEGER NOT NULL,
  mtime_ns INTEGER NOT NULL,
  fp TEXT NOT NULL,
  sha1 TEXT,
  width INTEGER,
  height INTEGER,
  duration_ms INTEGER,
  taken_at INTEGER NOT NULL,
  make TEXT,
  model TEXT,
  lens TEXT,
  iso INTEGER,
  exposure TEXT,
  fnumber REAL,
  focal REAL,
  lat REAL,
  lon REAL,
  vcodec TEXT,
  acodec TEXT,
  orientation INTEGER,
  meta_state INTEGER NOT NULL DEFAULT 0,   -- 0 pending, 1 done, 2 failed
  thumb_state INTEGER NOT NULL DEFAULT 0,  -- 0 pending, 1 done, 2 failed
  created_at INTEGER NOT NULL
);
CREATE INDEX media_dir ON media(dir, stem);
CREATE INDEX media_taken ON media(taken_at);
CREATE INDEX media_fp ON media(fp);
CREATE INDEX media_sha1 ON media(sha1);
CREATE INDEX media_meta_state ON media(meta_state) WHERE meta_state = 0;
CREATE INDEX media_thumb_state ON media(thumb_state) WHERE thumb_state = 0;
CREATE INDEX media_nosha1 ON media(id) WHERE sha1 IS NULL;
CREATE INDEX media_geo ON media(id) WHERE lat IS NOT NULL;

CREATE TABLE favorites (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  media_id INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (user_id, media_id)
);

CREATE TABLE trash (
  id TEXT PRIMARY KEY,
  owner_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  orig_path TEXT NOT NULL,       -- real path relative to data dir
  is_dir INTEGER NOT NULL,
  size INTEGER NOT NULL,
  deleted_at INTEGER NOT NULL,
  media_type TEXT,
  fp TEXT
);

CREATE TABLE uploads (
  id TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target_path TEXT NOT NULL,     -- real path relative to data dir
  size INTEGER NOT NULL,
  offset INTEGER NOT NULL DEFAULT 0,
  sha1 TEXT,
  modified_at INTEGER,
  conflict TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE audit (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  time INTEGER NOT NULL,
  user_id INTEGER,
  username TEXT NOT NULL DEFAULT '',
  ip TEXT NOT NULL DEFAULT '',
  action TEXT NOT NULL,
  target TEXT NOT NULL DEFAULT '',
  details TEXT NOT NULL DEFAULT ''
);
CREATE INDEX audit_time ON audit(id DESC);

CREATE TABLE kv (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
