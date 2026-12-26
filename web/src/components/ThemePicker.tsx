import { useQueryClient } from '@tanstack/react-query'
import { useEffect, useRef } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { MeResponse } from '../api/types'
import { useI18n } from '../i18n'
import { NO_COLORS, THEMES, paletteFor, presetOf, type ThemeColors } from '../lib/palette'
import { ME_KEY } from '../state/auth'
import { setColors, useTheme } from '../state/theme'
import { useToast } from '../state/toast'

/** Themes and own colors. They show at once and are saved to the account a moment later. */
export function ThemePicker() {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const theme = useTheme()
  const c = theme.colors
  const dark = theme.appearance === 'dark'
  const preset = presetOf(c.name)
  const pending = useRef<{ timer: number; save: () => void } | null>(null)
  // leaving the page saves what is still waiting
  useEffect(() => () => {
    if (!pending.current) return
    window.clearTimeout(pending.current.timer)
    pending.current.save()
  }, [])

  const change = (p: Partial<ThemeColors>) => {
    const next = { ...c, ...p }
    setColors(next)
    if (pending.current) window.clearTimeout(pending.current.timer)
    const save = () => {
      pending.current = null
      api
        .saveSettings({ theme: next })
        .then((s) => qc.setQueryData<MeResponse>(ME_KEY, (old) => (old ? { ...old, settings: s } : old)))
        .catch((e) => toast.error(errorMessage(e)))
    }
    // the color field of the browser reports every step while it is dragged
    pending.current = { save, timer: window.setTimeout(save, 600) }
  }

  const own = (key: 'accent' | 'bgLight' | 'bgDark', fallback: string) => (
    <div className="color-row">
      <input id={`color-${key}`} type="color" value={c[key] || fallback} onChange={(e) => change({ [key]: e.target.value })} />
      <label htmlFor={`color-${key}`} className="grow">{t(`theme.own.${key}`)}</label>
      {c[key] && <button type="button" className="btn small ghost" onClick={() => change({ [key]: '' })}>{t('theme.reset')}</button>}
    </div>
  )

  return (
    <>
      <div className="theme-grid" role="radiogroup" aria-label={t('theme.colors')}>
        {THEMES.map((p) => {
          const v = paletteFor({ ...NO_COLORS, name: p.name }, dark)
          return (
            <button key={p.name} type="button" role="radio" aria-checked={preset === p} className="theme-card" onClick={() => change({ ...NO_COLORS, name: p.name })}>
              <span className="theme-mini" style={{ background: v.bg }} aria-hidden="true">
                <i style={{ background: v.surface }} /><i style={{ background: v.accent }} /><i style={{ background: v.surface2 }} /><i style={{ background: v.surface2 }} /><i style={{ background: v.accentSoft }} />
              </span>
              <span>{t(`theme.name.${p.name}`)}</span>
            </button>
          )
        })}
      </div>
      <div>
        {own('accent', dark ? preset.accentDark : preset.accentLight)}
        {own('bgLight', preset.bgLight)}
        {own('bgDark', preset.bgDark)}
      </div>
      <p className="muted small-text">{t('theme.hint')}</p>
    </>
  )
}
