-- The last backup run of every phone, as the app reports it (Admin -> Server status).
CREATE TABLE backup_devices (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device TEXT NOT NULL,
  folder TEXT NOT NULL DEFAULT '',
  app_version TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT '',     -- finished | failed | cancelled
  message TEXT NOT NULL DEFAULT '',
  on_device INTEGER NOT NULL DEFAULT 0, -- photos and videos selected for backup on the phone
  backed_up INTEGER NOT NULL DEFAULT 0, -- of them, on the server
  uploaded INTEGER NOT NULL DEFAULT 0,  -- sent in the last run
  already INTEGER NOT NULL DEFAULT 0,   -- found on the server in the last run, not sent
  placed INTEGER NOT NULL DEFAULT 0,    -- of them, put into the backup folder (reflink, hard link, copy)
  failed INTEGER NOT NULL DEFAULT 0,
  errors TEXT NOT NULL DEFAULT '[]',    -- up to 20 {name, error}
  started_at INTEGER,
  finished_at INTEGER,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (user_id, device)
);
