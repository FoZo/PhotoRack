-- Locked & encrypted folders (vaults). The DB only knows that a vault exists, who owns it and
-- where it lives; names, content and keys are stored encrypted inside the vault directory.
CREATE TABLE vaults (
  id                INTEGER PRIMARY KEY AUTOINCREMENT,
  uid               TEXT    NOT NULL UNIQUE,                       -- id inside the vault descriptor
  owner_id          INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  path              TEXT    NOT NULL UNIQUE,                       -- real path: users/<owner>/...
  kdf               TEXT    NOT NULL,                              -- copy of the Argon2id parameters (JSON)
  auto_lock_minutes INTEGER NOT NULL DEFAULT 5,
  created_at        INTEGER NOT NULL,
  updated_at        INTEGER NOT NULL
);
CREATE INDEX vaults_owner ON vaults(owner_id);

-- Enrolled devices (the wrapped device keys themselves live in the vault descriptor).
CREATE TABLE vault_devices (
  id           TEXT    NOT NULL,
  vault_id     INTEGER NOT NULL REFERENCES vaults(id) ON DELETE CASCADE,
  name         TEXT    NOT NULL,
  created_at   INTEGER NOT NULL,
  last_used_at INTEGER,
  PRIMARY KEY (vault_id, id)
);
