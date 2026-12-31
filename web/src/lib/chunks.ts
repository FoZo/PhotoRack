export interface Chunk {
  start: number
  end: number // inclusive
}

/** Splits [offset, size) into chunks of at most chunkSize bytes. */
export function planChunks(size: number, chunkSize: number, offset = 0): Chunk[] {
  const out: Chunk[] = []
  if (chunkSize <= 0) return out
  for (let s = offset; s < size; s += chunkSize) {
    out.push({ start: s, end: Math.min(s + chunkSize, size) - 1 })
  }
  return out
}

export function contentRange(c: Chunk, total: number): string {
  return `bytes ${c.start}-${c.end}/${total}`
}

export function extOf(name: string): string {
  const i = name.lastIndexOf('.')
  return i < 0 ? '' : name.slice(i + 1).toLowerCase()
}

export interface Candidate {
  file: File
  relativePath: string
}

/** Folders the server never shows (system folders of a NAS or of Windows); hidden ones start with a dot. */
const SYSTEM_DIRS = new Set(['@eadir', '#recycle', '$recycle.bin', 'lost+found'])

/**
 * The path a file gets on the server, or null for a file to leave out. The server keeps names with a
 * leading dot for itself: a hidden folder chosen by the user (`.trip`) is uploaded as `trip`, while
 * hidden and system folders inside a chosen one (`.thumbnails`, `@eaDir`) are left out.
 */
export function uploadPath(relativePath: string): string | null {
  const parts = relativePath.split('/')
  const name = parts.pop() ?? ''
  const dirs: string[] = []
  for (const [i, part] of parts.entries()) {
    if (i > 0 && part.startsWith('.')) return null
    const dir = part.replace(/^\.+/, '').replace(/[. ]+$/, '')
    if (!dir || SYSTEM_DIRS.has(dir.toLowerCase())) return null
    dirs.push(dir)
  }
  return [...dirs, name].join('/')
}

/** Splits candidates into accepted and skipped lists by supported extension set. */
export function filterSupported(items: Candidate[], supported: Set<string>): { accepted: Candidate[]; skipped: Candidate[] } {
  const accepted: Candidate[] = []
  const skipped: Candidate[] = []
  for (const it of items) {
    const base = it.file.name
    const path = uploadPath(it.relativePath)
    if (path === null || base.startsWith('.') || !supported.has(extOf(base))) skipped.push(it)
    else accepted.push({ ...it, relativePath: path })
  }
  return { accepted, skipped }
}
