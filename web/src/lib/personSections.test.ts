import { describe, expect, it } from 'vitest'
import type { Media } from '../api/types'
import { byAlbum, byFolder, byMonth } from './personSections'

const m = (id: number, takenAt: string, path: string | null = `/shared/x/${id}.jpg`) => ({ id, takenAt, path }) as Media

const shape = (s: ReturnType<typeof byMonth>) => s.map((x) => (x.level === 'plain' ? x.items?.map((i) => i.id) : x.title))

describe('person sections', () => {
  it('groups by month in the given order', () => {
    const s = byMonth([m(1, '2024-07-03T10:00:00Z'), m(2, '2024-07-01T10:00:00Z'), m(3, '2023-12-31T23:00:00Z')], 'en')
    // every month heading is a mark of the date scrubber
    expect(s.filter((x) => x.scrub).map((x) => [x.scrub!.year, x.scrub!.month])).toEqual([[2024, 7], [2023, 12]])
    expect(shape(s)).toEqual(['July 2024', [1, 2], 'December 2023', [3]])
  })

  it('groups by album, a photo in two albums in both, the rest last', () => {
    const media = [m(1, '2024-01-01T00:00:00Z'), m(2, '2023-01-01T00:00:00Z'), m(3, '2022-01-01T00:00:00Z')]
    const albums = { '1': [{ id: 9, name: 'summer' }, { id: 4, name: 'Beach' }], '2': [{ id: 9, name: 'summer' }], '3': [] }
    expect(shape(byAlbum(media, albums, 'No album', 'en'))).toEqual(['Beach', [1], 'summer', [1, 2], 'No album', [3]])
  })

  it('groups by folder, items only reachable through albums last', () => {
    const media = [m(1, '2024-01-01T00:00:00Z', '/shared/b/1.jpg'), m(2, '2023-01-01T00:00:00Z', null), m(3, '2022-01-01T00:00:00Z', '/shared/a/3.jpg'), m(4, '2021-01-01T00:00:00Z', '/shared/b/4.jpg')]
    expect(shape(byFolder(media, 'No folder', 'en'))).toEqual(['/shared/a', [3], '/shared/b', [1, 4], 'No folder', [2]])
  })

  it('orders the groups by date or size', () => {
    const media = [
      m(1, '2024-05-01T00:00:00Z', '/s/b/1.jpg'),
      m(2, '2023-05-01T00:00:00Z', '/s/a/2.jpg'),
      m(3, '2022-05-01T00:00:00Z', '/s/b/3.jpg'),
      m(4, '2021-05-01T00:00:00Z', '/s/c/4.jpg'),
    ]
    expect(shape(byFolder(media, '-', 'en', 'newest'))).toEqual(['/s/b', [1, 3], '/s/a', [2], '/s/c', [4]])
    expect(shape(byFolder(media, '-', 'en', 'oldest'))).toEqual(['/s/c', [4], '/s/b', [3, 1], '/s/a', [2]])
    expect(shape(byFolder(media, '-', 'en', 'count'))).toEqual(['/s/b', [1, 3], '/s/a', [2], '/s/c', [4]])
    expect(shape(byFolder(media, '-', 'en', 'name'))).toEqual(['/s/a', [2], '/s/b', [1, 3], '/s/c', [4]])
  })
})
