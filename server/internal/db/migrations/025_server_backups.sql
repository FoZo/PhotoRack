-- Backups of the server (database, keys, library) made with restic, see internal/backup.
CREATE TABLE backup_tasks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1,
  kind TEXT NOT NULL,              -- folder | sftp | s3
  config TEXT NOT NULL,            -- JSON: where the repository is
  secrets_enc BLOB,                -- JSON sealed with the server key: repository password, credentials
  encrypted INTEGER NOT NULL DEFAULT 0,
  photos INTEGER NOT NULL DEFAULT 1,
  vaults INTEGER NOT NULL DEFAULT 1,
  at TEXT NOT NULL,                -- HH:MM, server time
  weekday INTEGER NOT NULL DEFAULT -1, -- -1 = every day, 0 = Sunday ... 6 = Saturday
  keep_daily INTEGER NOT NULL DEFAULT 7,
  keep_weekly INTEGER NOT NULL DEFAULT 4,
  keep_monthly INTEGER NOT NULL DEFAULT 6,
  created_at INTEGER NOT NULL
);

CREATE TABLE backup_runs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id INTEGER NOT NULL REFERENCES backup_tasks(id) ON DELETE CASCADE,
  kind TEXT NOT NULL,              -- backup | merge | replace
  scheduled INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL,            -- running | ok | warning | failed | cancelled
  snapshot TEXT NOT NULL DEFAULT '',
  result TEXT NOT NULL DEFAULT '{}', -- JSON counters
  error TEXT NOT NULL DEFAULT '',
  started_at INTEGER NOT NULL,
  finished_at INTEGER
);
CREATE INDEX backup_runs_task ON backup_runs(task_id, id DESC);
