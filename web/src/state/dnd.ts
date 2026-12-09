import { useCallback, useEffect, useRef, useState, useSyncExternalStore } from 'react'
import { canUploadInto, validateDrop, type DragItem, type DropDest, type DropReason } from '../lib/dropTargets'

/** Items currently dragged inside the app (drag data is kept here because dragover cannot read it). */
interface DragState {
  items: DragItem[]
  /** Ctrl/Alt is held: the drop copies instead of moving. */
  copy: boolean
}
let drag: DragState | null = null
let version = 0
const listeners = new Set<() => void>()
function emit() {
  version++
  for (const l of listeners) l()
}

/** Transparent drag image: the app draws its own badge so that it can follow the Ctrl/Alt state. */
let blank: HTMLImageElement | null = null
function blankImage(): HTMLImageElement {
  if (!blank) {
    blank = new Image()
    blank.src = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7'
  }
  return blank
}

export const DRAG_MIME = 'application/x-photorack-items'

export const dnd = {
  /** Starts an internal drag; call from a dragstart handler. */
  start(items: DragItem[], e?: React.DragEvent | DragEvent) {
    drag = { items, copy: !!e && (e.ctrlKey || e.altKey) }
    if (e?.dataTransfer) {
      e.dataTransfer.setData(DRAG_MIME, String(items.length))
      e.dataTransfer.setData('text/plain', items.map((x) => x.name).join('\n'))
      e.dataTransfer.effectAllowed = 'copyMove'
      e.dataTransfer.setDragImage(blankImage(), 0, 0)
    }
    emit()
  },
  end() {
    if (!drag) return
    drag = null
    emit()
  },
  setCopy(copy: boolean) {
    if (!drag || drag.copy === copy) return
    drag = { ...drag, copy }
    emit()
  },
  get active() {
    return drag
  },
}

export function useDragState(): DragState | null {
  useSyncExternalStore(
    (cb) => {
      listeners.add(cb)
      return () => listeners.delete(cb)
    },
    () => version,
  )
  return drag
}

export type DropHandler = (destPath: string, items: DragItem[], copy: boolean) => void
export type FilesHandler = (dt: DataTransfer, destPath: string) => void

export interface DropOver {
  state: 'ok' | 'no'
  reason?: DropReason
  /** Files from the operating system rather than items dragged inside the app. */
  files: boolean
}

function hasOsFiles(e: React.DragEvent): boolean {
  return Array.from(e.dataTransfer?.types ?? []).includes('Files')
}

/**
 * Drop target behaviour: highlight state for valid and refused targets, internal moves/copies
 * (Ctrl/Alt copies) and files dropped from the operating system.
 */
export function useDropZone(dest: DropDest | null, onDrop?: DropHandler, onFiles?: FilesHandler) {
  const [over, setOver] = useState<DropOver | null>(null)
  const destRef = useRef(dest)
  destRef.current = dest
  const set = useCallback((n: DropOver | null) => {
    setOver((cur) => (cur?.state === n?.state && cur?.reason === n?.reason && cur?.files === n?.files ? cur : n))
  }, [])

  const evaluate = useCallback(
    (e: React.DragEvent): { over: DropOver; effect: 'copy' | 'move' | 'none'; items?: DragItem[]; copy: boolean } | null => {
      const d = destRef.current
      const copy = e.ctrlKey || e.altKey
      const cur = drag
      if (cur) {
        if (!d || !onDrop) return null
        const res = validateDrop(cur.items, d, copy)
        if (!res.ok) return { over: { state: 'no', reason: res.reason, files: false }, effect: 'none', copy }
        return { over: { state: 'ok', files: false }, effect: copy ? 'copy' : 'move', items: res.items, copy }
      }
      if (hasOsFiles(e)) {
        if (!d || !onFiles) return null
        const ok = canUploadInto(d)
        return { over: { state: ok ? 'ok' : 'no', reason: ok ? undefined : 'noCreate', files: true }, effect: ok ? 'copy' : 'none', copy }
      }
      return null
    },
    [onDrop, onFiles],
  )

  const onDragOver = useCallback(
    (e: React.DragEvent) => {
      const r = evaluate(e)
      if (!r) return
      e.preventDefault()
      e.dataTransfer.dropEffect = r.effect
      set(r.over)
    },
    [evaluate, set],
  )
  const onDragLeave = useCallback(
    (e: React.DragEvent) => {
      // moving between children of the same target also fires dragleave
      if (e.relatedTarget instanceof Node && e.currentTarget.contains(e.relatedTarget)) return
      set(null)
    },
    [set],
  )
  const onDropEvt = useCallback(
    (e: React.DragEvent) => {
      set(null)
      const r = evaluate(e)
      if (!r) return
      e.preventDefault()
      // keep the window-level upload handler from also handling a drop that targeted a folder
      e.stopPropagation()
      const d = destRef.current
      if (!d || r.over.state !== 'ok') return
      if (r.over.files) onFiles?.(e.dataTransfer, d.path)
      else if (r.items) onDrop?.(d.path, r.items, r.copy)
      // the source element may be gone after the move, so dragend cannot be relied on
      dnd.end()
    },
    [evaluate, onDrop, onFiles, set],
  )
  return { over, handlers: { onDragOver, onDragEnter: onDragOver, onDragLeave, onDrop: onDropEvt } }
}

/** Opens a collapsed container after the drag rests on it for `ms`. */
export function useHoverOpen(active: boolean, canOpen: boolean, open: () => void, ms = 700) {
  const fn = useRef(open)
  fn.current = open
  useEffect(() => {
    if (!active || !canOpen) return
    const id = setTimeout(() => fn.current(), ms)
    return () => clearTimeout(id)
  }, [active, canOpen, ms])
}

const EDGE = 56
const MAX_STEP = 22

function scrollableAt(x: number, y: number): HTMLElement | null {
  let el = document.elementFromPoint(x, y) as HTMLElement | null
  while (el && el !== document.body) {
    const oy = getComputedStyle(el).overflowY
    if ((oy === 'auto' || oy === 'scroll') && el.scrollHeight > el.clientHeight + 1) return el
    el = el.parentElement
  }
  return document.scrollingElement as HTMLElement | null
}

/** Scrolls the container under the pointer when it is dragged close to its top or bottom edge. */
export function autoScroll(x: number, y: number) {
  const el = scrollableAt(x, y)
  if (!el) return
  const r = el === document.scrollingElement ? { top: 0, bottom: window.innerHeight } : el.getBoundingClientRect()
  const up = y - r.top
  const down = r.bottom - y
  if (up < EDGE && el.scrollTop > 0) el.scrollTop -= Math.ceil(MAX_STEP * (1 - Math.max(up, 0) / EDGE))
  else if (down < EDGE && el.scrollTop + el.clientHeight < el.scrollHeight) el.scrollTop += Math.ceil(MAX_STEP * (1 - Math.max(down, 0) / EDGE))
}
