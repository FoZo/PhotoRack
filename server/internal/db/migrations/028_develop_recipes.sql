-- RAW editor: each user's own recipes (named looks). The built-in ones are part of the web app.
CREATE TABLE develop_recipes (
  id INTEGER PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  settings TEXT NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (user_id, name)
);

-- Film looks (color tables) an administrator added, for all users. The built-in ones are in the program.
CREATE TABLE develop_films (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  data BLOB NOT NULL,          -- N*N*N*3 values of 16 bits, see develop.LUT
  updated_at INTEGER NOT NULL
);
