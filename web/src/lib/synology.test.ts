import { describe, expect, it } from 'vitest'
import { albumsByOwner, preselected } from './synology'

const albums = [
  { id: 1, owner: 'andreana', found: 8 },
  { id: 2, owner: 'Joro', found: 5 },
  { id: 3, owner: 'Joro', found: 0 },
]

describe('albums of an export', () => {
  it('ticks only the albums of the signed-in user, and lists them first', () => {
    const g = albumsByOwner(albums, { username: 'joro', displayName: 'Georgi' })
    expect(g.map((x) => [x.owner, x.mine])).toEqual([['Joro', true], ['andreana', false]])
    expect(preselected(g)).toEqual([2])
    expect(preselected(albumsByOwner(albums, { username: 'x', displayName: 'Andreana' }))).toEqual([1])
  })
  it('knows directory accounts', () => {
    expect(albumsByOwner([{ owner: 'HOME\\joro' }, { owner: 'joro@home.lan' }], { username: 'joro', displayName: '' }).every((g) => g.mine)).toBe(true)
  })
  it('ticks nothing when nobody matches, but everything of a single owner', () => {
    expect(preselected(albumsByOwner(albums, { username: 'x', displayName: '' }))).toEqual([])
    expect(preselected(albumsByOwner(albums.slice(1), { username: 'x', displayName: '' }))).toEqual([2])
  })
})
