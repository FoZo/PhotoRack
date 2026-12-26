/**
 * Run on the Synology by an administrator (SSH). It only reads the database of Synology Photos and
 * writes one JSON object per file of an album; POST /albums/import reads these lines.
 */
export const SYNOLOGY_EXPORT =
  `sudo -u postgres psql synofoto -At -c "SELECT json_build_object('album', a.id, 'name', a.name, 'owner', (SELECT to_jsonb(o)->>'name' FROM user_info o WHERE o.id = a.id_user), 'created', a.create_time, 'item', u.id_item, 'major', u.is_major, 'folder', f.name, 'file', u.filename, 'size', u.filesize) FROM normal_album a JOIN many_item_has_many_normal_album m ON m.id_normal_album = a.id JOIN unit u ON u.id_item = m.id_item JOIN folder f ON f.id = u.id_folder ORDER BY a.id, m.sequence, u.id" > /tmp/photorack-albums.txt`

const account = (s: string) => s.replace(/^.*\\/, '').replace(/@.*$/, '').trim().toLowerCase()

/** The albums of the export by owner, the ones of the signed-in user first. */
export function albumsByOwner<A extends { owner: string }>(albums: A[], me: { username: string; displayName: string }): { owner: string; mine: boolean; albums: A[] }[] {
  const names = [me.username, me.displayName].map(account).filter(Boolean)
  const groups = new Map<string, A[]>()
  for (const a of albums) groups.set(a.owner, [...(groups.get(a.owner) ?? []), a])
  return [...groups]
    .map(([owner, list]) => ({ owner, mine: names.includes(account(owner)), albums: list }))
    .sort((a, b) => Number(b.mine) - Number(a.mine) || a.owner.localeCompare(b.owner))
}

/** What is ticked at first: one's own albums, or everything when the file has only one owner. */
export function preselected(groups: { mine: boolean; albums: { id: number; found: number }[] }[]): number[] {
  return groups.filter((g) => g.mine || groups.length === 1).flatMap((g) => g.albums.filter((a) => a.found > 0).map((a) => a.id))
}
