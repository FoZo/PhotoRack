import { describe, expect, it } from 'vitest'
import { stripWindow } from './strip'

describe('stripWindow', () => {
  it('follows the scroll position', () => {
    expect(stripWindow(6800, 680, 68, 1000, 10)).toEqual({ start: 90, end: 120 })
  })
  it('stays inside the list at both ends', () => {
    expect(stripWindow(0, 680, 68, 1000, 10)).toEqual({ start: 0, end: 20 })
    expect(stripWindow(67320, 680, 68, 1000, 10)).toEqual({ start: 980, end: 1000 })
    expect(stripWindow(0, 680, 68, 3, 10)).toEqual({ start: 0, end: 3 })
  })
  it('gives a valid range when the list shrank under the scroll position', () => {
    const w = stripWindow(67320, 680, 68, 5, 10)
    expect(w.start).toBeLessThanOrEqual(w.end)
    expect(w.end).toBe(5)
  })
})
