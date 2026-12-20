import { describe, expect, it } from 'vitest'
import { holdWakeLock } from './wakeLock'

// A fake page with a wake lock API that counts requests and can hide or show the page.
function fakePage(refuse = false) {
  const locks: { released: boolean; release(): Promise<void> }[] = []
  let listener: (() => void) | null = null
  const doc = {
    visibilityState: 'visible',
    addEventListener: (_: string, fn: () => void) => { listener = fn },
    removeEventListener: () => { listener = null },
  }
  const nav = {
    wakeLock: {
      request: async () => {
        if (refuse) throw new Error('NotAllowedError')
        const l = { released: false, release: async () => { l.released = true } }
        locks.push(l)
        return l
      },
    },
  }
  const flush = () => new Promise((r) => setTimeout(r, 0))
  return { doc, nav, locks, flush, fire: () => listener?.(), hasListener: () => listener !== null }
}

describe('wake lock', () => {
  it('holds the screen on and lets go when released', async () => {
    const p = fakePage()
    const release = holdWakeLock(p.nav, p.doc)
    await p.flush()
    expect(p.locks).toHaveLength(1)
    release()
    expect(p.locks[0].released).toBe(true)
    expect(p.hasListener()).toBe(false)
  })
  it('asks again when the page is shown after the browser dropped the lock', async () => {
    const p = fakePage()
    const release = holdWakeLock(p.nav, p.doc)
    await p.flush()
    p.locks[0].released = true // the browser drops it while the page is hidden
    p.doc.visibilityState = 'hidden'
    p.fire()
    await p.flush()
    expect(p.locks).toHaveLength(1)
    p.doc.visibilityState = 'visible'
    p.fire()
    await p.flush()
    expect(p.locks).toHaveLength(2)
    p.fire() // still held: no new request
    await p.flush()
    expect(p.locks).toHaveLength(2)
    release()
  })
  it('releases a lock that arrives after the slideshow stopped', async () => {
    const p = fakePage()
    const release = holdWakeLock(p.nav, p.doc)
    release()
    await p.flush()
    expect(p.locks).toHaveLength(1)
    expect(p.locks[0].released).toBe(true)
  })
  it('does nothing without the API or when refused', async () => {
    expect(() => holdWakeLock({}, fakePage().doc)()).not.toThrow()
    const p = fakePage(true)
    const release = holdWakeLock(p.nav, p.doc)
    await p.flush()
    release()
    expect(p.locks).toHaveLength(0)
  })
})
