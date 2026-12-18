-- Two-step verification by e-mail: the address the sign-in codes are sent to; empty = not used.
-- An account uses either the authenticator app (totp_enabled) or e-mail, never both.
ALTER TABLE users ADD COLUMN mfa_email TEXT NOT NULL DEFAULT '';
