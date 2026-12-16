import { forwardRef, useCallback, useEffect, useImperativeHandle, useLayoutEffect, useRef, useState } from 'react'
import { useI18n } from '../i18n'
import type { Face } from '../api/types'

export interface ZoomHandle {
  zoomIn: () => void
  zoomOut: () => void
  fit: () => void
  /** Moves the view by the given pixels (keyboard panning while zoomed). */
  pan: (dx: number, dy: number) => void
  /** 1:1 pixel size of the (high resolution) image. */
  actual: () => void
}

interface Props {
  src: string
  /** Larger source swapped in once zoomed past 1.5x. */
  hiSrc?: string
  /** Changes when a different item is shown (resets the view). */
  resetKey: number | string
  onScale?: (scale: number) => void
  placeholder?: string
  alt: string
  onSwipe: (dir: -1 | 1) => void
  onDismiss: () => void
  onZoomed: (zoomed: boolean) => void
  /** A single click or tap that is not part of a drag or a double click. */
  onTap?: () => void
  /** Face boxes drawn over the image (normalized coordinates). */
  faces?: { faces: Face[]; active: number | null; onPick: (f: Face) => void; label: (f: Face) => string }
}

interface View {
  s: number
  x: number
  y: number
}

const MAX_SCALE = 8

/** Image with wheel/pinch/double-click zoom, drag to pan, and swipe navigation at scale 1. */
export const ZoomImage = forwardRef<ZoomHandle, Props>(function ZoomImage({ src, hiSrc, resetKey, onScale, placeholder, alt, onSwipe, onDismiss, onZoomed, onTap, faces }, handle) {
  const stage = useRef<HTMLDivElement>(null)
  const img = useRef<HTMLImageElement>(null)
  const [view, setViewState] = useState<View>({ s: 1, x: 0, y: 0 })
  const viewRef = useRef(view)
  const [dragging, setDragging] = useState(false)
  const [loaded, setLoaded] = useState(false)
  const [hi, setHi] = useState(false)
  // Loading the picture failed: retried twice (a busy server answers later), then given up.
  const [attempt, setAttempt] = useState(0)
  const tries = useRef(0)
  const hiBroken = useRef(false)
  const [failed, setFailed] = useState(false)
  const [phFailed, setPhFailed] = useState(false)
  const retryTimer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const { t } = useI18n()
  const [rect, setRect] = useState<{ left: number; top: number; width: number; height: number } | null>(null)
  const pointers = useRef(new Map<number, { x: number; y: number }>())
  const pinch = useRef<{ dist: number; scale: number } | null>(null)
  const gesture = useRef({ moved: 0, startX: 0, startY: 0, lastTap: 0 })
  const tapTimer = useRef<ReturnType<typeof setTimeout> | null>(null)
  useEffect(() => () => {
    if (tapTimer.current) clearTimeout(tapTimer.current)
    if (retryTimer.current) clearTimeout(retryTimer.current)
  }, [])

  const setView = useCallback(
    (v: View) => {
      viewRef.current = v
      setViewState(v)
      onZoomed(v.s > 1.02)
      onScale?.(v.s)
      if (v.s > 1.5 && !hiBroken.current) setHi(true)
    },
    [onZoomed, onScale],
  )

  const clamp = useCallback((v: View): View => {
    const st = stage.current
    const im = img.current
    if (!st || !im) return v
    const s = Math.min(MAX_SCALE, Math.max(1, v.s))
    const mx = Math.max(0, (im.clientWidth * s - st.clientWidth) / 2)
    const my = Math.max(0, (im.clientHeight * s - st.clientHeight) / 2)
    return { s, x: Math.min(mx, Math.max(-mx, v.x)), y: Math.min(my, Math.max(-my, v.y)) }
  }, [])

  const zoomAt = useCallback(
    (ns: number, px: number, py: number) => {
      const st = stage.current
      if (!st) return
      const r = st.getBoundingClientRect()
      const cx = px - (r.left + r.width / 2)
      const cy = py - (r.top + r.height / 2)
      const v = viewRef.current
      const s = Math.min(MAX_SCALE, Math.max(1, ns))
      const k = s / v.s
      setView(clamp({ s, x: cx - (cx - v.x) * k, y: cy - (cy - v.y) * k }))
    },
    [clamp, setView],
  )

  // reset when the image changes
  useEffect(() => {
    setView({ s: 1, x: 0, y: 0 })
    setLoaded(false)
    setHi(false)
    hiBroken.current = false
    tries.current = 0
    setFailed(false)
    setPhFailed(false)
    if (retryTimer.current) clearTimeout(retryTimer.current)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [resetKey])

  const again = (url: string) => (attempt ? `${url}${url.includes('?') ? '&' : '?'}r=${attempt}` : url)
  const onError = () => {
    if (hi && hiSrc) {
      // The original cannot be shown (too large, a format the browser lacks): keep the preview.
      hiBroken.current = true
      setHi(false)
      return
    }
    if (tries.current < 2) {
      tries.current++
      retryTimer.current = setTimeout(() => setAttempt((a) => a + 1), 2000 * tries.current)
      return
    }
    setFailed(true)
  }
  const retry = () => {
    tries.current = 0
    setFailed(false)
    setPhFailed(false)
    setAttempt((a) => a + 1)
  }

  // Position of the displayed image inside the stage, used to place the face overlay.
  const measure = useCallback(() => {
    const st = stage.current
    const im = img.current
    if (!st || !im || !loaded) return
    const a = st.getBoundingClientRect()
    const b = im.getBoundingClientRect()
    setRect((old) => {
      const n = { left: b.left - a.left, top: b.top - a.top, width: b.width, height: b.height }
      return old && Math.abs(old.left - n.left) < 0.5 && Math.abs(old.top - n.top) < 0.5 && Math.abs(old.width - n.width) < 0.5 && Math.abs(old.height - n.height) < 0.5 ? old : n
    })
  }, [loaded])
  useLayoutEffect(() => {
    if (faces) measure()
  }, [faces, view, measure])
  useEffect(() => {
    if (!faces) return
    window.addEventListener('resize', measure)
    return () => window.removeEventListener('resize', measure)
  }, [faces, measure])

  const center = (): [number, number] => {
    const r = stage.current?.getBoundingClientRect()
    return r ? [r.left + r.width / 2, r.top + r.height / 2] : [0, 0]
  }

  useImperativeHandle(
    handle,
    () => ({
      zoomIn: () => zoomAt(viewRef.current.s * 1.5, ...center()),
      zoomOut: () => zoomAt(viewRef.current.s / 1.5, ...center()),
      fit: () => setView({ s: 1, x: 0, y: 0 }),
      pan: (dx, dy) => setView(clamp({ ...viewRef.current, x: viewRef.current.x + dx, y: viewRef.current.y + dy })),
      actual: () => {
        const im = img.current
        if (!im || !im.clientWidth) return
        if (!hiBroken.current) setHi(true)
        zoomAt(Math.max(1, im.naturalWidth / im.clientWidth), ...center())
      },
    }),
    [zoomAt, setView, clamp],
  )

  useEffect(() => {
    const st = stage.current
    if (!st) return
    const onWheel = (e: WheelEvent) => {
      e.preventDefault()
      const f = Math.exp(-e.deltaY * (e.ctrlKey ? 0.01 : 0.0018))
      zoomAt(viewRef.current.s * f, e.clientX, e.clientY)
    }
    st.addEventListener('wheel', onWheel, { passive: false })
    return () => st.removeEventListener('wheel', onWheel)
  }, [zoomAt])

  const onPointerDown = (e: React.PointerEvent) => {
    stage.current?.setPointerCapture(e.pointerId)
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY })
    gesture.current.moved = 0
    gesture.current.startX = e.clientX
    gesture.current.startY = e.clientY
    if (pointers.current.size === 2) {
      const [a, b] = [...pointers.current.values()]
      pinch.current = { dist: Math.hypot(a.x - b.x, a.y - b.y), scale: viewRef.current.s }
    }
    setDragging(true)
  }

  const onPointerMove = (e: React.PointerEvent) => {
    const prev = pointers.current.get(e.pointerId)
    if (!prev) return
    const dx = e.clientX - prev.x
    const dy = e.clientY - prev.y
    pointers.current.set(e.pointerId, { x: e.clientX, y: e.clientY })
    gesture.current.moved += Math.abs(dx) + Math.abs(dy)
    if (pointers.current.size === 2 && pinch.current) {
      const [a, b] = [...pointers.current.values()]
      const dist = Math.hypot(a.x - b.x, a.y - b.y)
      zoomAt(pinch.current.scale * (dist / pinch.current.dist), (a.x + b.x) / 2, (a.y + b.y) / 2)
      return
    }
    const v = viewRef.current
    if (v.s > 1.02) setView(clamp({ ...v, x: v.x + dx, y: v.y + dy }))
    else setView({ s: 1, x: v.x + dx, y: v.y + dy * 0.6 })
  }

  const onPointerUp = (e: React.PointerEvent) => {
    if (!pointers.current.has(e.pointerId)) return
    pointers.current.delete(e.pointerId)
    pinch.current = null
    if (pointers.current.size > 0) return
    setDragging(false)
    const v = viewRef.current
    const g = gesture.current
    if (v.s <= 1.02) {
      const dx = e.clientX - g.startX
      const dy = e.clientY - g.startY
      if (Math.abs(dx) > 70 && Math.abs(dx) > Math.abs(dy) * 1.3) {
        setView({ s: 1, x: 0, y: 0 })
        onSwipe(dx < 0 ? 1 : -1)
        return
      }
      if (dy > 120 && Math.abs(dy) > Math.abs(dx) * 1.3) {
        onDismiss()
        return
      }
      setView({ s: 1, x: 0, y: 0 })
    }
    // double tap on touch
    if (e.pointerType !== 'mouse' && g.moved < 10) {
      const now = Date.now()
      if (now - g.lastTap < 320) {
        g.lastTap = 0
        if (v.s > 1.05) setView({ s: 1, x: 0, y: 0 })
        else zoomAt(2.5, e.clientX, e.clientY)
      } else g.lastTap = now
    }
  }

  return (
    <div
      ref={stage}
      className={`zoom-stage${dragging ? ' dragging' : ''}${view.s > 1.02 ? ' zoomed' : ''}`}
      onPointerDown={onPointerDown}
      onPointerMove={onPointerMove}
      onPointerUp={onPointerUp}
      onPointerCancel={onPointerUp}
      onDoubleClick={(e) => {
        if (tapTimer.current) clearTimeout(tapTimer.current)
        tapTimer.current = null
        if (viewRef.current.s > 1.05) setView({ s: 1, x: 0, y: 0 })
        else zoomAt(2.5, e.clientX, e.clientY)
      }}
      onClick={() => {
        // A click that is not a drag is a tap; it waits briefly so that a double click (zoom)
        // does not also count as two taps.
        if (gesture.current.moved >= 6 || !onTap) return
        if (tapTimer.current) {
          clearTimeout(tapTimer.current)
          tapTimer.current = null
          return
        }
        tapTimer.current = setTimeout(() => {
          tapTimer.current = null
          onTap()
        }, 260)
      }}
    >
      {placeholder && !loaded && !phFailed && <img className="zoom-img ph" src={again(placeholder)} alt="" draggable={false} onError={() => setPhFailed(true)} />}
      {failed && (!placeholder || phFailed) && (
        <div className="zoom-failed" onPointerDown={(e) => e.stopPropagation()}>
          <p>{t('lb.loadFailed')}</p>
          <button type="button" className="btn" onClick={retry}>{t('common.retry')}</button>
        </div>
      )}
      <img
        ref={img}
        className={`zoom-img${loaded ? '' : ' hidden'}`}
        src={hi && hiSrc ? hiSrc : again(src)}
        alt={alt}
        draggable={false}
        onLoad={() => setLoaded(true)}
        onError={onError}
        style={{
          transform: `translate(${view.x}px, ${view.y}px) scale(${view.s})`,
          transition: dragging || faces ? 'none' : 'transform 0.18s ease-out',
        }}
      />
      {faces && rect && loaded && (
        <div className="face-layer" style={rect}>
          {faces.faces.map((f) => (
            <button
              key={f.faceId}
              className={`face-box${faces.active === f.faceId ? ' active' : ''}`}
              style={{ left: `${f.box.x * 100}%`, top: `${f.box.y * 100}%`, width: `${f.box.width * 100}%`, height: `${f.box.height * 100}%` }}
              aria-label={faces.label(f)}
              title={faces.label(f)}
              onPointerDown={(e) => e.stopPropagation()}
              onDoubleClick={(e) => e.stopPropagation()}
              onClick={(e) => {
                e.stopPropagation()
                faces.onPick(f)
              }}
            >
              {f.personName && <span>{f.personName}</span>}
            </button>
          ))}
        </div>
      )}
    </div>
  )
})
