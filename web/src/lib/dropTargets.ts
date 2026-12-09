import type { Folder, Media, RightsObj } from '../api/types'
import { parentPath } from './format'
import { rightsOf } from './rights'

/** One thing being dragged, copied or cut: a media file or a folder, with the rights the caller has over it. */
export interface DragItem {
  path: string
  name: string
  isDir: boolean
  /** Caller may move it away: `move` on the containing folder. */
  canMove: boolean
  /** Caller may copy it: `read` on the item. */
  canRead: boolean
  /** Caller may delete it: `delete` on the containing folder. */
  canDelete: boolean
  /** Media id for files (lets a single file be downloaded directly instead of as a ZIP). */
  mediaId?: number
}

/** Destination of a drop (folder card, tree node, breadcrumb, picker). */
export interface DropDest {
  path: string
  rights: RightsObj
  /** Traverse-only folder (permission "none"): visible on the way to something else, but not usable. */
  traverseOnly?: boolean
}

export type DropReason = 'empty' | 'virtualRoot' | 'traverseOnly' | 'noCreate' | 'self' | 'descendant' | 'sameParent' | 'noMove' | 'noRead'

export type DropCheck = { ok: true; items: DragItem[] } | { ok: false; reason: DropReason }

/** Roots that only list other folders; nothing can be moved or uploaded into them. */
export function isVirtualPath(p: string): boolean {
  return p === '/' || p === '/with-me' || p === '/users' || p === ''
}

function depth(p: string) {
  return p.split('/').filter(Boolean).length
}

/** Folder entries that are virtual roots or share roots can neither be renamed, moved nor deleted. */
export function isRealFolder(path: string): boolean {
  const d = depth(path)
  // /with-me/<share> and /users/<name> are roots of someone else's space, not ordinary folders
  return path.startsWith('/with-me/') || path.startsWith('/users/') ? d >= 3 : d >= 2
}

/** True when `path` is `ancestor` itself or lies below it. */
export function isSameOrInside(path: string, ancestor: string): boolean {
  return path === ancestor || path.startsWith(ancestor === '/' ? '/' : `${ancestor}/`)
}

export function mediaDragItem(m: Media): DragItem | null {
  if (!m.path) return null
  const r = rightsOf(m)
  return { path: m.path, name: m.name, isDir: false, canMove: r.move, canRead: r.read, canDelete: r.delete, mediaId: m.id }
}

/**
 * Drag item for a folder. Like the server, moving or deleting needs the right on the parent folder plus
 * `read` on the folder itself; copying needs `read` on the folder itself. Virtual roots, share roots and traverse-only folders cannot be dragged at all.
 */
export function folderDragItem(f: Folder, parentRights: RightsObj): DragItem | null {
  // vault roots are managed through their own menu, never moved, copied or deleted as plain folders
  if (!isRealFolder(f.path) || f.permission === 'none' || f.vault) return null
  const own = rightsOf(f)
  return { path: f.path, name: f.name, isDir: true, canMove: parentRights.move && own.read, canRead: own.read, canDelete: parentRights.delete && own.read }
}

/**
 * Structural check shared by drops, pickers and paste: self/descendant targets are refused outright;
 * for a move, items that already live in the destination are dropped from the result.
 */
export function planItems(items: DragItem[], destPath: string, copy: boolean): DropCheck {
  if (items.length === 0) return { ok: false, reason: 'empty' }
  for (const it of items) {
    if (!it.isDir) continue
    if (it.path === destPath) return { ok: false, reason: 'self' }
    if (isSameOrInside(destPath, it.path)) return { ok: false, reason: 'descendant' }
  }
  const eff = copy ? items : items.filter((it) => parentPath(it.path) !== destPath)
  if (eff.length === 0) return { ok: false, reason: 'sameParent' }
  return { ok: true, items: eff }
}

/** Whether files from the operating system may be uploaded into this destination. */
export function canUploadInto(dest: DropDest): boolean {
  return !isVirtualPath(dest.path) && !dest.traverseOnly && dest.rights.create
}

/** Full validation of dropping `items` on `dest` (copy = Ctrl/Alt held). */
export function validateDrop(items: DragItem[], dest: DropDest, copy: boolean): DropCheck {
  if (items.length === 0) return { ok: false, reason: 'empty' }
  if (isVirtualPath(dest.path)) return { ok: false, reason: 'virtualRoot' }
  if (dest.traverseOnly) return { ok: false, reason: 'traverseOnly' }
  if (!dest.rights.create) return { ok: false, reason: 'noCreate' }
  const plan = planItems(items, dest.path, copy)
  if (!plan.ok) return plan
  if (copy ? plan.items.some((i) => !i.canRead) : plan.items.some((i) => !i.canMove)) return { ok: false, reason: copy ? 'noRead' : 'noMove' }
  return plan
}
