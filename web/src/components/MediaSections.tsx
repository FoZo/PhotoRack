import { useVirtualizer } from '@tanstack/react-virtual'
import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { appUrls, type MediaUrls } from '../api/api'
import type { Media } from '../api/types'
import { useI18n } from '../i18n'
import { aspectOf } from '../lib/format'
import { estimateSectionHeight, justify, type JustifiedRow } from '../lib/justify'
import { mediaDragItem } from '../lib/dropTargets'
import { dnd } from '../state/dnd'
import { gridGap, useDensity } from '../state/layout'
import { useItemActionsOptional } from '../state/itemActions'
import { useLightbox } from '../state/lightbox'
import { useSelection } from '../state/selection'
import { Icon } from './Icon'
import { MediaTile } from './MediaTile'
import { ShortcutsHelp } from './ShortcutsHelp'
import { Scrubber, type ScrubMark } from './Scrubber'

export interface Section {
  key: string
  title?: string
  level: 'month' | 'day' | 'plain'
  /** The title is a name (album, folder): shown as written, not capitalized like a date. */
  verbatim?: boolean
  /** null = not loaded yet (placeholder sized from count) */
  items: Media[] | null
  count: number
  scrub?: { year: number; month: number; label: string }
  onVisible?: () => void
  /** Loads the items of a not-yet-loaded section (used by the lightbox to keep paging). */
  load?: () => Promise<Media[]>
}

type Row =
  | { kind: 'head'; key: string; height: number; section: Section }
  | { kind: 'items'; key: string; height: number; media: Media[]; widths: number[] }
  | { kind: 'placeholder'; key: string; height: number; section: Section }

interface Props {
  sections: Section[]
  header?: ReactNode
  footer?: ReactNode
  urls?: MediaUrls
  readOnly?: boolean
  scrubber?: boolean
  onEndReached?: () => void
  /** Fetches a further page of a paged source starting at offset; empty array when exhausted. */
  loadMore?: (offset: number) => Promise<Media[]>
  lightbox?: { allowDownload?: boolean; album?: { id: number; canWrite: boolean }; vault?: import('../state/lightbox').VaultLightbox }
  empty?: ReactNode
  /** Items can be dragged onto folders (Folders view). */
  draggable?: boolean
  /** Scrolls to the section with this key when it changes (timeline zoom). */
  scrollToKey?: string | null
  /** Overrides the right-click menu of tiles (vault view); the default offers copy, move and delete. */
  contextMenu?: (m: Media, e: React.MouseEvent) => void
}

const HEAD = { month: 52, day: 40, plain: 0 }

function targetHeight(w: number) {
  return w >= 1400 ? 220 : w >= 900 ? 190 : w >= 600 ? 160 : 112
}

