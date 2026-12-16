import type { Section } from '../components/MediaSections'
import type { Media } from '../api/types'

/** How the photos of a person are shown. */
export type PersonSort = 'newest' | 'oldest' | 'album' | 'folder'

export const PERSON_SORTS: PersonSort[] = ['newest', 'oldest', 'album', 'folder']

export interface AlbumRef {
  id: number
  name: string
}

/** A heading followed by its photos (the layout Memories uses); `verbatim` for names. */
function group(key: string, title: string, items: Media[], verbatim = true): Section[] {
  return [
    { key: `h:${key}`, title, level: 'month', verbatim, items: [], count: items.length },
    { key: `s:${key}`, level: 'plain', items, count: items.length },
  ]
}

/** Photos already in date order, under a heading per month. */
export function byMonth(media: Media[], locale: string): Section[] {
  const fmt = new Intl.DateTimeFormat(locale, { month: 'long', year: 'numeric', timeZone: 'UTC' })
  const out: Section[] = []
  let cur: Media[] = []
  let month = ''
  const flush = () => {
    if (!cur.length) return
    const [y, m] = month.split('-').map(Number)
    out.push(...group(month, Number.isFinite(y) && Number.isFinite(m) ? fmt.format(new Date(Date.UTC(y, m - 1, 1))) : month, cur, false))
    cur = []
  }
  for (const it of media) {
    const m = it.takenAt.slice(0, 7)
    if (m !== month) {
      flush()
      month = m
    }
    cur.push(it)
  }
  flush()
  return out
}

/**
 * One heading per album (by name), with the photos in it; a photo in two albums is in both.
 * Photos in no album come last, under `none`.
 */
export function byAlbum(media: Media[], albums: Record<string, AlbumRef[]>, none: string, locale: string): Section[] {
  const groups = new Map<number, { name: string; items: Media[] }>()
  const loose: Media[] = []
  for (const it of media) {
    const in_ = albums[String(it.id)] ?? []
    if (!in_.length) loose.push(it)
    for (const a of in_) {
      const g = groups.get(a.id) ?? { name: a.name, items: [] }
      g.items.push(it)
      groups.set(a.id, g)
    }
  }
  const coll = new Intl.Collator(locale, { sensitivity: 'base', numeric: true })
  const out = [...groups.entries()].sort((a, b) => coll.compare(a[1].name, b[1].name) || a[0] - b[0]).flatMap(([id, g]) => group(`a${id}`, g.name, g.items))
  if (loose.length) out.push(...group('none', none, loose))
  return out
}

/** One heading per folder (by path), with the photos in it. Photos reachable only through an album come last, under `none`. */
export function byFolder(media: Media[], none: string, locale: string): Section[] {
  const groups = new Map<string, Media[]>()
  const loose: Media[] = []
  for (const it of media) {
    if (!it.path) {
      loose.push(it)
      continue
    }
    const dir = it.path.slice(0, it.path.lastIndexOf('/')) || '/'
    const g = groups.get(dir)
    if (g) g.push(it)
    else groups.set(dir, [it])
  }
  const coll = new Intl.Collator(locale, { sensitivity: 'base', numeric: true })
  const out = [...groups.entries()].sort((a, b) => coll.compare(a[0], b[0])).flatMap(([dir, items]) => group(`f${dir}`, dir, items))
  if (loose.length) out.push(...group('none', none, loose))
  return out
}
