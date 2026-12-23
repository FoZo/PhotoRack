-- Speed limit of a backup task in MiB/s, for copying and for restoring; 0 = none.
ALTER TABLE backup_tasks ADD COLUMN limit_mb INTEGER NOT NULL DEFAULT 0;
