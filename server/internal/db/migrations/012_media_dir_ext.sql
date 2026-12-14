-- Lets "does this folder contain any file of the visible types" be answered from the index alone
-- (library.Filter.RawFallback).
CREATE INDEX media_dir_ext ON media(dir, ext);
