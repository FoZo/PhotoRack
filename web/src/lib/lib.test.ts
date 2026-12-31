import { describe, expect, it } from 'vitest'
import { justify, estimateSectionHeight } from './justify'
import { applyClick, rangeBetween, toggleGroup } from './selection'
import { composeTransforms, cropToOp, dragRect, fitRatio, normalizeTransforms } from './crop'
import { groupByYear, monthRange, monthsOfYear, yearRange, zoomIn, zoomOut } from './timeline'
import { actionsFor, canDropInto, normalizeRights, objToRights, presetOf, presetRights, rightsOf, rightsToObj, toggleRight, ALL_RIGHTS, NO_RIGHTS } from './rights'
import { undoPlan } from '../state/transfer'
import { contentRange, filterSupported, planChunks, uploadPath } from './chunks'
import { canAlbumFolder, canFavoriteFolder, toAlbumSource } from './folderActions'

const ALL_RIGHTS_OBJ = { read: true, create: true, edit: true, move: true, delete: true, share: true }

describe('justify', () => {
  it('fills full rows exactly to the width', () => {
    const rows = justify(Array(20).fill(1.5), 1000, 200, 4)
    for (const r of rows.slice(0, -1)) {
      const total = r.widths.reduce((a, b) => a + b, 0) + 4 * (r.widths.length - 1)
      expect(Math.abs(total - 1000)).toBeLessThan(0.5)
    }
  })
  it('does not stretch the last row', () => {
    const rows = justify([1.5, 1.5], 1000, 200, 4)
    expect(rows).toHaveLength(1)
    expect(rows[0].height).toBe(200)
  })
  it('covers every item exactly once', () => {
    const rows = justify([1, 2, 0.5, 1.7, 1.3, 0.8, 2.2], 600, 150, 4)
    expect(rows.reduce((n, r) => n + (r.end - r.start), 0)).toBe(7)
  })
  it('handles bad aspects and empty input', () => {
    expect(justify([], 500, 100, 2)).toEqual([])
    expect(justify([NaN, 0], 500, 100, 2).length).toBeGreaterThan(0)
  })
  it('estimates height', () => {
    expect(estimateSectionHeight(0, 1000, 200, 4)).toBe(0)
    expect(estimateSectionHeight(100, 1000, 200, 4)).toBeGreaterThan(200)
  })
})

describe('selection', () => {
  const order = [1, 2, 3, 4, 5, 6]
  it('computes ranges in both directions', () => {
    expect(rangeBetween(order, 2, 4)).toEqual([2, 3, 4])
    expect(rangeBetween(order, 5, 3)).toEqual([3, 4, 5])
  })
  it('toggles and extends with shift', () => {
    let s = applyClick({ ids: new Set<number>(), anchor: null }, order, 2, { shift: false, toggle: true })
    expect([...s.ids]).toEqual([2])
    s = applyClick(s, order, 5, { shift: true, toggle: false })
    expect([...s.ids].sort()).toEqual([2, 3, 4, 5])
    s = applyClick(s, order, 3, { shift: false, toggle: true })
    expect(s.ids.has(3)).toBe(false)
  })
  it('toggles a group', () => {
    let s = toggleGroup({ ids: new Set([1]), anchor: null }, [1, 2, 3])
    expect([...s.ids].sort()).toEqual([1, 2, 3])
    s = toggleGroup(s, [1, 2, 3])
    expect(s.ids.size).toBe(0)
  })
})

describe('crop math', () => {
  it('fits a preset ratio centered', () => {
    const r = fitRatio(1, 1.5) // square in a 3:2 image
    expect(r.h).toBeCloseTo(1)
    expect(r.w).toBeCloseTo(1 / 1.5)
    expect(r.x).toBeCloseTo((1 - r.w) / 2)
  })
  it('keeps the ratio while dragging a corner and stays inside', () => {
    const start = fitRatio(16 / 9, 1.5)
    const r = dragRect(start, 'se', 0.3, 0.3, 16 / 9, 1.5)
    expect((r.w * 1.5) / r.h).toBeCloseTo(16 / 9, 3)
    expect(r.x + r.w).toBeLessThanOrEqual(1.0001)
    expect(r.y + r.h).toBeLessThanOrEqual(1.0001)
  })
  it('moves within bounds', () => {
    const r = dragRect({ x: 0.2, y: 0.2, w: 0.5, h: 0.5 }, 'move', 5, -5, 0, 1)
    expect(r).toEqual({ x: 0.5, y: 0, w: 0.5, h: 0.5 })
  })
  it('free drag enforces minimum size', () => {
    const r = dragRect({ x: 0.2, y: 0.2, w: 0.5, h: 0.5 }, 'e', -2, 0, 0, 1)
    expect(r.w).toBeGreaterThan(0)
  })
  it('emits no crop op for the full image', () => {
    expect(cropToOp({ x: 0, y: 0, w: 1, h: 1 })).toBeNull()
    expect(cropToOp({ x: 0.1, y: 0.2, w: 0.5, h: 0.5 })).toMatchObject({ op: 'crop', x: 0.1, y: 0.2 })
  })
  it('normalizes transform history', () => {
    const n = normalizeTransforms([
      { op: 'rotate', degrees: 90 }, { op: 'rotate', degrees: 270 },
      { op: 'flip', direction: 'horizontal' }, { op: 'flip', direction: 'horizontal' },
      { op: 'rotate', degrees: 90 },
    ])
    expect(n).toEqual([{ op: 'rotate', degrees: 90 }])
  })
  it('composes matrices', () => {
    expect(composeTransforms([{ op: 'rotate', degrees: 180 }])).toEqual([-1, 0, 0, -1].map((v) => v + 0))
    const m = composeTransforms([{ op: 'rotate', degrees: 90 }])
    expect(m[0]).toBe(0)
  })
})

