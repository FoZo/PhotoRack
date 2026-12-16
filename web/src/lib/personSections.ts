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
function group(key: string, title: string, items: Media[], verbatim = true, scrub?: Section['scrub']): Section[] {
  return [
    { key: `h:${key}`, title, level: 'month', verbatim, items: [], count: items.length, scrub },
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
    const ok = Number.isFinite(y) && Number.isFinite(m)
    const title = ok ? fmt.format(new Date(Date.UTC(y, m - 1, 1))) : month
    // The month is also a mark of the date scrubber.
    out.push(...group(month, title, cur, false, ok ? { year: y, month: m, label: title } : undefined))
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

/** How the albums or folders are ordered. */
export type GroupOrder = 'name' | 'newest' | 'oldest' | 'count'

export const GROUP_ORDERS: GroupOrder[] = ['name', 'newest', 'oldest', 'count']

interface Group {
  key: string
  title: string
  items: Media[] // newest first
}

/** Orders the groups (ties by title); with 'oldest' also the photos in each group. */
function ordered(groups: Group[], order: GroupOrder, locale: string): Group[] {
  const coll = new Intl.Collator(locale, { sensitivity: 'base', numeric: true })
  const newest = (g: Group) => g.items[0]?.takenAt ?? ''
  const oldest = (g: Group) => g.items[g.items.length - 1]?.takenAt ?? ''
  const cmp: Record<GroupOrder, (a: Group, b: Group) => number> = {
    name: () => 0,
    newest: (a, b) => newest(b).localeCompare(newest(a)),
    oldest: (a, b) => oldest(a).localeCompare(oldest(b)),
    count: (a, b) => b.items.length - a.items.length,
  }
  const out = [...groups].sort((a, b) => cmp[order](a, b) || coll.compare(a.title, b.title) || a.key.localeCompare(b.key))
  return order === 'oldest' ? out.map((g) => ({ ...g, items: [...g.items].reverse() })) : out
}

function sections(groups: Group[], loose: Media[], none: string, order: GroupOrder, locale: string): Section[] {
  const out = ordered(groups, order, locale).flatMap((g) => group(g.key, g.title, g.items))
  if (loose.length) out.push(...group('none', none, order === 'oldest' ? [...loose].reverse() : loose))
  return out
}

/**
 * One heading per album, with the photos in it (`media` newest first); a photo in two albums is in
 * both. Photos in no album come last, under `none`.
 */
export function byAlbum(media: Media[], albums: Record<string, AlbumRef[]>, none: string, locale: string, order: GroupOrder = 'name'): Section[] {
  const groups = new Map<number, Group>()
  const loose: Media[] = []
  for (const it of media) {
    const in_ = albums[String(it.id)] ?? []
    if (!in_.length) loose.push(it)
    for (const a of in_) {
      const g = groups.get(a.id) ?? { key: `a${a.id}`, title: a.name, items: [] }
      g.items.push(it)
      groups.set(a.id, g)
    }
  }
  return sections([...groups.values()], loose, none, order, locale)
}

/** One heading per folder, with the photos in it (`media` newest first). Photos reachable only through an album come last, under `none`. */
export function byFolder(media: Media[], none: string, locale: string, order: GroupOrder = 'name'): Section[] {
  const groups = new Map<string, Group>()
  const loose: Media[] = []
  for (const it of media) {
    if (!it.path) {
      loose.push(it)
      continue
    }
    const dir = it.path.slice(0, it.path.lastIndexOf('/')) || '/'
    const g = groups.get(dir)
    if (g) g.items.push(it)
    else groups.set(dir, { key: `f${dir}`, title: dir, items: [it] })
  }
  return sections([...groups.values()], loose, none, order, locale)
}
