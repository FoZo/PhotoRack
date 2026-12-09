-- ACL rules of trashed folders. Moving a shared folder to the trash detaches its rules from
-- the live rule table and parks them here, so that a restore (possibly under a new name such
-- as "X (1)") re-applies them and the restored folder never becomes more open than it was.
CREATE TABLE trash_rules (
  trash_id     TEXT    NOT NULL,
  suffix       TEXT    NOT NULL,          -- '' for the trashed folder itself, else '/sub/dir'
  subject_type TEXT    NOT NULL CHECK (subject_type IN ('user','group')),
  subject_id   INTEGER NOT NULL,
  rights       INTEGER NOT NULL,
  PRIMARY KEY (trash_id, suffix, subject_type, subject_id)
);

CREATE TRIGGER trash_rules_cleanup AFTER DELETE ON trash BEGIN
  DELETE FROM trash_rules WHERE trash_id = OLD.id;
END;
