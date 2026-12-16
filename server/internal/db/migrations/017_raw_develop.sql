-- RAW editor: the last saved settings of a RAW file and the JPEG made from them, which the next
-- save replaces (the RAW file itself is never changed).
CREATE TABLE raw_develop (
  media_id INTEGER PRIMARY KEY REFERENCES media(id) ON DELETE CASCADE,
  settings TEXT NOT NULL,
  output_id INTEGER REFERENCES media(id) ON DELETE SET NULL,
  updated_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
  updated_at INTEGER NOT NULL
);
