/**
 * Run on the Synology by an administrator (SSH). It only reads the database of Synology Photos and
 * writes one JSON object per file of an album; POST /albums/import reads these lines.
 */
export const SYNOLOGY_EXPORT =
  `sudo -u postgres psql synofoto -At -c "SELECT json_build_object('album', a.id, 'name', a.name, 'owner', (SELECT to_jsonb(o)->>'name' FROM user_info o WHERE o.id = a.id_user), 'created', a.create_time, 'item', u.id_item, 'major', u.is_major, 'folder', f.name, 'file', u.filename, 'size', u.filesize) FROM normal_album a JOIN many_item_has_many_normal_album m ON m.id_normal_album = a.id JOIN unit u ON u.id_item = m.id_item JOIN folder f ON f.id = u.id_folder ORDER BY a.id, m.sequence, u.id" > /tmp/photorack-albums.txt`
