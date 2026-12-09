-- Faces (optional ML service) and per-user people. Derived data: can be rebuilt by re-detecting.

-- Which fingerprint of a media item was analysed (state 1 = done, 2 = permanent failure).
CREATE TABLE face_scans (
  media_id INTEGER PRIMARY KEY REFERENCES media(id) ON DELETE CASCADE,
  fp TEXT NOT NULL,
  state INTEGER NOT NULL,
  face_count INTEGER NOT NULL DEFAULT 0,
  scanned_at INTEGER NOT NULL
);

CREATE TABLE faces (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  media_id INTEGER NOT NULL REFERENCES media(id) ON DELETE CASCADE,
  fp TEXT NOT NULL,              -- content fingerprint the face was detected in
  x REAL NOT NULL,               -- normalized box (0..1)
  y REAL NOT NULL,
  w REAL NOT NULL,
  h REAL NOT NULL,
  score REAL NOT NULL,
  landmarks BLOB,                -- 10 x float32 little endian
  embedding BLOB NOT NULL        -- 128 x float32 little endian, L2-normalized
);
CREATE INDEX faces_media ON faces(media_id);

-- People belong to one user; a person is only ever shown through that user's accessible media.
CREATE TABLE people (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT '',
  hidden INTEGER NOT NULL DEFAULT 0,
  cover_face_id INTEGER,
  created_at INTEGER NOT NULL
);
CREATE INDEX people_user ON people(user_id);

-- Per-user assignment of a face. person_id NULL with manual=1 means "explicitly no person".
CREATE TABLE face_assign (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  face_id INTEGER NOT NULL REFERENCES faces(id) ON DELETE CASCADE,
  person_id INTEGER REFERENCES people(id) ON DELETE CASCADE,
  manual INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, face_id)
);
CREATE INDEX face_assign_person ON face_assign(person_id);

-- Lazy re-clustering: dirty is set whenever faces or the user's accessible set change.
-- gen guards against clearing a flag that was raised again while clustering ran.
CREATE TABLE face_user_state (
  user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  dirty INTEGER NOT NULL DEFAULT 1,
  gen INTEGER NOT NULL DEFAULT 0,
  access_sig TEXT NOT NULL DEFAULT '',
  clustered_at INTEGER
);
