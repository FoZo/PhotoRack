-- Pictures of the installation itself. In the database, so that every backup holds them.
CREATE TABLE branding (
  key TEXT PRIMARY KEY,        -- 'login': background of the sign-in page
  data BLOB NOT NULL,          -- WebP, without metadata
  hash TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
