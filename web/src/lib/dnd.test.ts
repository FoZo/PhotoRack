import { describe, expect, it } from 'vitest'
import type { Folder, Media } from '../api/types'
import { canUploadInto, folderDragItem, isRealFolder, isSameOrInside, isVirtualPath, mediaDragItem, planItems, validateDrop, type DragItem, type DropDest } from './dropTargets'
import { ALL_RIGHTS, NO_RIGHTS, rightsToObj } from './rights'
import { conflictsOf, mergeResults, undoPlan } from '../state/transfer'

const folder = (path: string, extra: Partial<Folder> = {}): Folder => ({
  path,
  name: path.split('/').pop() ?? '',
  itemCount: 0,
  folderCount: 0,
  coverId: null,
  coverThumbVersion: null,
  modifiedAt: '',
  permission: 'write',
  shared: false,
  rights: ALL_RIGHTS,
  ...extra,
})
const dirItem = (path: string, over: Partial<DragItem> = {}): DragItem => ({ path, name: path.split('/').pop() ?? '', isDir: true, canMove: true, canRead: true, canDelete: true, ...over })
const fileItem = (path: string, over: Partial<DragItem> = {}): DragItem => ({ ...dirItem(path, over), isDir: false })
const dest = (path: string, over: Partial<DropDest> = {}): DropDest => ({ path, rights: ALL_RIGHTS, ...over })

describe('path helpers', () => {
  it('recognises virtual roots and real folders', () => {
    expect(isVirtualPath('/')).toBe(true)
    expect(isVirtualPath('/with-me')).toBe(true)
    expect(isVirtualPath('/personal')).toBe(false)
    expect(isRealFolder('/personal')).toBe(false)
    expect(isRealFolder('/personal/Trips')).toBe(true)
    expect(isRealFolder('/with-me/Alice')).toBe(false)
    expect(isRealFolder('/with-me/Alice/Trips')).toBe(true)
  })
  it('detects descendants without matching name prefixes', () => {
    expect(isSameOrInside('/personal/A', '/personal/A')).toBe(true)
    expect(isSameOrInside('/personal/A/B', '/personal/A')).toBe(true)
    expect(isSameOrInside('/personal/AB', '/personal/A')).toBe(false)
  })
})

describe('drag items', () => {
  it('folders need move on the parent and read on themselves', () => {
    const parent = rightsToObj(['read', 'create', 'move'])
    const f = folderDragItem(folder('/personal/Trips', { rights: rightsToObj(['read']) }), parent)
    expect(f).toMatchObject({ isDir: true, canMove: true, canRead: true, canDelete: false })
    const ro = folderDragItem(folder('/personal/Trips'), rightsToObj(['read']))
    expect(ro?.canMove).toBe(false)
    expect(ro?.canRead).toBe(true)
  })
  it('share roots, top level spaces and traverse-only folders cannot be dragged', () => {
    expect(folderDragItem(folder('/personal'), ALL_RIGHTS)).toBeNull()
    expect(folderDragItem(folder('/with-me/Alice'), ALL_RIGHTS)).toBeNull()
    expect(folderDragItem(folder('/shared/X', { permission: 'none', rights: NO_RIGHTS }), ALL_RIGHTS)).toBeNull()
  })
  it('media use the rights of their containing folder and need a path', () => {
    const m = { id: 1, path: '/personal/A/1.jpg', name: '1.jpg', rights: rightsToObj(['read', 'move']) } as Media
    expect(mediaDragItem(m)).toMatchObject({ isDir: false, canMove: true, canRead: true, canDelete: false })
    expect(mediaDragItem({ ...m, path: null })).toBeNull()
  })
})

