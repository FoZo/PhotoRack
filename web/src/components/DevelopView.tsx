import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { api } from '../api/api'
import type { DevelopSettings } from '../api/types'
import { useI18n } from '../i18n'
import { Icon } from './Icon'

// The picture of the RAW editor, with zoom: the mouse wheel or the buttons zoom, dragging moves,
// a double click goes between "fit" and 100%. The server's preview is small (1600 px), so once it
// would be enlarged the server also renders the visible part at full size (detail) and it is shown
// over the preview: noise reduction and sharpening look there as they will in the saved JPEG.

/** The longer edge of the server's previews (develop.PreviewEdge). */
const PREVIEW_EDGE = 1600
/** The largest zoom: screen pixels per image pixel. */
const MAX_ZOOM = 4
/** The largest visible part (image pixels on each side) rendered at full size; larger ones show the preview. */
const DETAIL_MAX = 3000
const STEP = 1.5

interface Detail {
  url: string
  key: string
  /** The region, in fractions of the image. */
  x: number
  y: number
  w: number
  h: number
}

interface Props {
  rawId: number
  /** The preview's object URL. */
  url: string | null
  /** The full image's size, once the server told it. */
  full: [number, number] | null
  /** The settings to render the detail with (as sent to the server). */
  settings: DevelopSettings | null
}

