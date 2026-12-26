import { useCallback, useSyncExternalStore } from 'react'
import { cleanColors, cssVars, isDefault, NO_COLORS, paletteFor, type ThemeColors } from '../lib/palette'

export type ThemeMode = 'system' | 'light' | 'dark'
export type Appearance = 'light' | 'dark'

const KEY = 'photorack_theme'
// The colors belong to the account; this copy is for the first paint and for the sign-in page.
const COLORS_KEY = 'photorack_colors'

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

function readColors(): ThemeColors {
  try {
    return cleanColors(JSON.parse(localStorage.getItem(COLORS_KEY) ?? 'null'))
  } catch {
    return NO_COLORS
  }
}

const darkQuery = typeof window !== 'undefined' && window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null
let mode: ThemeMode = typeof window !== 'undefined' ? readMode() : 'system'
let colors: ThemeColors = typeof window !== 'undefined' ? readColors() : NO_COLORS
let systemDark = darkQuery?.matches ?? false
const listeners = new Set<() => void>()

function apply() {
  const root = document.documentElement
  if (mode === 'system') root.removeAttribute('data-theme')
  else root.setAttribute('data-theme', mode)
  // The default look comes from the style sheet alone.
  const p = isDefault(colors) ? null : paletteFor(colors, resolveAppearance(mode, systemDark) === 'dark')
  for (const [k, v] of Object.entries(cssVars(p ?? paletteFor(colors, false)))) {
    if (p) root.style.setProperty(k, v)
    else root.style.removeProperty(k)
  }
  root.style.colorScheme = p ? (p.dark ? 'dark' : 'light') : ''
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

/** Shows these colors now and keeps them in this browser; saving them to the account is up to the caller. */
export function setColors(c: ThemeColors) {
  const next = cleanColors(c)
  if (JSON.stringify(next) === JSON.stringify(colors)) return
  colors = next
  try {
    if (isDefault(next)) localStorage.removeItem(COLORS_KEY)
    else localStorage.setItem(COLORS_KEY, JSON.stringify(next))
  } catch {
    // as above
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
    apply()
    emit()
  })
  // Keep other tabs in step.
  window.addEventListener('storage', (e) => {
    if (e.key !== KEY && e.key !== COLORS_KEY && e.key !== null) return
    mode = readMode()
    colors = readColors()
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
  const c = useSyncExternalStore(subscribe, () => colors)
  const setMode = useCallback((v: ThemeMode) => setStoredMode(v), [])
  /** Switches between light and dark relative to what is on screen. */
  const toggle = useCallback(() => setStoredMode(nextToggleMode(mode, systemDark)), [])
  return { colors: c, mode: m, appearance: resolveAppearance(m, dark), setMode, toggle }
}
