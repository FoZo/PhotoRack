-- A password change writes the new KDF parameters here first, then the vault descriptor, and
-- finally promotes them to vaults.kdf. A crash in between leaves either state recognisable.
ALTER TABLE vaults ADD COLUMN kdf_pending TEXT;