describe('drop validation', () => {
  const trips = dirItem('/personal/Trips')
  it('accepts a folder dropped on an unrelated writable folder', () => {
    const r = validateDrop([trips], dest('/personal/Family'), false)
    expect(r).toEqual({ ok: true, items: [trips] })
  })
  it('refuses the folder itself and its descendants', () => {
    expect(validateDrop([trips], dest('/personal/Trips'), false)).toEqual({ ok: false, reason: 'self' })
    expect(validateDrop([trips], dest('/personal/Trips/2024/Alps'), false)).toEqual({ ok: false, reason: 'descendant' })
    expect(validateDrop([trips], dest('/personal/Trips/2024'), true)).toEqual({ ok: false, reason: 'descendant' })
    // a sibling whose name merely starts the same is fine
    expect(validateDrop([trips], dest('/personal/Trips2'), false).ok).toBe(true)
  })
  it('refuses a move into the current parent but allows a copy there', () => {
    expect(validateDrop([trips], dest('/personal'), false)).toEqual({ ok: false, reason: 'sameParent' })
    expect(validateDrop([trips], dest('/personal'), true).ok).toBe(true)
  })
  it('drops no-op items of a mixed batch instead of refusing it', () => {
    const a = fileItem('/personal/Trips/1.jpg')
    const b = fileItem('/personal/Family/2.jpg')
    const r = validateDrop([a, b], dest('/personal/Trips'), false)
    expect(r).toEqual({ ok: true, items: [b] })
  })
  it('requires create on the destination', () => {
    expect(validateDrop([trips], dest('/shared/X', { rights: rightsToObj(['read']) }), false)).toEqual({ ok: false, reason: 'noCreate' })
  })
  it('requires move for moves and read for copies', () => {
    const noMove = dirItem('/shared/X/Y', { canMove: false })
    expect(validateDrop([noMove], dest('/personal/A'), false)).toEqual({ ok: false, reason: 'noMove' })
    expect(validateDrop([noMove], dest('/personal/A'), true).ok).toBe(true)
    const noRead = dirItem('/shared/X/Z', { canRead: false })
    expect(validateDrop([noRead], dest('/personal/A'), true)).toEqual({ ok: false, reason: 'noRead' })
  })
  it('refuses traverse-only folders and virtual roots', () => {
    expect(validateDrop([trips], dest('/shared/T', { traverseOnly: true, rights: NO_RIGHTS }), false)).toEqual({ ok: false, reason: 'traverseOnly' })
    expect(validateDrop([trips], dest('/'), false)).toEqual({ ok: false, reason: 'virtualRoot' })
    expect(validateDrop([trips], dest('/with-me'), false)).toEqual({ ok: false, reason: 'virtualRoot' })
  })
  it('refuses an empty drag', () => {
    expect(validateDrop([], dest('/personal/A'), false)).toEqual({ ok: false, reason: 'empty' })
  })
  it('structural check alone (pickers, paste) ignores rights', () => {
    expect(planItems([trips], '/personal/Trips/2024', false)).toEqual({ ok: false, reason: 'descendant' })
    expect(planItems([trips], '/personal/Family', false).ok).toBe(true)
  })
})

describe('OS file drops', () => {
  it('need create on a real, non traverse-only destination', () => {
    expect(canUploadInto(dest('/personal/A'))).toBe(true)
    expect(canUploadInto(dest('/personal/A', { rights: rightsToObj(['read']) }))).toBe(false)
    expect(canUploadInto(dest('/personal/A', { traverseOnly: true }))).toBe(false)
    expect(canUploadInto(dest('/'))).toBe(false)
  })
})

describe('undo plan with folders', () => {
  it('moves folders and files back to the parent they came from', () => {
    const plan = undoPlan([
      { path: '/personal/A/Trips', newPath: '/personal/B/Trips' },
      { path: '/personal/A/1.jpg', newPath: '/personal/B/1.jpg' },
      { path: '/personal/C/Pets', newPath: '/personal/B/Pets (1)' },
    ])
    expect(plan.get('/personal/A')).toEqual(['/personal/B/Trips', '/personal/B/1.jpg'])
    expect(plan.get('/personal/C')).toEqual(['/personal/B/Pets (1)'])
  })
  it('skips failures, skipped conflicts and items that did not move', () => {
    const plan = undoPlan([
      { path: '/personal/A/X', error: 'no', errorCode: 'forbidden' } as never,
      { path: '/personal/A/Y', newPath: '/personal/A/Y' },
      { path: '/personal/A/Z' },
    ])
    expect(plan.size).toBe(0)
  })
  it('puts items from the top level of a space back there', () => {
    const plan = undoPlan([{ path: '/personal/Trips', newPath: '/personal/A/Trips' }])
    expect(plan.get('/personal')).toEqual(['/personal/A/Trips'])
  })
})

describe('conflict handling', () => {
  const first = [
    { path: '/a/1', newPath: '/d/1' },
    { path: '/a/2', error: 'skipped', errorCode: 'conflict' },
    { path: '/a/3', error: 'x', errorCode: 'forbidden' },
  ]
  it('finds the collisions of the skip pass', () => {
    expect(conflictsOf(first).map((r) => r.path)).toEqual(['/a/2'])
  })
  it('replaces only the colliding results with the second pass', () => {
    const merged = mergeResults(first, [{ path: '/a/2', newPath: '/d/2 (1)' }])
    expect(merged.map((r) => r.newPath ?? r.errorCode)).toEqual(['/d/1', '/d/2 (1)', 'forbidden'])
  })
})
