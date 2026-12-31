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
