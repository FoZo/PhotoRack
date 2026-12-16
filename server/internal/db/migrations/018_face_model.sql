-- Faces can be recognized with different models (SFace, ArcFace) whose embeddings cannot be
-- compared. Each face records the model of its embedding, each scan the model it was made with
-- (images with faces are scanned again when the ML service uses another model), and each user
-- the model their people were last grouped with (a change groups the faces again from scratch,
-- keeping names and manual assignments).
ALTER TABLE faces ADD COLUMN model TEXT NOT NULL DEFAULT 'sface';
ALTER TABLE face_scans ADD COLUMN model TEXT NOT NULL DEFAULT 'sface';
ALTER TABLE face_user_state ADD COLUMN model TEXT NOT NULL DEFAULT 'sface';
