import { useSyncExternalStore } from 'react'
import type { DragItem } from '../lib/dropTargets'

/** In-app clipboard for Ctrl+X / Ctrl+C of folders and media; Ctrl+V pastes into the current folder. */
export interface FileClip {
  mode: 'cut' | 'copy'
  items: DragItem[]
}

let clip: FileClip | null = null
let version = 0
const listeners = new Set<() => void>()
function emit() {
  version++
  for (const l of listeners) l()
}

export const fileClipboard = {
  set(mode: 'cut' | 'copy', items: DragItem[]) {
    clip = items.length ? { mode, items } : null
    emit()
  },
  clear() {
    if (!clip) return
    clip = null
    emit()
  },
  get value() {
    return clip
  },
}

export function useFileClipboard(): FileClip | null {
  useSyncExternalStore(
    (cb) => {
      listeners.add(cb)
      return () => listeners.delete(cb)
    },
    () => version,
  )
  return clip
}
