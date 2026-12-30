import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { DevelopRecipe, DevelopSettings, FilmLook, Media } from '../api/types'
import { useI18n, type TKey } from '../i18n'
import { IDENTITY, addPoint, isIdentity, movePoint, removePoint, sampleCurve, type CurvePoint } from '../lib/curve'
import { APPROXIMATE, NEUTRAL, applyRecipe, filmRecipe, lookOf, type Recipe } from '../lib/recipes'
import { useMe } from '../state/auth'
import { useDialogs } from '../state/confirm'
import { DevelopView } from './DevelopView'
import { Icon } from './Icon'

// The RAW editor: sliders like a RAW converter's, a live preview rendered by the server from the RAW
// data, and Save, which makes a JPEG next to the RAW file (the RAW file is never changed).

interface Props {
  /** The RAW file's media id. */
  rawId: number
  onClose: () => void
  onSaved: (m: Media, replaced: boolean) => void
}

const BANDS = ['red', 'orange', 'yellow', 'green', 'aqua', 'blue', 'purple', 'magenta'] as const
const BAND_COLORS = ['#e53935', '#fb8c00', '#fdd835', '#43a047', '#00acc1', '#1e88e5', '#8e24aa', '#d81b60']

type SliderKey = Exclude<keyof DevelopSettings, 'curves' | 'hsl' | 'film' | 'filmAmount'>
type Channel = keyof DevelopSettings['curves']
type HslPart = keyof DevelopSettings['hsl']

const GROUPS: { title: TKey; sliders: { key: SliderKey; min: number; max: number; step?: number }[] }[] = [
  {
    title: 'develop.light',
    sliders: [
      { key: 'exposure', min: -5, max: 5, step: 0.05 },
      { key: 'contrast', min: -100, max: 100 },
      { key: 'highlights', min: -100, max: 100 },
      { key: 'shadows', min: -100, max: 100 },
      { key: 'whites', min: -100, max: 100 },
      { key: 'blacks', min: -100, max: 100 },
    ],
  },
  {
    title: 'develop.color',
    sliders: [
      { key: 'temperature', min: -100, max: 100 },
      { key: 'tint', min: -100, max: 100 },
      { key: 'vibrance', min: -100, max: 100 },
      { key: 'saturation', min: -100, max: 100 },
    ],
  },
  {
    title: 'develop.detail',
    sliders: [
      { key: 'sharpen', min: 0, max: 100 },
      { key: 'denoise', min: 0, max: 100 },
    ],
  },
]

const CHANNELS: { key: Channel; label: string; color: string }[] = [
  { key: 'rgb', label: 'RGB', color: 'var(--text)' },
  { key: 'r', label: 'R', color: '#e53935' },
  { key: 'g', label: 'G', color: '#43a047' },
  { key: 'b', label: 'B', color: '#1e88e5' },
]

/** The settings as the server takes them: a curve that changes nothing is sent empty. */
function forServer(s: DevelopSettings): DevelopSettings {
  const c = (p: CurvePoint[]) => (isIdentity(p) ? [] : p)
  return { ...s, curves: { rgb: c(s.curves.rgb), r: c(s.curves.r), g: c(s.curves.g), b: c(s.curves.b) } }
}

const same = (a: DevelopSettings, b: DevelopSettings) => JSON.stringify(forServer(a)) === JSON.stringify(forServer(b))

const signed = (v: number, digits = 0) => `${v > 0 ? '+' : ''}${v.toFixed(digits)}`

