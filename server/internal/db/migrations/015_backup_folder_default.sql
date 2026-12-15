-- The default backup folder becomes "MobileBackup" (was "Mobile Backup"). Accounts whose stored
-- settings predate the backupFolder field keep the old folder, so their backups do not split
-- over two folders; everybody else already has the name stored.
UPDATE users SET settings = json_set(CASE WHEN json_valid(settings) THEN settings ELSE '{}' END, '$.backupFolder', 'Mobile Backup')
  WHERE json_extract(CASE WHEN json_valid(settings) THEN settings ELSE '{}' END, '$.backupFolder') IS NULL;
