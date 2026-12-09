import { useCallback, useMemo, useRef } from 'react'

const HOLD_MS = 480
const SLOP = 10

/**
 * Touch long-press: after holding a finger still for a moment `onLong` fires (used to enter selection
 * mode). The click that follows the release is swallowed, and the native context menu and drag are
 * suppressed for touch input (HTML5 drag and drop does not work on touch, the picker does).
 */
export function useLongPress(onLong: () => void) {
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const origin = useRef<{ x: number; y: number } | null>(null)
  const fired = useRef(false)
  const touching = useRef(false)
  const cb = useRef(onLong)
  cb.current = onLong

  const cancel = useCallback(() => {
    if (timer.current) clearTimeout(timer.current)
    timer.current = null
    origin.current = null
  }, [])

  return useMemo(
    () => ({
      /** True while the last pointer was a finger. */
      get touching() {
        return touching.current
      },
      handlers: {
        onPointerDown: (e: React.PointerEvent) => {
          touching.current = e.pointerType !== 'mouse'
          if (e.pointerType === 'mouse') return
          fired.current = false
          origin.current = { x: e.clientX, y: e.clientY }
          cancel()
          origin.current = { x: e.clientX, y: e.clientY }
          timer.current = setTimeout(() => {
            timer.current = null
            fired.current = true
            navigator.vibrate?.(12)
            cb.current()
          }, HOLD_MS)
        },
        onPointerMove: (e: React.PointerEvent) => {
          const o = origin.current
          if (o && Math.hypot(e.clientX - o.x, e.clientY - o.y) > SLOP) cancel()
        },
        onPointerUp: cancel,
        onPointerCancel: cancel,
        onPointerLeave: cancel,
        onContextMenu: (e: React.MouseEvent) => {
          if (touching.current) e.preventDefault()
        },
        onClickCapture: (e: React.MouseEvent) => {
          if (!fired.current) return
          fired.current = false
          e.preventDefault()
          e.stopPropagation()
        },
        onDragStart: (e: React.DragEvent) => {
          if (touching.current) e.preventDefault()
        },
      },
    }),
    [cancel],
  )
}
