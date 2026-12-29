import { useSyncExternalStore } from 'react'
import { api, originalQuery, type MediaUrls } from '../api/api'
import type { Media, Vault, VaultItem } from '../api/types'
import { ALL_RIGHTS } from '../lib/rights'

/**
 * Client-side view of vault sessions: when each vault was unlocked and when the server last saw
 * activity for it (drives the "locks in m:ss" indicator), plus the surrogate numeric ids that let the
 * normal media grid and lightbox display vault items (whose ids are strings).
 */
const unlockedAt = new Map<number, number>()
const lastActivity = new Map<number, number>()
let version = 0
const listeners = new Set<() => void>()
function emit() {
  version++
  for (const l of listeners) l()
}

export const vaultSession = {
  /** A successful call below /vaults/{id}: the server's idle timer was reset. */
  touch(id: number) {
    const now = Date.now()
    if (!unlockedAt.has(id)) unlockedAt.set(id, now)
    lastActivity.set(id, now)
    emit()
  },
  markUnlocked(id: number) {
    const now = Date.now()
    unlockedAt.set(id, now)
    lastActivity.set(id, now)
    emit()
  },
  markLocked(id: number) {
    unlockedAt.delete(id)
    lastActivity.delete(id)
    emit()
  },
  clearAll() {
    unlockedAt.clear()
    lastActivity.clear()
    ids.clear()
    rev.clear()
    emit()
  },
  unlockedAt: (id: number) => unlockedAt.get(id),
  lastActivity: (id: number) => lastActivity.get(id),
}

export function useVaultActivity(id: number | null): { unlockedAt: number; lastActivity: number } | null {
  useSyncExternalStore(
    (cb) => {
      listeners.add(cb)
      return () => listeners.delete(cb)
    },
    () => version,
  )
  if (id === null) return null
  const u = unlockedAt.get(id)
  const a = lastActivity.get(id)
  return u !== undefined && a !== undefined ? { unlockedAt: u, lastActivity: a } : null
}

// ---- surrogate ids ----
const ids = new Map<string, number>()
const rev = new Map<number, { vaultId: number; itemId: string }>()
/** Surrogate ids are negative so they can never collide with real media ids in caches. */
let nextId = -1

function surrogate(vaultId: number, itemId: string): number {
  const key = `${vaultId}:${itemId}`
  let n = ids.get(key)
  if (n === undefined) {
    n = nextId--
    ids.set(key, n)
    rev.set(n, { vaultId, itemId })
  }
  return n
}

/** String item id behind a surrogate media id. */
export function vaultItemId(mediaId: number): string | undefined {
  return rev.get(mediaId)?.itemId
}

/** Presents a vault item as a Media so that the shared grid and lightbox can show it. */
export function vaultMedia(item: VaultItem): Media {
  return {
    id: surrogate(item.vaultId, item.id),
    path: item.path,
    name: item.name,
    type: item.type,
    ext: item.ext,
    category: item.category,
    mime: item.mime,
    size: item.size,
    width: item.width,
    height: item.height,
    durationMs: item.durationMs,
    takenAt: item.takenAt,
    modifiedAt: item.modifiedAt,
    favorite: false,
    hasRaw: false,
    rawId: null,
    thumbVersion: item.thumbVersion,
    permission: 'write',
    rights: ALL_RIGHTS,
  }
}

/** Media URL builder for one vault. Nothing here is cached by the app; the server sends no-store. */
export function vaultUrls(vaultId: number): MediaUrls {
  const base = `/api/v1/vaults/${vaultId}/items`
  const iid = (id: number) => encodeURIComponent(vaultItemId(id) ?? '')
  return {
    thumb: (m, size) => `${base}/${iid(m.id)}/thumb/${size}?v=${encodeURIComponent(m.thumbVersion)}`,
    original: (m, download) => `${base}/${iid(m.id)}/original${originalQuery(m, download)}`,
    playback: (id, direct, quality) => api.vaultPlayback(vaultId, vaultItemId(id) ?? '', direct, quality),
  }
}

/** Drops every cached query that may hold vault content (listings, details, playback info). */
export function purgeVaultQueries(qc: import('@tanstack/react-query').QueryClient, vaultId?: number) {
  qc.removeQueries({
    predicate: (q) => {
      const [a, b] = q.queryKey as [unknown, unknown, ...unknown[]]
      if (a === 'vault') return vaultId === undefined || b === vaultId
      if ((a === 'media' || a === 'playback') && typeof b === 'number' && b < 0) return vaultId === undefined || rev.get(b)?.vaultId === vaultId
      return false
    },
  })
}

export function vaultKey(v: Pick<Vault, 'id'>) {
  return ['vault', v.id] as const
}
