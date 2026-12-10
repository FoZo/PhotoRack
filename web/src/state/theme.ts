import { useCallback, useSyncExternalStore } from 'react'

export type ThemeMode = 'system' | 'light' | 'dark'
export type Appearance = 'light' | 'dark'

const KEY = 'photorack_theme'

export function parseMode(v: string | null | undefined): ThemeMode {
  return v === 'light' || v === 'dark' ? v : 'system'
}

/** What is actually on screen for a stored mode and the OS preference. */
export function resolveAppearance(mode: ThemeMode, systemDark: boolean): Appearance {
  if (mode === 'system') return systemDark ? 'dark' : 'light'
  return mode
}

/**
 * The mode the toggle button switches to: always the opposite of what is on screen, so every
 * click visibly changes the theme. When the result equals the OS preference the mode goes back
 * to 'system', so the page keeps following the OS from then on.
 */
export function nextToggleMode(mode: ThemeMode, systemDark: boolean): ThemeMode {
  const target: Appearance = resolveAppearance(mode, systemDark) === 'dark' ? 'light' : 'dark'
  return target === (systemDark ? 'dark' : 'light') ? 'system' : target
}

function readMode(): ThemeMode {
  try {
    return parseMode(localStorage.getItem(KEY))
  } catch {
    return 'system'
  }
}

const darkQuery = typeof window !== 'undefined' && window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null
let mode: ThemeMode = typeof window !== 'undefined' ? readMode() : 'system'
let systemDark = darkQuery?.matches ?? false
const listeners = new Set<() => void>()

function apply() {
  const root = document.documentElement
  if (mode === 'system') root.removeAttribute('data-theme')
  else root.setAttribute('data-theme', mode)
}

function emit() {
  listeners.forEach((l) => l())
}

function setStoredMode(m: ThemeMode) {
  mode = m
  try {
    if (m === 'system') localStorage.removeItem(KEY)
    else localStorage.setItem(KEY, m)
  } catch {
    // Storage may be unavailable (private mode); the choice then lasts for this page only.
  }
  apply()
  emit()
}

let started = false
export function initTheme() {
  if (started) return
  started = true
  mode = readMode()
  systemDark = darkQuery?.matches ?? false
  apply()
  darkQuery?.addEventListener('change', (e) => {
    systemDark = e.matches
    emit()
  })
  // Keep other tabs in step.
  window.addEventListener('storage', (e) => {
    if (e.key !== KEY && e.key !== null) return
    mode = readMode()
    apply()
    emit()
  })
}

function subscribe(l: () => void) {
  listeners.add(l)
  return () => listeners.delete(l)
}

export function useTheme() {
  const m = useSyncExternalStore(subscribe, () => mode)
  const dark = useSyncExternalStore(subscribe, () => systemDark)
  const setMode = useCallback((v: ThemeMode) => setStoredMode(v), [])
  /** Switches between light and dark relative to what is on screen. */
  const toggle = useCallback(() => setStoredMode(nextToggleMode(mode, systemDark)), [])
  return { mode: m, appearance: resolveAppearance(m, dark), setMode, toggle }
}
