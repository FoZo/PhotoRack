import type { Candidate } from './chunks'

interface FsEntry {
  isFile: boolean
  isDirectory: boolean
  name: string
  fullPath: string
  file?: (ok: (f: File) => void, err: (e: unknown) => void) => void
  createReader?: () => { readEntries: (ok: (e: FsEntry[]) => void, err: (e: unknown) => void) => void }
}

async function walk(entry: FsEntry, out: Candidate[]): Promise<void> {
  if (entry.isFile && entry.file) {
    const f = entry.file
    const file = await new Promise<File>((ok, err) => f.call(entry, ok, err))
    out.push({ file, relativePath: entry.fullPath.replace(/^\/+/, '') })
  } else if (entry.isDirectory && entry.createReader) {
    const reader = entry.createReader()
    for (;;) {
      const batch = await new Promise<FsEntry[]>((ok, err) => reader.readEntries(ok, err))
      if (batch.length === 0) break
      for (const e of batch) await walk(e, out)
    }
  }
}

/** Collects files (and folder contents with their relative paths) from a drop event. */
export async function collectFromDataTransfer(dt: DataTransfer): Promise<Candidate[]> {
  const out: Candidate[] = []
  const entries: FsEntry[] = []
  const plain: File[] = []
  // entries must be grabbed synchronously, before the first await
  for (const item of Array.from(dt.items)) {
    if (item.kind !== 'file') continue
    const getEntry = (item as DataTransferItem & { webkitGetAsEntry?: () => FsEntry | null }).webkitGetAsEntry
    const entry = getEntry ? getEntry.call(item) : null
    if (entry) entries.push(entry)
    else {
      const f = item.getAsFile()
      if (f) plain.push(f)
    }
  }
  for (const e of entries) {
    try {
      await walk(e, out)
    } catch {
      /* unreadable entry is skipped */
    }
  }
  for (const f of plain) out.push({ file: f, relativePath: f.name })
  return out
}

export function collectFromInput(files: FileList | null): Candidate[] {
  if (!files) return []
  return Array.from(files).map((file) => ({
    file,
    relativePath: (file as File & { webkitRelativePath?: string }).webkitRelativePath || file.name,
  }))
}