export function Develop({ rawId, onClose, onSaved }: Props) {
  const { t } = useI18n()
  const { confirm } = useDialogs()
  const state = useQuery({ queryKey: ['develop', rawId], queryFn: () => api.develop(rawId), gcTime: 0 })
  const [settings, setSettings] = useState<DevelopSettings | null>(null)
  const [initial, setInitial] = useState<DevelopSettings | null>(null)
  const [channel, setChannel] = useState<Channel>('rgb')
  const [hslPart, setHslPart] = useState<HslPart>('saturation')
  const [before, setBefore] = useState(false)
  const [busy, setBusy] = useState(false)

  // The stored settings, once loaded, are where editing starts.
  if (state.data && !initial) {
    const d = state.data.settings
    const s: DevelopSettings = {
      ...NEUTRAL, ...d,
      curves: { rgb: d.curves?.rgb ?? [], r: d.curves?.r ?? [], g: d.curves?.g ?? [], b: d.curves?.b ?? [] },
      hsl: { hue: d.hsl?.hue ?? NEUTRAL.hsl.hue, saturation: d.hsl?.saturation ?? NEUTRAL.hsl.saturation, luminance: d.hsl?.luminance ?? NEUTRAL.hsl.luminance },
    }
    setInitial(s)
    setSettings(s)
  }

  const preview = usePreview(rawId, settings)
  const beforePreview = usePreview(rawId, before ? NEUTRAL : null)
  const dirty = settings && initial ? !same(settings, initial) : false

  const close = useCallback(async () => {
    if (busy) return
    if (dirty && !(await confirm({ title: t('develop.title'), message: t('develop.discard'), confirmLabel: t('common.close'), danger: true }))) return
    onClose()
  }, [busy, dirty, confirm, t, onClose])

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !e.defaultPrevented) {
        e.preventDefault()
        void close()
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [close])

  const save = async () => {
    if (!settings) return
    setBusy(true)
    try {
      const r = await api.developSave(rawId, forServer(settings))
      setInitial(settings)
      onSaved(r.media, r.replaced)
    } catch (e) {
      preview.setError(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }

  const set = <K extends keyof DevelopSettings>(k: K, v: DevelopSettings[K]) => setSettings((s) => (s ? { ...s, [k]: v } : s))
  const setHsl = (part: HslPart, i: number, v: number) =>
    setSettings((s) => (s ? { ...s, hsl: { ...s.hsl, [part]: s.hsl[part].map((x, j) => (j === i ? v : x)) } } : s))
  const curve = settings ? (settings.curves[channel].length >= 2 ? settings.curves[channel] : IDENTITY) : IDENTITY

  const shown = before ? beforePreview.url ?? preview.url : preview.url
  const loading = before ? beforePreview.loading : preview.loading

  return (
    <div className="editor develop" role="dialog" aria-modal="true" aria-label={t('develop.title')}>
      <header className="editor-bar">
        <button className="icon-btn" onClick={() => void close()} disabled={busy} aria-label={t('common.close')}>
          <Icon name="close" />
        </button>
        <strong className="grow">{t('develop.title')}{state.data ? ` - ${state.data.name}` : ''}</strong>
        <button className={`btn small${before ? ' active' : ''}`} aria-pressed={before} onClick={() => setBefore(!before)} disabled={!settings} title={t('develop.beforeHint')}>
          {t('develop.before')}
        </button>
        <button className="btn small" onClick={() => setSettings(NEUTRAL)} disabled={!settings || busy || same(settings, NEUTRAL)}>
          {t('develop.reset')}
        </button>
        <button className="btn primary" onClick={() => void save()} disabled={!settings || busy}>
          {t('develop.save')}
        </button>
      </header>
      <div className="editor-body">
        <div className="editor-stage">
          <DevelopView
            rawId={rawId}
            url={shown}
            full={preview.full}
            settings={settings ? forServer(before ? NEUTRAL : settings) : null}
          />
          {(loading || !shown) && !busy && !preview.error && <div className="spinner develop-spin" role="status" aria-label={t('develop.rendering')} />}
          {before && <span className="develop-tag">{t('develop.before')}</span>}
          {(preview.error || state.isError) && (
            <div className="develop-error" role="alert">
              <Icon name="warn" /> {preview.error ?? errorMessage(state.error)}
            </div>
          )}
          {busy && (
            <div className="editor-busy" role="status">
              <div className="spinner" />
              <p>{t('develop.saving')}</p>
            </div>
          )}
        </div>
        <div className="editor-side">
          {settings && (
            <>
              <Recipes settings={settings} onApply={(look) => setSettings((s) => (s ? applyRecipe(s, look) : s))} onAmount={(v) => set('filmAmount', v)} />
              {GROUPS.map((g) => (
                <section key={g.title}>
                  <h3>{t(g.title)}</h3>
                  {g.sliders.map((sl) => (
                    <Slider
                      key={sl.key}
                      label={t(`develop.${sl.key}` as TKey)}
                      value={settings[sl.key]}
                      min={sl.min}
                      max={sl.max}
                      step={sl.step}
                      format={(v) => (sl.key === 'exposure' ? `${signed(v, 2)} EV` : sl.min < 0 ? signed(v) : String(v))}
                      onChange={(v) => set(sl.key, v)}
                    />
                  ))}
                </section>
              ))}
              <section>
                <h3>{t('develop.curve')}</h3>
                <div className="row wrap develop-tabs" role="group" aria-label={t('develop.curve')}>
                  {CHANNELS.map((c) => (
                    <button key={c.key} className={`chip${channel === c.key ? ' active' : ''}`} aria-pressed={channel === c.key} onClick={() => setChannel(c.key)}>
                      {c.label}
                    </button>
                  ))}
                  <button
                    className="btn small"
                    onClick={() => set('curves', { ...settings.curves, [channel]: [] })}
                    disabled={isIdentity(curve)}
                  >
                    {t('develop.resetCurve')}
                  </button>
                </div>
                <CurveEditor
                  points={curve}
                  color={CHANNELS.find((c) => c.key === channel)!.color}
                  label={t('develop.curve')}
                  onChange={(p) => set('curves', { ...settings.curves, [channel]: p })}
                />
                <p className="muted small-text">{t('develop.curveHint')}</p>
              </section>
              <section>
                <h3>{t('develop.mixer')}</h3>
                <div className="row wrap develop-tabs" role="group" aria-label={t('develop.mixer')}>
                  {(['hue', 'saturation', 'luminance'] as const).map((p) => (
                    <button key={p} className={`chip${hslPart === p ? ' active' : ''}`} aria-pressed={hslPart === p} onClick={() => setHslPart(p)}>
                      {t(`develop.hsl.${p}`)}
                    </button>
                  ))}
                </div>
                {BANDS.map((b, i) => (
                  <Slider
                    key={b}
                    label={t(`develop.band.${b}`)}
                    swatch={BAND_COLORS[i]}
                    value={settings.hsl[hslPart][i]}
                    min={-100}
                    max={100}
                    format={(v) => signed(v)}
                    onChange={(v) => setHsl(hslPart, i, v)}
                  />
                ))}
              </section>
              <p className="muted small-text">{state.data?.output ? t('develop.hintReplace', { name: state.data.output.name }) : t('develop.hint')}</p>
            </>
          )}
        </div>
      </div>
    </div>
  )
}

/** Ready-made looks and the user's own. Clicking the one in use takes it off again. */
function Recipes({ settings, onApply, onAmount }: {
  settings: DevelopSettings
  onApply: (look: DevelopSettings) => void
  onAmount: (v: number) => void
}) {
  const { t } = useI18n()
  const { confirm, prompt } = useDialogs()
  const qc = useQueryClient()
  const own = useQuery({ queryKey: ['develop-recipes'], queryFn: api.developRecipes })
  const films = useQuery({ queryKey: ['films'], queryFn: api.films })
  const admin = !!useMe().data?.user.isAdmin
  const files = useRef<HTMLInputElement>(null)
  const [adding, setAdding] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const look = lookOf(settings)
  const plain = same(look, NEUTRAL)
  // A film stays in use while its strength is changed.
  const inUse = (r: Recipe) => !plain && same(look.film ? { ...look, filmAmount: r.settings.filmAmount } : look, lookOf(r.settings))

  const change = async (run: () => Promise<unknown>) => {
    try {
      await run()
      setError(null)
    } catch (e) {
      setError(errorMessage(e))
    }
    await qc.invalidateQueries({ queryKey: ['develop-recipes'] })
  }
  const save = async () => {
    const name = (await prompt({ title: t('develop.recipeSave'), label: t('common.name'), confirmLabel: t('common.save') }))?.trim()
    if (!name) return
    if (own.data?.some((r) => r.name === name) && !(await confirm({ title: t('develop.recipeSave'), message: t('develop.recipeReplace', { name }), confirmLabel: t('common.save') }))) return
    await change(() => api.developRecipeSave(name, forServer(look)))
  }
  const remove = async (r: DevelopRecipe) => {
    if (await confirm({ title: t('common.delete'), message: t('develop.recipeDelete', { name: r.name }), confirmLabel: t('common.delete'), danger: true })) {
      await change(() => api.developRecipeDelete(r.id))
    }
  }
  const addFilms = async (list: File[]) => {
    // Packages often hold each look twice; the version for Display P3 would give wrong colors here.
    const usable = list.filter((f) => !/display[ _-]*p3/i.test(f.name))
    setAdding(true)
    const failed: string[] = []
    let reason = ''
    for (const f of usable) {
      try {
        await api.filmAdd(f)
      } catch (e) {
        failed.push(f.name)
        reason = errorMessage(e)
      }
    }
    setAdding(false)
    setError(failed.length ? `${reason} (${failed.join(', ')})` : usable.length ? null : t('err.bad_lut'))
    await qc.invalidateQueries({ queryKey: ['films'] })
  }
  const removeFilm = async (f: FilmLook) => {
    if (!(await confirm({ title: t('common.delete'), message: t('develop.filmDelete', { name: f.name }), confirmLabel: t('common.delete'), danger: true }))) return
    try {
      await api.filmDelete(f.id)
      if (settings.film === f.id) onApply(NEUTRAL)
      setError(null)
    } catch (e) {
      setError(errorMessage(e))
    }
    await qc.invalidateQueries({ queryKey: ['films'] })
  }
  const deletable = (r: Recipe, onDelete: () => void) => (
    <span key={r.name} className="develop-own">
      {chip(r)}
      <button className="icon-btn" onClick={onDelete} aria-label={`${t('common.delete')}: ${r.name}`} title={t('common.delete')}>
        <Icon name="close" />
      </button>
    </span>
  )
  const ownFilms = films.data?.filter((f) => f.group === 'own') ?? []
  const filmsOf = (g: FilmLook['group']) => films.data?.filter((f) => f.group === g).map(filmRecipe) ?? []
  const chip = (r: Recipe) => (
    <button key={r.name} className={`chip${inUse(r) ? ' active' : ''}`} aria-pressed={inUse(r)} onClick={() => onApply(inUse(r) ? NEUTRAL : r.settings)}>
      {r.name}
    </button>
  )
  const group = (title: string, list: Recipe[]) => (
    <details className="develop-group">
      <summary>
        {title} ({list.length})
      </summary>
      <div className="develop-recipes" role="group" aria-label={title}>
        {list.map(chip)}
      </div>
    </details>
  )
  return (
    <section>
      <h3>{t('develop.recipes')}</h3>
      {(ownFilms.length > 0 || admin) && (
        <div className="develop-recipes" role="group" aria-label={t('develop.filmsAdded')}>
          <h4>{t('develop.filmsAdded')}</h4>
          {ownFilms.map((f) => (admin ? deletable(filmRecipe(f), () => void removeFilm(f)) : chip(filmRecipe(f))))}
          {admin && (
            <>
              <button className="btn small" onClick={() => files.current?.click()} disabled={adding} title={t('develop.filmAddHint')}>
                {t('develop.filmAdd')}
              </button>
              <input
                ref={files}
                type="file"
                accept=".cube,.png"
                multiple
                hidden
                onChange={(e) => {
                  const list = [...(e.target.files ?? [])]
                  e.target.value = ''
                  if (list.length) void addFilms(list)
                }}
              />
            </>
          )}
        </div>
      )}
      {group(t('develop.recipesFilm'), filmsOf('color'))}
      {group(t('develop.recipesBw'), filmsOf('bw'))}
      {group(t('develop.recipesApprox'), APPROXIMATE)}
      <div className="develop-recipes" role="group" aria-label={t('develop.recipesOwn')}>
        <h4>{t('develop.recipesOwn')}</h4>
        {own.data?.map((r) => deletable(r, () => void remove(r)))}
        <button className="btn small" onClick={() => void save()} disabled={plain}>
          {t('develop.recipeSave')}
        </button>
      </div>
      {settings.film !== '' && (
        <Slider label={t('develop.filmAmount')} value={settings.filmAmount} min={0} max={100} format={(v) => `${v}%`} onChange={onAmount} reset={100} />
      )}
      {(error || own.isError || films.isError) && <p className="small-text" role="alert">{error ?? errorMessage(own.error ?? films.error)}</p>}
      <p className="muted small-text">{t('develop.recipesHint')}</p>
    </section>
  )
}

/**
 * Renders previews of the settings on the server, one at a time: while one is being made, only the
 * newest settings wait, so dragging a slider updates the picture as fast as the server can.
 * null settings make nothing.
 */
function usePreview(rawId: number, settings: DevelopSettings | null) {
  const [url, setUrl] = useState<string | null>(null)
  const [full, setFull] = useState<[number, number] | null>(null)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const busy = useRef(false)
  const pending = useRef<DevelopSettings | null>(null)
  const alive = useRef(true)
  const current = useRef<string | null>(null)

  useEffect(() => {
    alive.current = true
    return () => {
      alive.current = false
      if (current.current) URL.revokeObjectURL(current.current)
      current.current = null
    }
  }, [])

  const run = useCallback(
    async (s: DevelopSettings) => {
      pending.current = s
      if (busy.current) return
      busy.current = true
      setLoading(true)
      while (pending.current && alive.current) {
        const next = pending.current
        pending.current = null
        try {
          const { blob, full: size } = await api.developPreview(rawId, forServer(next))
          if (!alive.current) break
          if (size) setFull((f) => (f && f[0] === size[0] && f[1] === size[1] ? f : size))
          const u = URL.createObjectURL(blob)
          if (current.current) URL.revokeObjectURL(current.current)
          current.current = u
          setUrl(u)
          setError(null)
        } catch (e) {
          if (alive.current) setError(errorMessage(e))
        }
      }
      busy.current = false
      if (alive.current) setLoading(false)
    },
    [rawId],
  )

  const key = useMemo(() => (settings ? JSON.stringify(forServer(settings)) : null), [settings])
  useEffect(() => {
    if (!key) return
    const tm = window.setTimeout(() => void run(JSON.parse(key) as DevelopSettings), 40)
    return () => window.clearTimeout(tm)
  }, [key, run])

  return { url, full, loading, error, setError }
}

function Slider({ label, value, min, max, step = 1, format, swatch, reset = 0, onChange }: {
  label: string
  value: number
  min: number
  max: number
  step?: number
  format: (v: number) => string
  swatch?: string
  /** The value a double click sets. */
  reset?: number
  onChange: (v: number) => void
}) {
  return (
    <label className="slider">
      <span>
        <span className="develop-label">
          {swatch && <i className="develop-swatch" style={{ background: swatch }} />}
          {label}
        </span>
        <output>{format(value)}</output>
      </span>
      <input type="range" min={min} max={max} step={step} value={value} onChange={(e) => onChange(Number(e.target.value))} onDoubleClick={() => onChange(reset)} />
    </label>
  )
}

/** Points on a square: click to add, drag to move, double-click to remove. */
function CurveEditor({ points, color, label, onChange }: { points: CurvePoint[]; color: string; label: string; onChange: (p: CurvePoint[]) => void }) {
  const ref = useRef<SVGSVGElement>(null)
  const drag = useRef<number | null>(null)
  const pos = (e: React.PointerEvent | React.MouseEvent): [number, number] => {
    const r = ref.current!.getBoundingClientRect()
    return [(e.clientX - r.left) / r.width, 1 - (e.clientY - r.top) / r.height]
  }
  const nearest = (x: number, y: number) => {
    let best = -1
    let bd = 0.05
    points.forEach(([px, py], i) => {
      const d = Math.hypot(px - x, py - y)
      if (d < bd) {
        bd = d
        best = i
      }
    })
    return best
  }
  const path = useMemo(() => {
    const s = sampleCurve(points, 100)
    return s.map((y, i) => `${i ? 'L' : 'M'}${i} ${(100 - y * 100).toFixed(2)}`).join(' ')
  }, [points])
  return (
    <svg
      ref={ref}
      className="develop-curve"
      viewBox="0 0 100 100"
      preserveAspectRatio="none"
      role="img"
      aria-label={label}
      onPointerDown={(e) => {
        const [x, y] = pos(e)
        let i = nearest(x, y)
        if (i < 0) {
          const a = addPoint(points, x, y)
          if (!a) return
          onChange(a.pts)
          i = a.index
        }
        drag.current = i
        e.currentTarget.setPointerCapture(e.pointerId)
      }}
      onPointerMove={(e) => {
        if (drag.current === null) return
        const [x, y] = pos(e)
        onChange(movePoint(points, drag.current, x, y))
      }}
      onPointerUp={() => (drag.current = null)}
      onPointerCancel={() => (drag.current = null)}
      onDoubleClick={(e) => {
        const [x, y] = pos(e)
        const i = nearest(x, y)
        if (i > 0) onChange(removePoint(points, i))
      }}
    >
      {[25, 50, 75].map((v) => (
        <g key={v} className="develop-grid">
          <line x1={v} y1={0} x2={v} y2={100} />
          <line x1={0} y1={v} x2={100} y2={v} />
        </g>
      ))}
      <line className="develop-diag" x1={0} y1={100} x2={100} y2={0} />
      <path d={path} fill="none" stroke={color} strokeWidth={1.2} vectorEffect="non-scaling-stroke" />
      {points.map(([x, y], i) => (
        <circle key={i} cx={x * 100} cy={100 - y * 100} r={2.2} fill={color} />
      ))}
    </svg>
  )
}
