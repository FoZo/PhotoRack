-- Pairs of people a user marked as different persons: they are not suggested as possibly the same
-- person again. a < b.
CREATE TABLE people_not_same (
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  a INTEGER NOT NULL REFERENCES people(id) ON DELETE CASCADE,
  b INTEGER NOT NULL REFERENCES people(id) ON DELETE CASCADE,
  PRIMARY KEY (user_id, a, b)
);
