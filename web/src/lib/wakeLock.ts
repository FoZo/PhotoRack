import { useEffect } from 'react'

interface Sentinel { released: boolean; release(): Promise<void> }
interface Nav { wakeLock?: { request(type: 'screen'): Promise<Sentinel> } }
interface Doc {
  visibilityState: string
  addEventListener(type: 'visibilitychange', fn: () => void): void
  removeEventListener(type: 'visibilitychange', fn: () => void): void
}

/**
 * Keeps the screen on until the returned function is called (Screen Wake Lock API). The browser
 * drops the lock when the page is hidden, so it is asked for again each time the page becomes
 * visible. Without the API, or when the browser refuses (battery saver), the screen may sleep.
 */
export function holdWakeLock(nav: Nav, doc: Doc): () => void {
  const api = nav.wakeLock
  if (!api) return () => {}
  let lock: Sentinel | null = null
  let done = false
  const request = async () => {
    if (done || doc.visibilityState !== 'visible' || (lock && !lock.released)) return
    try {
      const l = await api.request('screen')
      if (done) void l.release()
      else lock = l
    } catch {
      // refused: nothing to do, the screen may sleep
    }
  }
  void request()
  doc.addEventListener('visibilitychange', request)
  return () => {
    done = true
    doc.removeEventListener('visibilitychange', request)
    if (lock && !lock.released) void lock.release()
  }
}

/** Keeps the screen on while `active`. */
export function useWakeLock(active: boolean) {
  useEffect(() => (active ? holdWakeLock(navigator as Nav, document) : undefined), [active])
}
