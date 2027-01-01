import { afterEach, expect, it, vi } from 'vitest'
import { uploads } from './upload'

afterEach(() => vi.unstubAllGlobals())

it('clears the list also when every file failed', async () => {
  vi.stubGlobal('fetch', vi.fn(async () => new Response(JSON.stringify({ error: { code: 'bad_request', message: 'no' } }), { status: 400, headers: { 'Content-Type': 'application/json' } })))
  const file = new File(['x'], 'a.jpg')
  uploads.enqueue([{ file, relativePath: 'a.jpg' }, { file, relativePath: 'b.jpg' }], '/personal', 'rename')
  await vi.waitFor(() => expect(uploads.items.map((i) => i.status)).toEqual(['error', 'error']))
  uploads.clearFinished()
  expect(uploads.items).toEqual([])
  expect(uploads.panelOpen).toBe(false)
})

it('sends canceled and failed files again with one click', async () => {
  let online = false
  vi.stubGlobal('fetch', vi.fn((_url: string, init?: RequestInit) => new Promise<Response>((resolve, reject) => {
    if (online) return resolve(new Response(JSON.stringify({ status: 'exists' }), { status: 200, headers: { 'Content-Type': 'application/json' } }))
    init?.signal?.addEventListener('abort', () => reject(new DOMException('aborted', 'AbortError')))
  })))
  const file = new File(['x'], 'a.jpg')
  uploads.enqueue(['a', 'b', 'c', 'd', 'e'].map((n) => ({ file, relativePath: `${n}.jpg` })), '/personal', 'rename')
  uploads.cancelAll()
  expect(uploads.totals).toMatchObject({ canceled: 5, activeCount: 0, count: 0 })
  await new Promise((r) => setTimeout(r, 0))

  online = true
  uploads.retryAll()
  expect(uploads.totals.canceled).toBe(5)
  uploads.retryAll(true)
  await vi.waitFor(() => expect(uploads.totals).toMatchObject({ done: 5, canceled: 0, failed: 0 }))
  uploads.clearFinished()
})
