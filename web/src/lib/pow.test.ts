import { describe, expect, it } from 'vitest'
import { sha256Head, solvePow } from './pow'

describe('proof of work', () => {
  it('matches SHA-256 for every length of a single block', async () => {
    for (let n = 0; n <= 55; n++) {
      const s = 'photorack-abcdefghijklmnopqrstuvwxyz:0123456789_ABCDEFGHIJ'.slice(0, n)
      const want = new DataView(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s))).getUint32(0)
      expect(sha256Head(s)).toBe(want)
    }
    expect(() => sha256Head('x'.repeat(56))).toThrow()
  })
  it('finds the numbers the server expects (same vector as pow_test.go)', async () => {
    const a = await solvePow({ salt: 'photorack-vector', expires: 1, bits: 12, count: 3, sig: 's' })
    expect(a.nonces).toEqual([5216, 721, 678])
    expect(a.sig).toBe('s')
  })
  it('refuses a challenge that would never end', async () => {
    await expect(solvePow({ salt: 'x', expires: 1, bits: 30, count: 1, sig: '' })).rejects.toThrow()
  })
})
