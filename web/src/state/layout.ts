import { useCallback, useEffect, useState, useSyncExternalStore } from 'react'

/** localStorage access that survives disabled or full storage (private mode, quota). */
export function safeGet(key: string): string | null {
  try {
    return localStorage.getItem(key)
  } catch {
    return null
  }
}
export function safeSet(key: string, value: string) {
  try {
    localStorage.setItem(key, value)
  } catch {
    /* ignore: the preference just does not persist */
  }
}

/** Width range where the sidebar defaults to the icon rail (below it the drawer takes over). */
export const TABLET_QUERY = '(min-width: 861px) and (max-width: 1280px)'
export const DRAWER_QUERY = '(max-width: 860px)'

/** Stored choice wins; without one, tablet widths default to compact. */
export function resolveCompact(stored: string | null, tablet: boolean): boolean {
  return stored === '1' ? true : stored === '0' ? false : tablet
}

function useMedia(q: string): boolean {
  const [m, setM] = useState(() => typeof matchMedia === 'function' && matchMedia(q).matches)
  useEffect(() => {
    if (typeof matchMedia !== 'function') return
    const mq = matchMedia(q)
    const on = () => setM(mq.matches)
    on()
    mq.addEventListener('change', on)
    return () => mq.removeEventListener('change', on)
  }, [q])
  return m
}

/** Compact (icon rail) sidebar, remembered per user. */
export function useCompactNav(userId: number | undefined) {
  const key = `photorack_nav_compact_${userId ?? 'anon'}`
  const tablet = useMedia(TABLET_QUERY)
  const drawer = useMedia(DRAWER_QUERY)
  const [stored, setStored] = useState<string | null>(() => safeGet(key))
  useEffect(() => setStored(safeGet(key)), [key])
  const compact = !drawer && resolveCompact(stored, tablet)
  const toggle = useCallback(() => {
    const next = compact ? '0' : '1'
    safeSet(key, next)
    setStored(next)
  }, [compact, key])
  return { compact, toggle, drawer }
}

// ---- density ----
export type Density = 'comfortable' | 'compact'
const DENSITY_KEY = 'photorack_density'
const densityListeners = new Set<() => void>()
let density: Density = safeGet(DENSITY_KEY) === 'compact' ? 'compact' : 'comfortable'

function applyDensity() {
  if (density === 'compact') document.documentElement.setAttribute('data-density', 'compact')
  else document.documentElement.removeAttribute('data-density')
}

export function initDensity() {
  applyDensity()
}

export function setDensity(d: Density) {
  density = d
  safeSet(DENSITY_KEY, d)
  applyDensity()
  for (const l of densityListeners) l()
}

export function useDensity(): Density {
  return useSyncExternalStore(
    (cb) => {
      densityListeners.add(cb)
      return () => densityListeners.delete(cb)
    },
    () => density,
  )
}

/** Gap between grid tiles for a density. */
export function gridGap(d: Density): number {
  return d === 'compact' ? 2 : 4
}
