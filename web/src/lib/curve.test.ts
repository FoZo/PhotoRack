import { describe, expect, it } from 'vitest'
import { IDENTITY, addPoint, isIdentity, movePoint, removePoint, sampleCurve } from './curve'

describe('tone curve', () => {
  it('is the identity with two diagonal points', () => {
    expect(isIdentity(IDENTITY)).toBe(true)
    expect(isIdentity([[0, 0], [0.5, 0.6], [1, 1]])).toBe(false)
    const s = sampleCurve(IDENTITY, 4)
    expect(s).toEqual([0, 0.25, 0.5, 0.75, 1])
  })

  it('passes through its points and stays monotone', () => {
    const pts: [number, number][] = [[0, 0], [0.25, 0.4], [1, 1]]
    const s = sampleCurve(pts, 100)
    expect(s[25]).toBeCloseTo(0.4, 3)
    for (let i = 1; i < s.length; i++) expect(s[i]).toBeGreaterThanOrEqual(s[i - 1])
  })

  it('adds, moves and removes points within limits', () => {
    const a = addPoint(IDENTITY, 0.5, 0.7)!
    expect(a.index).toBe(1)
    expect(a.pts).toEqual([[0, 0], [0.5, 0.7], [1, 1]])
    expect(addPoint(a.pts, 0.51, 0.5)).toBeNull() // too close to a point
    const m = movePoint(a.pts, 1, 2, -1)
    expect(m[1][0]).toBeLessThan(1)
    expect(m[1][1]).toBe(0)
    expect(movePoint(a.pts, 0, 0.3, 0.2)[0]).toEqual([0, 0.2]) // the end keeps its input
    expect(removePoint(a.pts, 1)).toEqual(IDENTITY)
    expect(removePoint(a.pts, 0)).toBe(a.pts)
  })
})
