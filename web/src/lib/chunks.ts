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

/** Splits candidates into accepted and skipped lists by supported extension set. */
export function filterSupported(items: Candidate[], supported: Set<string>): { accepted: Candidate[]; skipped: Candidate[] } {
  const accepted: Candidate[] = []
  const skipped: Candidate[] = []
  for (const it of items) {
    const base = it.file.name
    if (base.startsWith('.') || !supported.has(extOf(base))) skipped.push(it)
    else accepted.push(it)
  }
  return { accepted, skipped }
}
