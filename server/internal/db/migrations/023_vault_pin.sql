-- Vault devices unlocked with a PIN or pattern: wrong tries are counted, and the device is
-- removed after too many (the PIN alone is short).
ALTER TABLE vault_devices ADD COLUMN pin INTEGER NOT NULL DEFAULT 0;
ALTER TABLE vault_devices ADD COLUMN pin_failures INTEGER NOT NULL DEFAULT 0;