export function DevelopView({ rawId, url, full, settings }: Props) {
  const { t } = useI18n()
  const box = useRef<HTMLDivElement>(null)
  const [size, setSize] = useState({ w: 0, h: 0 })
  const [zoom, setZoom] = useState<number | null>(null) // null = fit
  const [center, setCenter] = useState({ x: 0.5, y: 0.5 }) // the point in the middle, in fractions
  const [detail, setDetail] = useState<Detail | null>(null)
  const [loading, setLoading] = useState(false)

  useLayoutEffect(() => {
    const el = box.current
    if (!el) return
    const ro = new ResizeObserver(() => setSize({ w: el.clientWidth, h: el.clientHeight }))
    ro.observe(el)
    setSize({ w: el.clientWidth, h: el.clientHeight })
    return () => ro.disconnect()
  }, [])

  const fw = full?.[0] ?? 0
  const fh = full?.[1] ?? 0
  const fit = fw && fh && size.w && size.h ? Math.min((size.w - 16) / fw, (size.h - 16) / fh, 1) : 0
  const scale = Math.max(zoom ?? fit, fit)
  const dw = fw * scale
  const dh = fh * scale
  // The middle cannot go so far that an edge of a large picture comes into view.
  const clampC = (c: number, d: number, s: number) => (d <= s ? 0.5 : Math.min(1 - s / 2 / d, Math.max(s / 2 / d, c)))
  const cx = clampC(center.x, dw, size.w)
  const cy = clampC(center.y, dh, size.h)
  const left = size.w / 2 - cx * dw
  const top = size.h / 2 - cy * dh

  /** Zooms to s keeping the point at (px, py) of the box where it is. */
  const zoomAt = useCallback(
    (s: number, px: number, py: number) => {
      if (!fw || !fit) return
      const ns = Math.min(MAX_ZOOM, Math.max(fit, s))
      const ndw = fw * ns
      const ndh = fh * ns
      const fx = (px - left) / dw
      const fy = (py - top) / dh
      setCenter({ x: (size.w / 2 - (px - fx * ndw)) / ndw, y: (size.h / 2 - (py - fy * ndh)) / ndh })
      setZoom(ns <= fit * 1.001 ? null : ns)
    },
    [fw, fh, fit, left, top, dw, dh, size.w, size.h],
  )

  // The wheel needs a listener that may cancel the page's scrolling.
  const wheel = useRef(zoomAt)
  wheel.current = (s, px, py) => zoomAt(s, px, py)
  const scaleRef = useRef(scale)
  scaleRef.current = scale
  useEffect(() => {
    const el = box.current
    if (!el) return
    const on = (e: WheelEvent) => {
      e.preventDefault()
      const r = el.getBoundingClientRect()
      wheel.current(scaleRef.current * Math.pow(1.0015, -e.deltaY), e.clientX - r.left, e.clientY - r.top)
    }
    el.addEventListener('wheel', on, { passive: false })
    return () => el.removeEventListener('wheel', on)
  }, [])

  const drag = useRef<{ x: number; y: number } | null>(null)
  const movable = dw > size.w + 1 || dh > size.h + 1

  // The visible region, whole image pixels, in fractions.
  const vx0 = Math.max(0, Math.floor((-left / dw) * fw))
  const vy0 = Math.max(0, Math.floor((-top / dh) * fh))
  const vx1 = Math.min(fw, Math.ceil(((size.w - left) / dw) * fw))
  const vy1 = Math.min(fh, Math.ceil(((size.h - top) / dh) * fh))
  const dpr = typeof window === 'undefined' ? 1 : window.devicePixelRatio || 1
  const wantDetail = zoom !== null && fw > 0 && settings !== null && vx1 > vx0 && vy1 > vy0 &&
    vx1 - vx0 <= DETAIL_MAX && vy1 - vy0 <= DETAIL_MAX && scale * dpr > PREVIEW_EDGE / Math.max(fw, fh)
  const key = settings ? JSON.stringify(settings) : ''
  const region = wantDetail ? `${vx0},${vy0},${vx1},${vy1}` : ''

  useEffect(() => {
    if (!region) return
    const [x0, y0, x1, y1] = region.split(',').map(Number)
    const ctl = new AbortController()
    // Wait until the zooming, moving or slider dragging pauses.
    const tm = window.setTimeout(() => {
      setLoading(true)
      api
        .developDetail(rawId, JSON.parse(key) as DevelopSettings, { x: x0 / fw, y: y0 / fh, w: (x1 - x0) / fw, h: (y1 - y0) / fh }, ctl.signal)
        .then((blob) => {
          const u = URL.createObjectURL(blob)
          setDetail((old) => {
            if (old) URL.revokeObjectURL(old.url)
            return { url: u, key, x: x0 / fw, y: y0 / fh, w: (x1 - x0) / fw, h: (y1 - y0) / fh }
          })
        })
        .catch(() => {}) // the preview stays: the detail is a refinement
        .finally(() => {
          if (!ctl.signal.aborted) setLoading(false)
        })
    }, 300)
    return () => {
      window.clearTimeout(tm)
      ctl.abort()
      setLoading(false)
    }
  }, [rawId, key, region, fw, fh])

  useEffect(() => () => setDetail((old) => {
    if (old) URL.revokeObjectURL(old.url)
    return null
  }), [])

  // A detail of other settings would show an old look: only the current one is shown.
  const showDetail = detail && wantDetail && detail.key === key

  if (!full || !fit) {
    return (
      <div ref={box} className="develop-view">
        {url && <img className="develop-img" src={url} alt="" draggable={false} />}
      </div>
    )
  }
  return (
    <div
      ref={box}
      className={`develop-view${movable ? ' movable' : ''}`}
      onPointerDown={(e) => {
        if (!movable || e.button !== 0) return
        drag.current = { x: e.clientX, y: e.clientY }
        e.currentTarget.setPointerCapture(e.pointerId)
      }}
      onPointerMove={(e) => {
        const d = drag.current
        if (!d) return
        drag.current = { x: e.clientX, y: e.clientY }
        setCenter({ x: cx - (e.clientX - d.x) / dw, y: cy - (e.clientY - d.y) / dh })
      }}
      onPointerUp={() => (drag.current = null)}
      onPointerCancel={() => (drag.current = null)}
      onDoubleClick={(e) => {
        const r = e.currentTarget.getBoundingClientRect()
        if (zoom === null) zoomAt(1, e.clientX - r.left, e.clientY - r.top)
        else setZoom(null)
      }}
    >
      {url && (
        <img className="develop-zoomed" src={url} alt="" draggable={false} style={{ left, top, width: dw, height: dh }} />
      )}
      {showDetail && (
        <img
          className="develop-zoomed"
          src={detail.url}
          alt=""
          draggable={false}
          style={{ left: left + detail.x * dw, top: top + detail.y * dh, width: detail.w * dw, height: detail.h * dh }}
        />
      )}
      {loading && <div className="spinner develop-detail-spin" role="status" aria-label={t('develop.detailLoading')} />}
      <div className="develop-zoom" role="group" aria-label={t('lb.zoomLevel')} onDoubleClick={(e) => e.stopPropagation()} onPointerDown={(e) => e.stopPropagation()}>
        <button type="button" className="icon-btn" onClick={() => zoomAt(scale / STEP, size.w / 2, size.h / 2)} disabled={zoom === null} aria-label={t('lb.zoomOut')} title={t('lb.zoomOut')}>
          <Icon name="minus" />
        </button>
        <button
          type="button"
          className="develop-zoom-pct"
          onClick={() => (zoom === null ? zoomAt(1, size.w / 2, size.h / 2) : setZoom(null))}
          title={zoom === null ? t('lb.zoomActual') : t('lb.zoomFit')}
        >
          {Math.round(scale * 100)}%
        </button>
        <button type="button" className="icon-btn" onClick={() => zoomAt(scale * STEP, size.w / 2, size.h / 2)} disabled={scale >= MAX_ZOOM} aria-label={t('lb.zoomIn')} title={t('lb.zoomIn')}>
          <Icon name="plus" />
        </button>
      </div>
      {zoom === null && <span className="develop-zoom-hint">{t('develop.zoomHint')}</span>}
    </div>
  )
}
