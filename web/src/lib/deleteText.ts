/** Splits a delete/move selection into folder and file counts. */
export function countEntries(entries: { isDir: boolean }[]): { folders: number; files: number } {
  const folders = entries.filter((e) => e.isDir).length
  return { folders, files: entries.length - folders }
}
