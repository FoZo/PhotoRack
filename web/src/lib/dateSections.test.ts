import { describe, expect, it } from 'vitest'
import type { Media } from '../api/types'
import { dateSections } from './dateSections'

const m = (id: number, takenAt: string) => ({ id, takenAt }) as Media

describe('dateSections', () => {
  it('puts a month heading before its days, newest first', () => {
    const s = dateSections([m(1, '2025-04-12T15:00:00'), m(2, '2025-04-12T09:00:00'), m(3, '2025-04-03T10:00:00'), m(4, '2025-03-30T10:00:00')], 'en')
    expect(s.map((x) => `${x.level}:${x.items?.map((i) => i.id).join(',') ?? ''}`)).toEqual(['month:', 'day:1,2', 'day:3', 'month:', 'day:4'])
    expect(s[0].title).toBe('April 2025')
    expect(s[1].title).toBe('Saturday, April 12, 2025')
  })
  it('works oldest first and keeps keys unique when a day comes back', () => {
    const s = dateSections([m(1, '2025-03-30T10:00:00'), m(2, '2025-04-03T10:00:00'), m(3, '2025-03-30T11:00:00')], 'en')
    expect(s.map((x) => x.level).join(',')).toBe('month,day,month,day,month,day')
    expect(new Set(s.map((x) => x.key)).size).toBe(s.length)
  })
  it('is empty without media', () => {
    expect(dateSections([], 'en')).toEqual([])
  })
})
