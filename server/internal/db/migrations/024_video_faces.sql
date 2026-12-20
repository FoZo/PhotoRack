-- Faces found in videos: the moment (ms from the start) of the frame the face was found in, so
-- its crop is cut from that frame. NULL for photos.
ALTER TABLE faces ADD COLUMN frame_ms INTEGER;
