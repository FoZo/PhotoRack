import { useQueries, useQuery, useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { api, appUrls, type Scope, type TypeFilter } from '../api/api'
import { useScope } from '../state/scope'
import type { Bucket, Media } from '../api/types'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { MediaSections, type Section } from '../components/MediaSections'
import { MemoriesStrip } from '../components/MemoriesStrip'
import { useUploadUi } from '../components/UploadUi'
import { Icon } from '../components/Icon'
import { useI18n } from '../i18n'
import { groupByYear, monthRange, monthsOfYear, yearRange, zoomIn, zoomOut, ZOOM_LEVELS, type ZoomLevel } from '../lib/timeline'
import { dayKey } from '../lib/format'
import { useStored } from '../state/prefs'

/** Card with cover thumbnail and count for a year or a month in the zoomed-out timeline. */
function TimeCard({ title, count, range, scope, type, onOpen }: { title: string; count: number; range: { from: string; to: string }; scope: Scope; type: TypeFilter; onOpen: () => void }) {
  const { tn } = useI18n()
  const cover = useQuery({
    queryKey: ['search', 'cover', range.from, range.to, scope, type],
    queryFn: () => api.search({ from: range.from, to: range.to, scope, type, limit: 1 }),
    staleTime: 60_000,
  })
  const m = cover.data?.media[0]
  return (
    <button className="time-card folder-link" onClick={onOpen} aria-label={`${title}, ${tn('items', count)}`}>
      <div className="folder-cover">{m ? <img src={appUrls.thumb(m, 'md')} alt="" loading="lazy" /> : <Icon name="timeline" size={40} />}</div>
      <div className="folder-meta">
        <strong>{title}</strong>
        <span className="muted small-text">{tn('items', count)}</span>
      </div>
    </button>
  )
}

export function TimelinePage() {
  const { t, locale } = useI18n()
  const [scope, setScope, scopeOpts] = useScope('tl_scope')
  const [type, setType] = useStored<TypeFilter>('tl_type', '')
  const [zoom, setZoom] = useStored<ZoomLevel>('tl_zoom', 'days')
  const [year, setYear] = useState<number | null>(null)
  const [focusMonth, setFocusMonth] = useState<string | null>(null)
  const [requested, setRequested] = useState<string[]>([])
  const upload = useUploadUi()
  const qc = useQueryClient()

  useEffect(() => setRequested([]), [scope, type])

  const buckets = useQuery({ queryKey: ['buckets', scope, type], queryFn: () => api.buckets(scope, type) })
  const months = useQueries({
    queries: requested.map((m) => ({
      queryKey: ['timeline', m, scope, type],
      queryFn: () => api.timeline(m, scope, type),
      staleTime: 30_000,
    })),
  })
  const loaded = useMemo(() => {
    const map = new Map<string, Media[]>()
    requested.forEach((m, i) => {
      const d = months[i]?.data
      if (d) map.set(m, d.media)
    })
    return map
  }, [requested, months])

  const years = useMemo(() => groupByYear(buckets.data?.buckets ?? []), [buckets.data])
  const activeYear = year !== null && years.some((y) => y.year === year) ? year : years[0]?.year ?? null

  const changeZoom = useCallback(
    (next: ZoomLevel) => {
      if (next === 'days' && zoom !== 'days') {
        const ms = activeYear !== null ? monthsOfYear(buckets.data?.buckets ?? [], activeYear) : []
        setFocusMonth(ms[0] ? `m:${ms[0].month}` : null)
      }
      setZoom(next)
    },
    [zoom, setZoom, activeYear, buckets.data],
  )
  // Ctrl+wheel, pinch and +/- zoom between the levels
  const wrap = useRef<HTMLDivElement>(null)
  const zoomRef = useRef({ zoom, changeZoom })
  zoomRef.current = { zoom, changeZoom }
  useEffect(() => {
    const el = wrap.current
    if (!el) return
    let last = 0
    const step = (dir: 1 | -1) => {
      const now = Date.now()
      if (now - last < 350) return
      last = now
      const { zoom: z, changeZoom: cz } = zoomRef.current
      const next = dir > 0 ? zoomIn(z) : zoomOut(z)
      if (next !== z) cz(next)
    }
    const onWheel = (e: WheelEvent) => {
      if (!e.ctrlKey) return
      e.preventDefault()
      step(e.deltaY < 0 ? 1 : -1)
    }
    let startDist = 0
    const dist = (t: TouchList) => Math.hypot(t[0].clientX - t[1].clientX, t[0].clientY - t[1].clientY)
    const onTouchStart = (e: TouchEvent) => {
      startDist = e.touches.length === 2 ? dist(e.touches) : 0
    }
    const onTouchMove = (e: TouchEvent) => {
      if (e.touches.length !== 2 || !startDist) return
      const r = dist(e.touches) / startDist
      if (r > 1.3) {
        startDist = 0
        step(1)
      } else if (r < 0.75) {
        startDist = 0
        step(-1)
      }
    }
    const onKey = (e: KeyboardEvent) => {
      const tag = (e.target as HTMLElement)?.tagName
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || e.ctrlKey || e.metaKey || e.altKey) return
      if (document.querySelector('.lightbox, dialog[open]')) return
      if (e.key === '+' || e.key === '=') step(1)
      else if (e.key === '-' || e.key === '_') step(-1)
    }
    el.addEventListener('wheel', onWheel, { passive: false })
    el.addEventListener('touchstart', onTouchStart, { passive: true })
    el.addEventListener('touchmove', onTouchMove, { passive: true })
    window.addEventListener('keydown', onKey)
    return () => {
      el.removeEventListener('wheel', onWheel)
      el.removeEventListener('touchstart', onTouchStart)
      el.removeEventListener('touchmove', onTouchMove)
      window.removeEventListener('keydown', onKey)
    }
  }, [])

  const request = useCallback((m: string) => setRequested((r) => (r.includes(m) ? r : [...r, m])), [])

  const sections = useMemo<Section[]>(() => {
    const out: Section[] = []
    const monthFmt = new Intl.DateTimeFormat(locale, { month: 'long', year: 'numeric' })
    const dayFmt = new Intl.DateTimeFormat(locale, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })
    for (const b of buckets.data?.buckets ?? []) {
      const [y, mo] = b.month.split('-').map(Number)
      const label = monthFmt.format(new Date(y, mo - 1, 1))
      const media = loaded.get(b.month)
      const scrub = { year: y, month: mo, label }
      if (!media) {
        out.push({ key: `m:${b.month}`, title: label, level: 'month', items: null, count: b.count, scrub,
          onVisible: () => request(b.month),
          load: async () => {
            const d = await qc.fetchQuery({ queryKey: ['timeline', b.month, scope, type], queryFn: () => api.timeline(b.month, scope, type), staleTime: 30_000 })
            request(b.month)
            return d.media
          },
        })
        continue
      }
      out.push({ key: `m:${b.month}`, title: label, level: 'month', items: [], count: media.length, scrub })
      let cur: Media[] = []
      let curKey = ''
      const flush = () => {
        if (cur.length) out.push({ key: `d:${curKey}`, title: dayFmt.format(new Date(cur[0].takenAt)), level: 'day', items: cur, count: cur.length })
      }
      for (const m of media) {
        const k = dayKey(m.takenAt)
        if (k !== curKey) {
          flush()
          cur = []
          curKey = k
        }
        cur.push(m)
      }
      flush()
    }
    return out
  }, [buckets.data, loaded, locale, request, qc, scope, type])

  return (
    <div className="page fill">
      <PageBar title={t('nav.timeline')}>
        <Segmented
          label={t('timeline.zoom')}
          value={zoom}
          onChange={changeZoom}
          options={ZOOM_LEVELS.map((z) => ({ value: z, label: t(`timeline.zoom.${z}`) }))}
        />
        <Segmented
          label={t('timeline.scope')}
          value={scope}
          onChange={setScope}
          options={scopeOpts.map((v) => ({ value: v, label: t(`scope.${v}`) }))}
        />
        <Segmented
          label={t('timeline.type')}
          value={type}
          onChange={setType}
          options={[
            { value: '', label: t('common.all') },
            { value: 'image', label: t('common.photos') },
            { value: 'video', label: t('common.videos') },
          ]}
        />
      </PageBar>
      <div className="timeline-body" ref={wrap}>
      {buckets.isLoading ? (
        <Spinner />
      ) : buckets.isError ? (
        <ErrorState error={buckets.error} onRetry={() => void buckets.refetch()} />
      ) : zoom === 'years' || zoom === 'months' ? (
        <div className="grid-scroll time-levels">
          {years.length === 0 ? (
            <EmptyState icon="timeline" title={t('timeline.emptyTitle')} text={t('timeline.emptyText')} />
          ) : zoom === 'years' ? (
            <div className="folder-grid time-grid">
              {years.map((y) => (
                <TimeCard
                  key={y.year}
                  title={String(y.year)}
                  count={y.count}
                  range={yearRange(y.year)}
                  scope={scope}
                  type={type}
                  onOpen={() => {
                    setYear(y.year)
                    setZoom('months')
                  }}
                />
              ))}
            </div>
          ) : (
            <>
              <nav className="crumbs" aria-label={t('timeline.zoom')}>
                <button className="crumb" onClick={() => setZoom('years')}>{t('timeline.zoom.years')}</button>
                <span className="crumb-wrap"><Icon name="right" size={14} /></span>
                <select aria-label={t('timeline.year')} value={activeYear ?? ''} onChange={(e) => setYear(Number(e.target.value))}>
                  {years.map((y) => <option key={y.year} value={y.year}>{y.year}</option>)}
                </select>
              </nav>
              <div className="folder-grid time-grid">
                {monthsOfYear(buckets.data?.buckets ?? [], activeYear ?? 0).map((b: Bucket) => (
                  <TimeCard
                    key={b.month}
                    title={new Intl.DateTimeFormat(locale, { month: 'long' }).format(new Date(Number(b.month.slice(0, 4)), Number(b.month.slice(5, 7)) - 1, 1))}
                    count={b.count}
                    range={monthRange(b.month)}
                    scope={scope}
                    type={type}
                    onOpen={() => {
                      setFocusMonth(`m:${b.month}`)
                      setZoom('days')
                    }}
                  />
                ))}
              </div>
            </>
          )}
        </div>
      ) : (
        <MediaSections
          scrollToKey={focusMonth}
          sections={sections}
          scrubber
          header={<MemoriesStrip />}
          empty={
            <EmptyState icon="timeline" title={t('timeline.emptyTitle')} text={t('timeline.emptyText')}>
              <button className="btn primary" onClick={() => upload.pickFiles()}>
                {t('upload.button')}
              </button>
            </EmptyState>
          }
        />
      )}
      </div>
    </div>
  )
}
