import type { Media } from '../api/types'
import type { Section } from '../components/MediaSections'
import { dayKey } from './format'

/**
 * Groups a list already sorted by date (either direction) under a heading per month and a
 * smaller one per day, as in the timeline. Used by folders sorted by date.
 */
export function dateSections(media: Media[], locale: string): Section[] {
  const monthFmt = new Intl.DateTimeFormat(locale, { month: 'long', year: 'numeric' })
  const dayFmt = new Intl.DateTimeFormat(locale, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })
  const out: Section[] = []
  const used = new Set<string>()
  // a month or day that comes back (input not quite in order) gets its own key: keys stay unique
  const uniq = (k: string) => {
    const key = used.has(k) ? `${k}:${out.length}` : k
    used.add(key)
    return key
  }
  let month = ''
  let day = ''
  let cur: Media[] = []
  const flush = () => {
    if (cur.length) out.push({ key: uniq(`d:${day}`), title: dayFmt.format(new Date(cur[0].takenAt)), level: 'day', items: cur, count: cur.length })
    cur = []
  }
  for (const m of media) {
    const d = dayKey(m.takenAt)
    if (d !== day || d.slice(0, 7) !== month) {
      flush()
      if (d.slice(0, 7) !== month) {
        month = d.slice(0, 7)
        out.push({ key: uniq(`m:${month}`), title: monthFmt.format(new Date(m.takenAt)), level: 'month', items: [], count: 0 })
      }
      day = d
    }
    cur.push(m)
  }
  flush()
  return out
}
