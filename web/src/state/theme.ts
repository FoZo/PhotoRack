import { useCallback, useEffect, useState } from 'react'

export type ThemeMode = 'system' | 'light' | 'dark'

function apply(mode: ThemeMode) {
  const root = document.documentElement
  if (mode === 'system') root.removeAttribute('data-theme')
  else root.setAttribute('data-theme', mode)
}

export function initTheme() {
  const m = (localStorage.getItem('photorack_theme') as ThemeMode | null) ?? 'system'
  apply(m)
}

export function useTheme() {
  const [mode, setModeState] = useState<ThemeMode>(() => (localStorage.getItem('photorack_theme') as ThemeMode | null) ?? 'system')
  useEffect(() => apply(mode), [mode])
  const setMode = useCallback((m: ThemeMode) => {
    localStorage.setItem('photorack_theme', m)
    setModeState(m)
  }, [])
  /** Cycles system -> light -> dark. */
  const cycle = useCallback(() => setMode(mode === 'system' ? 'light' : mode === 'light' ? 'dark' : 'system'), [mode, setMode])
  return { mode, setMode, cycle }
}