describe('upload chunking', () => {
  it('plans chunks with a short tail', () => {
    const c = planChunks(10, 4)
    expect(c).toEqual([{ start: 0, end: 3 }, { start: 4, end: 7 }, { start: 8, end: 9 }])
    expect(contentRange(c[2], 10)).toBe('bytes 8-9/10')
  })
  it('resumes from an offset and handles empty files', () => {
    expect(planChunks(10, 4, 8)).toEqual([{ start: 8, end: 9 }])
    expect(planChunks(0, 4)).toEqual([])
  })
  it('filters unsupported extensions', () => {
    const mk = (n: string) => ({ file: new File([''], n), relativePath: n })
    const r = filterSupported([mk('a.JPG'), mk('b.pdf'), mk('.hidden.jpg'), mk('noext')], new Set(['jpg']))
    expect(r.accepted).toHaveLength(1)
    expect(r.skipped).toHaveLength(3)
  })
  it('uploads a hidden folder under a name the server takes', () => {
    expect(uploadPath('a.jpg')).toBe('a.jpg')
    expect(uploadPath('.opa/P1.JPG')).toBe('opa/P1.JPG')
    expect(uploadPath('..x/Day 1. /b.jpg')).toBe('x/Day 1/b.jpg')
    expect(uploadPath('trip/.thumbnails/a.jpg')).toBeNull()
    expect(uploadPath('trip/@eaDir/a.jpg')).toBeNull()
    expect(uploadPath('.../a.jpg')).toBeNull()
    const f = (p: string) => ({ file: new File([''], 'a.jpg'), relativePath: p })
    const r = filterSupported([f('.opa/a.jpg'), f('.opa/.cache/a.jpg')], new Set(['jpg']))
    expect(r.accepted.map((x) => x.relativePath)).toEqual(['opa/a.jpg'])
    expect(r.skipped.map((x) => x.relativePath)).toEqual(['.opa/.cache/a.jpg'])
  })
})

describe('rights', () => {
  it('maps rights to actions', () => {
    const a = actionsFor(rightsToObj(['read', 'create']))
    expect(a.upload && a.newFolder && a.view && a.copy && a.editCopy).toBe(true)
    expect(a.rename || a.move || a.remove || a.editOverwrite || a.changeDate || a.share).toBe(false)
    const m = actionsFor(ALL_RIGHTS)
    expect(Object.values(m).every(Boolean)).toBe(true)
    expect(Object.values(actionsFor(NO_RIGHTS)).some(Boolean)).toBe(false)
  })
  it('falls back to the legacy permission when rights are missing', () => {
    expect(rightsOf({ permission: 'write' })).toEqual(ALL_RIGHTS)
    expect(rightsOf({ permission: 'read' }).read).toBe(true)
    expect(rightsOf({ permission: 'read' }).edit).toBe(false)
    expect(rightsOf({ permission: 'none' })).toEqual(NO_RIGHTS)
    expect(rightsOf({ permission: 'write', rights: { ...NO_RIGHTS, read: true } }).create).toBe(false)
  })
  it('checks drop targets', () => {
    const dest = rightsToObj(['read', 'create'])
    expect(canDropInto(dest, [rightsToObj(['read', 'move'])], false)).toBe(true)
    expect(canDropInto(dest, [rightsToObj(['read'])], false)).toBe(false)
    expect(canDropInto(dest, [rightsToObj(['read'])], true)).toBe(true)
    expect(canDropInto(rightsToObj(['read']), [ALL_RIGHTS], true)).toBe(false)
  })
})