export function MediaSections({ sections, header, footer, urls = appUrls, readOnly = false, scrubber = false, onEndReached, loadMore, lightbox, empty, draggable = false, scrollToKey, contextMenu }: Props) {
  const { t } = useI18n()
  const GAP = gridGap(useDensity())
  const sel = useSelection()
  const lb = useLightbox()
  const [scrollEl, setScrollEl] = useState<HTMLDivElement | null>(null)
  const [width, setWidth] = useState(0)
  const [headerH, setHeaderH] = useState(0)
  const [scrollTop, setScrollTop] = useState(0)
  const [viewH, setViewH] = useState(0)
  const [help, setHelp] = useState(false)
  const headerRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (!scrollEl) return
    const ro = new ResizeObserver(() => {
      const cs = getComputedStyle(scrollEl)
      const pad = parseFloat(cs.paddingLeft) + parseFloat(cs.paddingRight)
      setWidth(Math.floor(scrollEl.clientWidth - pad))
      setViewH(scrollEl.clientHeight)
    })
    ro.observe(scrollEl)
    return () => ro.disconnect()
  }, [scrollEl])

  useEffect(() => {
    const el = headerRef.current
    if (!el) {
      setHeaderH(0)
      return
    }
    const ro = new ResizeObserver(() => setHeaderH(el.offsetHeight))
    ro.observe(el)
    setHeaderH(el.offsetHeight)
    return () => ro.disconnect()
  }, [header])

  const th = targetHeight(width)

  const { rows, starts, total, keyIndex, marks, flat } = useMemo(() => {
    const rows: Row[] = []
    const flat: Media[] = []
    for (const s of sections) {
      const headH = s.title ? HEAD[s.level] : 0
      if (headH) rows.push({ kind: 'head', key: `h:${s.key}`, height: headH, section: s })
      if (s.items === null) {
        const h = estimateSectionHeight(s.count, width, th, GAP)
        if (h > 0) rows.push({ kind: 'placeholder', key: `p:${s.key}`, height: h, section: s })
      } else if (s.items.length > 0) {
        const jr: JustifiedRow[] = justify(s.items.map(aspectOf), width, th, GAP)
        for (const r of jr) {
          const media = s.items.slice(r.start, r.end)
          rows.push({ kind: 'items', key: `r:${media[0].id}`, height: r.height + GAP, media, widths: r.widths })
        }
        flat.push(...s.items)
      }
    }
    const starts: number[] = []
    const keyIndex = new Map<string, number>()
    let acc = 0
    rows.forEach((r, i) => {
      starts.push(acc)
      keyIndex.set(r.key, i)
      acc += r.height
    })
    const marks: (ScrubMark & { key: string })[] = []
    for (const s of sections) {
      if (s.scrub) {
        const i = keyIndex.get(`h:${s.key}`) ?? keyIndex.get(`p:${s.key}`) ?? keyIndex.get(`r:${s.items?.[0]?.id}`)
        if (i !== undefined) marks.push({ key: s.key, year: s.scrub.year, month: s.scrub.month, label: s.scrub.label, top: starts[i] })
      }
    }
    return { rows, starts, total: acc, keyIndex, marks, flat }
  }, [sections, width, th, GAP])

  useEffect(() => {
    sel.api.setOrder(flat)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [flat])

  const virt = useVirtualizer({
    count: rows.length,
    getScrollElement: () => scrollEl,
    estimateSize: (i) => rows[i]?.height ?? 100,
    getItemKey: (i) => rows[i]?.key ?? i,
    overscan: 8,
    scrollMargin: headerH,
  })

  useLayoutEffect(() => {
    virt.measure()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [rows])

  // Scroll anchoring: keep the first visible row at the same viewport position when rows above it change size.
  const anchor = useRef<{ key: string; delta: number } | null>(null)
  const pending = useRef(false)
  const rafRef = useRef(0)
  const onScroll = useCallback(() => {
    if (!scrollEl) return
    cancelAnimationFrame(rafRef.current)
    rafRef.current = requestAnimationFrame(() => {
      const st = scrollEl.scrollTop
      setScrollTop(st)
      if (pending.current) {
        pending.current = false
        return
      }
      const y = st - headerH
      // binary search first row ending after y
      let lo = 0
      let hi = rows.length - 1
      while (lo < hi) {
        const mid = (lo + hi) >> 1
        if (starts[mid] + rows[mid].height > y) hi = mid
        else lo = mid + 1
      }
      if (rows[lo]) anchor.current = { key: rows[lo].key, delta: starts[lo] + headerH - st }
    })
  }, [scrollEl, rows, starts, headerH])

  useEffect(() => {
    if (!scrollEl) return
    scrollEl.addEventListener('scroll', onScroll, { passive: true })
    return () => scrollEl.removeEventListener('scroll', onScroll)
  }, [scrollEl, onScroll])

  useLayoutEffect(() => {
    const a = anchor.current
    if (!scrollEl || !a) return
    const i = keyIndex.get(a.key)
    if (i === undefined) return
    const want = starts[i] + headerH - a.delta
    if (Math.abs(scrollEl.scrollTop - want) > 1) {
      pending.current = true
      scrollEl.scrollTop = want
    }
  }, [rows, keyIndex, starts, headerH, scrollEl])

  const items = virt.getVirtualItems()

  // ---- keyboard navigation between thumbnails ----
  const focusMedia = useCallback(
    (id: number) => {
      const ri = rows.findIndex((r) => r.kind === 'items' && r.media.some((m) => m.id === id))
      if (ri >= 0) virt.scrollToIndex(ri, { align: 'auto' })
      let tries = 0
      const tick = () => {
        const el = document.querySelector<HTMLElement>(`.grid-scroll [data-mid="${id}"]`)
        if (el) {
          el.focus()
          el.scrollIntoView({ block: 'nearest' })
        } else if (tries++ < 12) requestAnimationFrame(tick)
      }
      requestAnimationFrame(tick)
    },
    [rows, virt],
  )
  const gridKey = useRef<(e: KeyboardEvent) => void>(() => undefined)
  gridKey.current = (e) => {
    if (!scrollEl || document.querySelector('.lightbox, dialog[open]')) return
    const target = e.target as HTMLElement
    const tag = target.tagName
    if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return
    if (!readOnly && (e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'a') {
      e.preventDefault()
      sel.api.selectAllLoaded()
      return
    }
    if (e.ctrlKey || e.metaKey || e.altKey) return
    if (e.key === '?') {
      setHelp(true)
      return
    }
    if (e.key === 'Escape') {
      if (!readOnly && sel.count > 0) sel.api.clear()
      return
    }
    const tile = target.closest?.('.tile[data-mid]') as HTMLElement | null
    if (e.key === 'PageDown' || e.key === 'PageUp' || ((e.key === 'Home' || e.key === 'End') && !tile)) {
      if (tag === 'BUTTON' && !tile) return
      e.preventDefault()
      if (e.key === 'PageDown') scrollEl.scrollBy({ top: scrollEl.clientHeight * 0.9 })
      else if (e.key === 'PageUp') scrollEl.scrollBy({ top: -scrollEl.clientHeight * 0.9 })
      else scrollEl.scrollTo({ top: e.key === 'Home' ? 0 : scrollEl.scrollHeight })
      return
    }
    const arrows = ['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown']
    const isNav = arrows.includes(e.key) || e.key === 'Home' || e.key === 'End'
    if (!isNav) return
    // with nothing focused, arrows start at the first thumbnail
    if (!tile) {
      if (target !== document.body || flat.length === 0) return
      e.preventDefault()
      focusMedia(flat[0].id)
      return
    }
    const id = Number(tile.dataset.mid)
    const itemRows = rows.filter((r): r is Extract<Row, { kind: 'items' }> => r.kind === 'items')
    const ri = itemRows.findIndex((r) => r.media.some((m) => m.id === id))
    if (ri < 0) return
    const col = itemRows[ri].media.findIndex((m) => m.id === id)
    let next: Media | undefined
    if (e.key === 'ArrowLeft') next = itemRows[ri].media[col - 1] ?? itemRows[ri - 1]?.media.at(-1)
    else if (e.key === 'ArrowRight') next = itemRows[ri].media[col + 1] ?? itemRows[ri + 1]?.media[0]
    else if (e.key === 'Home') next = flat[0]
    else if (e.key === 'End') next = flat[flat.length - 1]
    else {
      const r = itemRows[ri + (e.key === 'ArrowUp' ? -1 : 1)]
      if (r) {
        const cur = itemRows[ri]
        const centre = cur.widths.slice(0, col).reduce((a, w) => a + w + GAP, 0) + cur.widths[col] / 2
        let best = 0
        let bestD = Infinity
        let x = 0
        r.widths.forEach((w, i) => {
          const d = Math.abs(x + w / 2 - centre)
          if (d < bestD) {
            bestD = d
            best = i
          }
          x += w + GAP
        })
        next = r.media[best]
      }
    }
    e.preventDefault()
    if (!next) return
    if (e.shiftKey && !readOnly && arrows.includes(e.key)) {
      if (sel.count === 0) sel.api.click(flat.find((m) => m.id === id)!, { shift: false, toggle: true })
      sel.api.click(next, { shift: true, toggle: true })
    }
    focusMedia(next.id)
  }
  useEffect(() => {
    const h = (e: KeyboardEvent) => gridKey.current(e)
    window.addEventListener('keydown', h)
    return () => window.removeEventListener('keydown', h)
  }, [])

  // load placeholders that became visible; page near the end
  const visibleKeys = items.map((v) => v.key).join('|')
  useEffect(() => {
    for (const v of items) {
      const r = rows[v.index]
      if (r?.kind === 'placeholder') r.section.onVisible?.()
    }
    const last = items[items.length - 1]
    if (last && last.index >= rows.length - 4) onEndReached?.()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [visibleKeys, rows])

  const onActivate = useCallback(
    (m: Media, e: React.MouseEvent | React.KeyboardEvent) => {
      if (!readOnly && (e.shiftKey || e.ctrlKey || e.metaKey)) {
        sel.api.click(m, { shift: e.shiftKey, toggle: true })
      } else if (!readOnly && sel.count > 0) {
        sel.api.click(m, { shift: false, toggle: true })
      } else {
        let more: ((loaded: Media[]) => Promise<Media[] | null>) | undefined
        if (loadMore) {
          more = async (loaded) => {
            const page = await loadMore(loaded.length)
            return page.length ? page : null
          }
        } else {
          // sections that are not loaded yet are fetched in order, after the last loaded one
          let last = -1
          sections.forEach((s, i) => {
            if (s.items && s.items.length) last = i
          })
          const queue = sections.slice(last + 1).filter((s) => s.items === null && s.load)
          if (queue.length) {
            let next = 0
            more = async () => {
              const s = queue[next++]
              return s ? s.load!() : null
            }
          }
        }
        lb.open(flat, m.id, { urls, readOnly, allowDownload: lightbox?.allowDownload, loadMore: more, album: lightbox?.album, vault: lightbox?.vault })
      }
    },
    [readOnly, sel.api, sel.count, lb, flat, urls, lightbox?.allowDownload, lightbox?.album, lightbox?.vault, loadMore, sections],
  )
  const selRef = useRef(sel)
  selRef.current = sel
  const itemActions = useItemActionsOptional()
  const onContext = useCallback(
    (m: Media, e: React.MouseEvent) => {
      if (readOnly) return
      if (contextMenu) return contextMenu(m, e)
      const it = mediaDragItem(m)
      if (!it || !itemActions) return
      itemActions.menu(e, it)
    },
    [readOnly, contextMenu, itemActions],
  )
  const onDragStart = useCallback(
    (m: Media, e: React.DragEvent) => {
      const cur = selRef.current
      // dragging a selected item carries the whole selection (media and folders)
      const single = mediaDragItem(m)
      const items = cur.has(m.id) ? cur.api.dragItems() : single ? [single] : []
      if (items.length === 0) {
        e.preventDefault()
        return
      }
      dnd.start(items, e)
    },
    [],
  )
  const onLongPress = useCallback(
    (m: Media) => {
      if (!selRef.current.has(m.id)) sel.api.click(m, { shift: false, toggle: true })
    },
    [sel.api],
  )
  const onCheck = useCallback(
    (m: Media, e: React.MouseEvent | React.KeyboardEvent) => sel.api.click(m, { shift: e.shiftKey, toggle: true }),
    [sel.api],
  )

  const jumpToMark = useCallback(
    (top: number) => {
      if (!scrollEl) return
      const y = top + headerH
      let lo = 0
      let hi = rows.length - 1
      while (lo < hi) {
        const mid = (lo + hi) >> 1
        if (starts[mid] + rows[mid].height > top) hi = mid
        else lo = mid + 1
      }
      if (rows[lo]) anchor.current = { key: rows[lo].key, delta: starts[lo] + headerH - y }
      pending.current = true
      scrollEl.scrollTop = y
      setScrollTop(y)
    },
    [scrollEl, rows, starts, headerH],
  )

  // jump to a requested section once it exists (used when zooming the timeline from a month card)
  const handledKey = useRef<string | null>(null)
  useEffect(() => {
    if (!scrollToKey) {
      handledKey.current = null
      return
    }
    if (handledKey.current === scrollToKey || !scrollEl || width === 0) return
    const i = keyIndex.get(`h:${scrollToKey}`) ?? keyIndex.get(`p:${scrollToKey}`)
    if (i === undefined) return
    handledKey.current = scrollToKey
    jumpToMark(starts[i])
  }, [scrollToKey, keyIndex, starts, scrollEl, width, jumpToMark])

  const showEmpty = rows.length === 0 && empty

  return (
    <div className="grid-wrap">
    <div className={`grid-scroll${scrubber ? ' with-scrubber' : ''}`} ref={setScrollEl}>
      {header && (
        <div ref={headerRef} className="grid-header">
          {header}
        </div>
      )}
      {showEmpty ? (
        empty
      ) : (
        <div style={{ height: total, position: 'relative', width: '100%' }}>
          {items.map((v) => {
            const r = rows[v.index]
            if (!r) return null
            const style: React.CSSProperties = { position: 'absolute', top: 0, left: 0, width: '100%', height: r.height, transform: `translateY(${v.start - headerH}px)` }
            if (r.kind === 'head') {
              const s = r.section
              const group = s.items ?? []
              const allSel = group.length > 0 && group.every((m) => sel.has(m.id))
              return (
                <div key={v.key} style={style} className={`sec-head ${s.level}${s.verbatim ? ' verbatim' : ''}`}>
                  {!readOnly && group.length > 0 && s.level === 'day' && (
                    <button
                      className={`sec-check${allSel ? ' on' : ''}`}
                      role="checkbox"
                      aria-checked={allSel}
                      aria-label={t('grid.selectGroup', { title: s.title ?? '' })}
                      onClick={() => sel.api.toggleGroup(group)}
                    >
                      <Icon name="check" size={14} />
                    </button>
                  )}
                  <h2>{s.title}</h2>
                  {s.level === 'month' && <span className="muted">{s.count}</span>}
                </div>
              )
            }
            if (r.kind === 'placeholder') {
              return (
                <div key={v.key} style={style} className="sec-placeholder" aria-hidden="true">
                  <div className="shimmer" style={{ height: r.height - GAP }} />
                </div>
              )
            }
            return (
              <div key={v.key} style={style} className="grid-row">
                {r.media.map((m, i) => (
                  <MediaTile
                    key={m.id}
                    media={m}
                    width={r.widths[i]}
                    height={r.height - GAP}
                    selected={sel.has(m.id)}
                    selecting={sel.count > 0}
                    selectable={!readOnly}
                    urls={urls}
                    draggable={draggable && !readOnly}
                    onDragStart={onDragStart}
                    onLongPress={readOnly ? undefined : onLongPress}
                    onActivate={onActivate}
                    onCheck={onCheck}
                    onContextMenu={readOnly ? undefined : onContext}
                  />
                ))}
              </div>
            )
          })}
        </div>
      )}
      {footer}
    </div>
    <ShortcutsHelp open={help} onClose={() => setHelp(false)} />
    {scrubber && marks.length > 1 && (
      <Scrubber marks={marks} scrollTop={scrollTop - headerH} total={total} viewport={viewH} onJump={jumpToMark} />
    )}
    </div>
  )
}
