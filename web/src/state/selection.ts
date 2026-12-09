import { useSyncExternalStore } from 'react'
import type { Folder, Media, RightsObj } from '../api/types'
import { folderDragItem, mediaDragItem, type DragItem } from '../lib/dropTargets'
import { NO_RIGHTS } from '../lib/rights'
import { applyClick, toggleGroup, type ClickMods } from '../lib/selection'

/** Global selection store shared by every media grid (only one grid is active at a time). */
let items = new Map<number, Media>()
let anchor: number | null = null
let order: Media[] = []
let version = 0
/** Folder selection (Folders view): folders are selected together with media and can be dragged along. */
let folders = new Map<string, Folder>()
let folderAnchor: string | null = null
let folderOrder: Folder[] = []
let folderParentRights: RightsObj = NO_RIGHTS
/** Optional context of the active grid (inside an album, items can be removed from it). */
export interface SelectionContext {
  albumId: number
  canWrite: boolean
}
let context: SelectionContext | null = null
/** Set while a vault is open: the selection then refers to vault items and uses the vault API. */
export interface VaultSelection {
  id: number
  path: string
  /** False while an encrypt/decrypt job runs: no write actions. */
  writable: boolean
}
let vaultCtx: VaultSelection | null = null
const listeners = new Set<() => void>()

function emit() {
  version++
  for (const l of listeners) l()
}

function commit(ids: Set<number>, newAnchor: number | null, lookup: Map<number, Media>) {
  const next = new Map<number, Media>()
  for (const id of ids) {
    const m = lookup.get(id) ?? items.get(id)
    if (m) next.set(id, m)
  }
  items = next
  anchor = newAnchor
  emit()
}

export const selection = {
  setOrder(list: Media[]) {
    order = list
    // keep stored media objects fresh
    let changed = false
    if (items.size) {
      const byId = new Map(list.map((m) => [m.id, m]))
      for (const [id, m] of items) {
        const fresh = byId.get(id)
        if (fresh && fresh !== m) {
          items.set(id, fresh)
          changed = true
        }
      }
    }
    if (changed) emit()
  },
  click(media: Media, mods: ClickMods) {
    const lookup = new Map(order.map((m) => [m.id, m]))
    lookup.set(media.id, media)
    const s = applyClick({ ids: new Set(items.keys()), anchor }, order.map((m) => m.id), media.id, mods)
    commit(s.ids, s.anchor, lookup)
  },
  toggleGroup(group: Media[]) {
    const lookup = new Map(group.map((m) => [m.id, m]))
    const s = toggleGroup({ ids: new Set(items.keys()), anchor }, group.map((m) => m.id))
    commit(s.ids, s.anchor, lookup)
  },
  selectAll(list: Media[]) {
    commit(new Set(list.map((m) => m.id)), anchor, new Map(list.map((m) => [m.id, m])))
  },
  selectAllLoaded() {
    folders = new Map(folderOrder.map((f) => [f.path, f]))
    commit(new Set(order.map((m) => m.id)), anchor, new Map(order.map((m) => [m.id, m])))
  },
  /** Registers the selectable folders of the active listing and the caller's rights on their parent. */
  setFolders(list: Folder[], parentRights: RightsObj) {
    folderOrder = list
    folderParentRights = parentRights
    // folders that vanished from the listing (moved, deleted) leave the selection
    const byPath = new Map(list.map((f) => [f.path, f]))
    let next: Map<string, Folder> | null = null
    for (const [p, f] of folders) {
      const fresh = byPath.get(p)
      if (fresh !== f) {
        next ??= new Map(folders)
        if (fresh) next.set(p, fresh)
        else next.delete(p)
      }
    }
    if (next) folders = next
    emit()
  },
  clickFolder(folder: Folder, mods: ClickMods) {
    const s = applyClick({ ids: new Set(folders.keys()), anchor: folderAnchor }, folderOrder.map((f) => f.path), folder.path, mods)
    const lookup = new Map(folderOrder.map((f) => [f.path, f]))
    lookup.set(folder.path, folder)
    const next = new Map<string, Folder>()
    for (const p of s.ids) {
      const f = lookup.get(p) ?? folders.get(p)
      if (f) next.set(p, f)
    }
    folders = next
    folderAnchor = s.anchor
    emit()
  },
  /** Everything selected as drag/transfer items (media and folders together). */
  dragItems(): DragItem[] {
    const out: DragItem[] = []
    for (const f of folders.values()) {
      const d = folderDragItem(f, folderParentRights)
      if (d) out.push(d)
    }
    for (const m of items.values()) {
      const d = mediaDragItem(m)
      if (d) out.push(d)
    }
    return out
  },
  clear() {
    if (items.size === 0 && anchor === null && folders.size === 0) return
    items = new Map()
    anchor = null
    folders = new Map()
    folderAnchor = null
    emit()
  },
  remove(ids: number[]) {
    const next = new Map(items)
    for (const id of ids) next.delete(id)
    items = next
    emit()
  },
  setContext(c: SelectionContext | null) {
    if (c?.albumId === context?.albumId && c?.canWrite === context?.canWrite) return
    context = c
    emit()
  },
  setVault(v: VaultSelection | null) {
    if (v?.id === vaultCtx?.id && v?.writable === vaultCtx?.writable && v?.path === vaultCtx?.path) return
    vaultCtx = v
    emit()
  },
  get vault() {
    return vaultCtx
  },
  get items() {
    return [...items.values()]
  },
  get count() {
    return items.size + folders.size
  },
  get folders() {
    return [...folders.values()]
  },
  hasFolder(path: string) {
    return folders.has(path)
  },
  has(id: number) {
    return items.has(id)
  },
}

export function useSelection() {
  useSyncExternalStore(
    (cb) => {
      listeners.add(cb)
      return () => listeners.delete(cb)
    },
    () => version,
  )
  return {
    /** Media and folders together. */
    count: items.size + folders.size,
    items: [...items.values()],
    folders: [...folders.values()],
    context,
    vault: vaultCtx,
    has: (id: number) => items.has(id),
    hasFolder: (path: string) => folders.has(path),
    api: selection,
  }
}
