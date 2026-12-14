-- Addresses and CIDR ranges an account may be used from, comma separated; empty = everywhere.
ALTER TABLE users ADD COLUMN allowed_ips TEXT NOT NULL DEFAULT '';
