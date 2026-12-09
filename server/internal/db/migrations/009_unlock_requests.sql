-- Requests from the CLI ("user unlock <name>") that a running server clears the in-memory
-- login lockout state of a username; the server consumes the rows.
CREATE TABLE unlock_requests (
  username TEXT PRIMARY KEY,
  at       INTEGER NOT NULL
);
