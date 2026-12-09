import type { Permission, Right, RightsObj } from '../api/types'

export const RIGHTS: Right[] = ['read', 'create', 'edit', 'move', 'delete', 'share']

export type PresetKey = 'none' | 'viewer' | 'contributor' | 'editor' | 'manager'
export const PRESET_KEYS: PresetKey[] = ['none', 'viewer', 'contributor', 'editor', 'manager']

export const PRESETS: Record<PresetKey, Right[]> = {
  none: [],
  viewer: ['read'],
  contributor: ['read', 'create'],
  editor: ['read', 'create', 'edit', 'move'],
  manager: ['read', 'create', 'edit', 'move', 'delete', 'share'],
}

export const NO_RIGHTS: RightsObj = { read: false, create: false, edit: false, move: false, delete: false, share: false }
export const ALL_RIGHTS: RightsObj = { read: true, create: true, edit: true, move: true, delete: true, share: true }

/** Every non-empty set implies read; the result is ordered canonically and free of duplicates. */
export function normalizeRights(list: Iterable<Right>): Right[] {
  const set = new Set(list)
  if (set.size > 0) set.add('read')
  return RIGHTS.filter((r) => set.has(r))
}

export function rightsToObj(list: Iterable<Right>): RightsObj {
  const set = new Set(normalizeRights(list))
  return { read: set.has('read'), create: set.has('create'), edit: set.has('edit'), move: set.has('move'), delete: set.has('delete'), share: set.has('share') }
}

export function objToRights(o: Partial<RightsObj>): Right[] {
  return RIGHTS.filter((r) => o[r])
}

/**
 * Effective rights of an item. The `rights` object is authoritative; the legacy `permission`
 * summary is only used when an older server omits it.
 */
export function rightsOf(x: { rights?: RightsObj | null; permission?: Permission } | null | undefined): RightsObj {
  if (!x) return NO_RIGHTS
  if (x.rights) return x.rights
  if (x.permission === 'write') return ALL_RIGHTS
  if (x.permission === 'read') return { ...NO_RIGHTS, read: true }
  return NO_RIGHTS
}

/**
 * Preset matching the given set, or 'custom'. With allowShare=false the share right is ignored, which
 * is how rights of shares of personal folders are compared (share is never grantable there).
 */
export function presetOf(list: Iterable<Right>, allowShare = true): PresetKey | 'custom' {
  const set = normalizeRights(list).filter((r) => allowShare || r !== 'share')
  for (const key of PRESET_KEYS) {
    const p = PRESETS[key].filter((r) => allowShare || r !== 'share')
    if (p.length === set.length && p.every((r) => set.includes(r))) return key
  }
  return 'custom'
}

export function presetRights(key: PresetKey, allowShare = true): Right[] {
  return PRESETS[key].filter((r) => allowShare || r !== 'share')
}

/** Toggles one right in a set, keeping the "non-empty implies read" invariant. */
export function toggleRight(list: Right[], right: Right, on: boolean): Right[] {
  const set = new Set(list)
  if (on) set.add(right)
  else {
    set.delete(right)
    // dropping read drops everything (a non-empty set always contains read)
    if (right === 'read') set.clear()
  }
  return normalizeRights(set)
}

/** What each right unlocks in the UI. Mirrors the operation table in ARCHITECTURE.md. */
export interface Actions {
  view: boolean
  upload: boolean
  newFolder: boolean
  rename: boolean
  /** Moving out of this folder; the destination additionally needs `create`. */
  move: boolean
  /** Copying out of this folder; the destination additionally needs `create`. */
  copy: boolean
  remove: boolean
  editOverwrite: boolean
  editCopy: boolean
  changeDate: boolean
  share: boolean
  publicLink: boolean
}

export function actionsFor(r: RightsObj): Actions {
  return {
    view: r.read,
    upload: r.create,
    newFolder: r.create,
    rename: r.move,
    move: r.move,
    copy: r.read,
    remove: r.delete,
    editOverwrite: r.edit,
    editCopy: r.create,
    changeDate: r.edit,
    share: r.share,
    publicLink: r.share,
  }
}

/** Whether items can be dropped into a folder with these rights (copy needs create; move needs create too). */
export function canDropInto(dest: RightsObj, sources: RightsObj[], copy: boolean): boolean {
  if (!dest.create) return false
  return copy ? sources.every((s) => s.read) : sources.every((s) => s.move)
}

/** Intersection helper for bulk actions: an action is only offered when every item allows it. */
export function everyRight(items: { rights?: RightsObj | null; permission?: Permission }[], right: Right): boolean {
  return items.length > 0 && items.every((m) => rightsOf(m)[right])
}
