-- Answers "has this user signed in from this address before" (new-address notifications).
CREATE INDEX audit_user ON audit(user_id, action, ip);
