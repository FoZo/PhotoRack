import { beforeEach, describe, expect, it, vi } from 'vitest'
import {
  CACHE_KEY, CACHE_TTL_MS, FAILURE_TTL_MS, RELEASES_API_URL, RELEASES_PAGE_URL, checkLatestRelease, compareSemver, isNewer, notesToBlocks,
  parseSemver, resetReleaseCache, safeReleaseUrl, type KV,
} from './release'

function store(): KV & { data: Map<string, string> } {
  const data = new Map<string, string>()
  return { data, getItem: (k) => data.get(k) ?? null, setItem: (k, v) => void data.set(k, v) }
}

const body = (tag: string, extra: Record<string, unknown> = {}) => ({
  tag_name: tag, name: `PhotoRack ${tag}`, body: '## Added\n- Thing', html_url: `https://github.com/FoZo/PhotoRack/releases/tag/${tag}`, published_at: '2026-01-01T00:00:00Z', ...extra,
})
const respond = (status: number, json?: unknown) => vi.fn(async () => new Response(json === undefined ? null : JSON.stringify(json), { status })) as unknown as typeof fetch

beforeEach(() => resetReleaseCache())

describe('semver', () => {
  it('parses', () => {
    expect(parseSemver('v1.2.3')).toEqual({ major: 1, minor: 2, patch: 3, pre: [] })
    expect(parseSemver('1.2.3-rc.1+build5')?.pre).toEqual(['rc', '1'])
    expect(parseSemver('dev')).toBeNull()
    expect(parseSemver('1.2')).toBeNull()
    expect(parseSemver('1.2.3.4')).toBeNull()
  })
  it('compares numerically, not lexically', () => {
    expect(compareSemver('1.10.0', '1.9.9')).toBeGreaterThan(0)
    expect(compareSemver('1.3.0', 'v1.3.0')).toBe(0)
    expect(compareSemver('2.0.0', '1.99.99')).toBeGreaterThan(0)
    expect(compareSemver('1.3.1', '1.3.0')).toBeGreaterThan(0)
    expect(compareSemver('x', '1.0.0')).toBeNull()
  })
  it('orders pre-releases below the release', () => {
    expect(compareSemver('1.4.0-rc.1', '1.4.0')).toBeLessThan(0)
    expect(compareSemver('1.4.0-rc.2', '1.4.0-rc.10')).toBeLessThan(0)
    expect(compareSemver('1.4.0-alpha', '1.4.0-alpha.1')).toBeLessThan(0)
    expect(compareSemver('1.4.0-alpha', '1.4.0-1')).toBeGreaterThan(0)
  })
  it('isNewer', () => {
    expect(isNewer('1.4.0', '1.3.0')).toBe(true)
    expect(isNewer('1.3.0', '1.3.0')).toBe(false)
    expect(isNewer('1.2.0', '1.3.0')).toBe(false)
    expect(isNewer('1.4.0', 'dev')).toBe(false)
  })
})

