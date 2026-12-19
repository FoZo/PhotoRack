import { describe, expect, it } from 'vitest'
import { addDot, dotAt, forgetPin, loadPin, patternSecret, savePin, validPattern, validPin } from './vaultPin'

class Mem implements Storage {
  m = new Map<string, string>()
  get length() { return this.m.size }
  clear() { this.m.clear() }
  getItem(k: string) { return this.m.get(k) ?? null }
  key(i: number) { return [...this.m.keys()][i] ?? null }
  removeItem(k: string) { this.m.delete(k) }
  setItem(k: string, v: string) { this.m.set(k, v) }
}

describe('vault PIN', () => {
  it('validates PINs and patterns', () => {
    expect(validPin('1234')).toBe(true)
    expect(validPin('123')).toBe(false)
    expect(validPin('12a4')).toBe(false)
    expect(validPattern([0, 1, 2, 5])).toBe(true)
    expect(validPattern([0, 1, 2])).toBe(false)
    expect(validPattern([0, 1, 1, 2])).toBe(false)
    expect(patternSecret([6, 4, 2, 5])).toBe('P6425')
  })
  it('joins the dot passed over, like the app', () => {
    expect([0, 2, 8].reduce(addDot, [] as number[])).toEqual([0, 1, 2, 5, 8])
    expect([0, 8].reduce(addDot, [] as number[])).toEqual([0, 4, 8])
    expect([1, 0].reduce(addDot, [] as number[])).toEqual([1, 0])
    expect([4, 0, 8].reduce(addDot, [] as number[])).toEqual([4, 0, 8])
  })
  it('finds the dot under a point', () => {
    expect(dotAt(40, 40, 240)).toBe(0)
    expect(dotAt(200, 200, 240)).toBe(8)
    expect(dotAt(80, 80, 240)).toBeNull()
  })
  it('keeps the key per user and vault', () => {
    const s = new Mem()
    savePin(1, 3, { deviceId: 'd_1', deviceKey: 'K', kind: 'pattern' }, s)
    expect(loadPin(1, 3, s)).toEqual({ deviceId: 'd_1', deviceKey: 'K', kind: 'pattern' })
    expect(loadPin(2, 3, s)).toBeNull()
    forgetPin(1, 3, s)
    expect(loadPin(1, 3, s)).toBeNull()
  })
})
