import { afterEach, expect, it, vi } from 'vitest'
import { api } from './api'

afterEach(() => vi.unstubAllGlobals())

const answer = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
const paths = Array.from({ length: 25 }, (_, i) => `/personal/${i}.jpg`)

function server(failAt?: number) {
  const groups: number[] = []
  vi.stubGlobal('fetch', vi.fn(async (_u: string, init: RequestInit) => {
    const sent = (JSON.parse(String(init.body)) as { paths: string[] }).paths
    groups.push(sent.length)
    if (groups.length === failAt) return answer(423, { error: { code: 'vault_locked', message: 'locked' } })
    return answer(200, { results: sent.map((path) => ({ path, newPath: path })) })
  }))
  return groups
}

it('sends a large selection to a vault in small groups', async () => {
  const groups = server()
  const { results } = await api.vaultImport(7, paths, 'copy')
  expect(groups).toEqual([10, 10, 5])
  expect(results.map((r) => r.path)).toEqual(paths)
})

it('reports the files not done when a later group fails', async () => {
  server(2)
  const { results } = await api.vaultImport(7, paths, 'copy')
  expect(results.filter((r) => r.error).map((r) => r.path)).toEqual(paths.slice(10))
  expect(results[24].errorCode).toBe('vault_locked')
})

it('fails as a whole when the first group fails', async () => {
  server(1)
  await expect(api.vaultImport(7, paths, 'copy')).rejects.toMatchObject({ code: 'vault_locked' })
})
