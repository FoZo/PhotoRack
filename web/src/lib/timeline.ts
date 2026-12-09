import type { Bucket } from '../api/types'

export type ZoomLevel = 'years' | 'months' | 'days'
export const ZOOM_LEVELS: ZoomLevel[] = ['years', 'months', 'days']

/** One level closer to the photos (years -> months -> days). */
export function zoomIn(l: ZoomLevel): ZoomLevel {
  return l === 'years' ? 'months' : 'days'
}

/** One level further out (days -> months -> years). */
export function zoomOut(l: ZoomLevel): ZoomLevel {
  return l === 'days' ? 'months' : 'years'
}

export interface YearGroup {
  year: number
  count: number
  months: Bucket[]
}

/** Groups month buckets by year, newest year first; months inside a year keep their newest-first order. */
export function groupByYear(buckets: Bucket[]): YearGroup[] {
  const map = new Map<number, YearGroup>()
  for (const b of buckets) {
    const year = Number(b.month.slice(0, 4))
    if (!Number.isFinite(year)) continue
    const g = map.get(year) ?? { year, count: 0, months: [] }
    g.count += b.count
    g.months.push(b)
    map.set(year, g)
  }
  return [...map.values()].sort((a, b) => b.year - a.year)
}

export function monthsOfYear(buckets: Bucket[], year: number): Bucket[] {
  return buckets.filter((b) => b.month.startsWith(`${year}-`))
}

const pad = (n: number) => String(n).padStart(2, '0')

export function yearRange(year: number): { from: string; to: string } {
  return { from: `${year}-01-01`, to: `${year}-12-31` }
}

export function monthRange(month: string): { from: string; to: string } {
  const [y, m] = month.split('-').map(Number)
  const last = new Date(y, m, 0).getDate()
  return { from: `${y}-${pad(m)}-01`, to: `${y}-${pad(m)}-${pad(last)}` }
}