describe('acl presets', () => {
  it('maps presets to rights and back', () => {
    for (const k of ['none', 'viewer', 'contributor', 'editor', 'manager'] as const) {
      expect(presetOf(presetRights(k))).toBe(k)
    }
    expect(presetRights('viewer')).toEqual(['read'])
    expect(presetRights('editor')).toEqual(['read', 'create', 'edit', 'move'])
  })
  it('detects custom sets and implies read', () => {
    expect(presetOf(['read', 'delete'])).toBe('custom')
    expect(presetOf(['create'])).toBe('contributor')
    expect(normalizeRights(['delete'])).toEqual(['read', 'delete'])
    expect(normalizeRights([])).toEqual([])
  })
  it('ignores the share right for shares of personal folders', () => {
    expect(presetOf(['read', 'create', 'edit', 'move', 'delete'], false)).toBe('manager')
    expect(presetOf(['read', 'create', 'edit', 'move', 'delete'], true)).toBe('custom')
    expect(presetRights('manager', false)).not.toContain('share')
  })
  it('toggles rights keeping the invariants', () => {
    expect(toggleRight([], 'edit', true)).toEqual(['read', 'edit'])
    expect(toggleRight(['read', 'edit'], 'read', false)).toEqual([])
    expect(toggleRight(['read', 'create'], 'create', false)).toEqual(['read'])
    expect(objToRights(rightsToObj(['move']))).toEqual(['read', 'move'])
  })
})

describe('timeline zoom', () => {
  const buckets = [
    { month: '2024-07', count: 5 },
    { month: '2024-02', count: 3 },
    { month: '2023-12', count: 10 },
  ]
  it('groups months by year, newest first', () => {
    const g = groupByYear(buckets)
    expect(g.map((x) => [x.year, x.count])).toEqual([[2024, 8], [2023, 10]])
    expect(g[0].months.map((b) => b.month)).toEqual(['2024-07', '2024-02'])
    expect(monthsOfYear(buckets, 2023)).toHaveLength(1)
  })
  it('steps between levels and clamps at the ends', () => {
    expect(zoomIn('years')).toBe('months')
    expect(zoomIn('months')).toBe('days')
    expect(zoomIn('days')).toBe('days')
    expect(zoomOut('days')).toBe('months')
    expect(zoomOut('years')).toBe('years')
  })
  it('builds date ranges', () => {
    expect(yearRange(2024)).toEqual({ from: '2024-01-01', to: '2024-12-31' })
    expect(monthRange('2024-02')).toEqual({ from: '2024-02-01', to: '2024-02-29' })
  })
})

describe('move undo plan', () => {
  it('groups moved items by their original folder', () => {
    const plan = undoPlan([
      { path: '/personal/A/1.jpg', newPath: '/personal/B/1.jpg' },
      { path: '/personal/A/2.jpg', newPath: '/personal/B/2.jpg' },
      { path: '/personal/C/3.jpg', newPath: '/personal/B/3.jpg' },
      { path: '/personal/C/4.jpg', error: 'x' },
    ])
    expect(plan.get('/personal/A')).toEqual(['/personal/B/1.jpg', '/personal/B/2.jpg'])
    expect(plan.get('/personal/C')).toEqual(['/personal/B/3.jpg'])
  })
})

describe('folder favorite / album predicates', () => {
  const base = { name: 'X', itemCount: 1, folderCount: 0, coverId: null, coverThumbVersion: null, modifiedAt: '', shared: false }
  const folder = (over: Record<string, unknown>) => ({ ...base, path: '/personal/Trips', permission: 'write', rights: ALL_RIGHTS_OBJ, ...over }) as unknown as Parameters<typeof canFavoriteFolder>[0]
  it('allows real readable folders', () => {
    expect(canFavoriteFolder(folder({}))).toBe(true)
    expect(canAlbumFolder(folder({}))).toBe(true)
  })
  it('refuses virtual roots and traverse-only folders', () => {
    expect(canFavoriteFolder(folder({ path: '/personal' }))).toBe(false)
    expect(canFavoriteFolder(folder({ path: '/shared/Locked', permission: 'none', rights: undefined }))).toBe(false)
    expect(canAlbumFolder(folder({ path: '/with-me/3' }))).toBe(false)
  })
  it('vault roots can be favorites (owner only) but never album sources', () => {
    expect(canFavoriteFolder(folder({ vault: { id: 4, locked: true } }))).toBe(true)
    expect(canFavoriteFolder(folder({ vault: { locked: true } }))).toBe(false)
    expect(canAlbumFolder(folder({ vault: { id: 4, locked: true } }))).toBe(false)
  })
  it('maps a folder to an album source', () => {
    expect(toAlbumSource(folder({ folderCount: 2 }))).toEqual({ path: '/personal/Trips', name: 'X', hasSubfolders: true })
  })
})