describe('checkLatestRelease', () => {
  it('fetches without credentials or referrer and caches for 12 hours', async () => {
    const st = store(), f = respond(200, body('v1.4.0'))
    let t = 1_000_000
    const a = await checkLatestRelease({ fetchFn: f, storage: st, now: () => t })
    expect(a.status).toBe('ok')
    expect(a.release?.version).toBe('1.4.0')
    const call = (f as unknown as ReturnType<typeof vi.fn>).mock.calls[0]
    expect(call[0]).toBe(RELEASES_API_URL)
    expect(call[1]).toMatchObject({ credentials: 'omit', referrerPolicy: 'no-referrer' })
    expect(call[1].headers.Authorization).toBeUndefined()
    // memory cache
    t += CACHE_TTL_MS - 1000
    await checkLatestRelease({ fetchFn: f, storage: st, now: () => t })
    expect(f).toHaveBeenCalledTimes(1)
    // localStorage cache survives a reload (memory gone)
    resetReleaseCache()
    const b = await checkLatestRelease({ fetchFn: f, storage: st, now: () => t })
    expect(f).toHaveBeenCalledTimes(1)
    expect(b.release?.version).toBe('1.4.0')
    // expired
    t += 2000
    resetReleaseCache()
    await checkLatestRelease({ fetchFn: f, storage: st, now: () => t })
    expect(f).toHaveBeenCalledTimes(2)
  })
  it('force bypasses the cache', async () => {
    const st = store(), f = respond(200, body('v1.4.0'))
    await checkLatestRelease({ fetchFn: f, storage: st })
    await checkLatestRelease({ fetchFn: f, storage: st, force: true })
    expect(f).toHaveBeenCalledTimes(2)
  })
  it('handles the rate limit and keeps the last good release', async () => {
    const st = store()
    let t = 5_000_000
    await checkLatestRelease({ fetchFn: respond(200, body('v1.4.0')), storage: st, now: () => t })
    t += CACHE_TTL_MS + 1
    const limited = respond(403, { message: 'API rate limit exceeded' })
    const r = await checkLatestRelease({ fetchFn: limited, storage: st, now: () => t })
    expect(r.status).toBe('rate_limited')
    expect(r.release?.version).toBe('1.4.0')
    // not retried on every call
    t += FAILURE_TTL_MS - 1000
    await checkLatestRelease({ fetchFn: limited, storage: st, now: () => t })
    expect(limited).toHaveBeenCalledTimes(1)
    t += 2000
    await checkLatestRelease({ fetchFn: limited, storage: st, now: () => t })
    expect(limited).toHaveBeenCalledTimes(2)
  })
  it('handles offline', async () => {
    const f = vi.fn(async () => { throw new TypeError('Failed to fetch') }) as unknown as typeof fetch
    const r = await checkLatestRelease({ fetchFn: f, storage: store() })
    expect(r).toMatchObject({ status: 'offline', release: null })
  })
  it('404 means no release yet, junk is an error, drafts are ignored', async () => {
    expect((await checkLatestRelease({ fetchFn: respond(404), storage: null })).release).toBeNull()
    resetReleaseCache()
    expect((await checkLatestRelease({ fetchFn: respond(200, { tag_name: 'nightly' }), storage: null })).status).toBe('error')
    resetReleaseCache()
    expect((await checkLatestRelease({ fetchFn: respond(200, body('v9.0.0', { draft: true })), storage: null })).status).toBe('error')
  })
  it('ignores a tampered cache entry', async () => {
    const st = store()
    st.setItem(CACHE_KEY, JSON.stringify({ status: 'ok', checkedAt: Date.now(), release: { version: '<script>' } }))
    const f = respond(200, body('v1.4.0'))
    const r = await checkLatestRelease({ fetchFn: f, storage: st })
    expect(f).toHaveBeenCalledTimes(1)
    expect(r.release?.version).toBe('1.4.0')
  })
})

describe('safe rendering helpers', () => {
  it('only links into the repository', () => {
    expect(safeReleaseUrl('https://github.com/FoZo/PhotoRack/releases/tag/v1.4.0')).toContain('/releases/tag/v1.4.0')
    expect(safeReleaseUrl('https://evil.example/FoZo/PhotoRack/')).toBe(RELEASES_PAGE_URL)
    expect(safeReleaseUrl('javascript:alert(1)')).toBe(RELEASES_PAGE_URL)
    expect(safeReleaseUrl(undefined)).toBe(RELEASES_PAGE_URL)
  })
  it('turns markdown into plain blocks and strips tags', () => {
    const b = notesToBlocks('## Added\n- **Bold** [link](http://x) <img src=x onerror=alert(1)>\n\nSome text\nmore\n```\ncode <b>\n```')
    expect(b[0]).toEqual({ kind: 'h', text: 'Added' })
    expect(b[1]).toEqual({ kind: 'li', text: 'Bold link' })
    expect(b[2]).toEqual({ kind: 'p', text: 'Some text more' })
    expect(JSON.stringify(b)).not.toContain('onerror')
    expect(notesToBlocks('x'.repeat(10)).length).toBe(1)
  })
})
