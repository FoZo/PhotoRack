import { useQuery } from '@tanstack/react-query'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { useEffect, useRef, useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { api } from '../api/api'
import { useScope } from '../state/scope'
import { errorMessage } from '../api/client'
import type { MapPoint } from '../api/types'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { TILE_ATTR, TILE_REFERRER_POLICY, TILE_URL } from '../components/MiniMap'
import { Icon } from '../components/Icon'
import { PlacesPanel, type PlaceSel } from '../components/PlacesPanel'
import { tGlobal, useI18n } from '../i18n'
import { useLightbox } from '../state/lightbox'
import { useStored } from '../state/prefs'
import { useToast } from '../state/toast'

const CELL = 64 // cluster cell size in px
const MAX_ZOOM = 18

interface Cluster {
  lat: number
  lon: number
  points: MapPoint[]
}

/** Aborts in-flight thumbnail requests of a removed marker so they cannot starve other requests. */
function cancelImages(root: HTMLElement | undefined) {
  root?.querySelectorAll('img').forEach((img) => img.removeAttribute('src'))
}

/** Grid clustering in screen space at the current zoom. */
function cluster(map: L.Map, points: MapPoint[]): Cluster[] {
  const cells = new Map<string, MapPoint[]>()
  const bounds = map.getBounds().pad(0.3)
  for (const p of points) {
    if (!bounds.contains([p.lat, p.lon])) continue
    const pt = map.project([p.lat, p.lon])
    const key = `${Math.floor(pt.x / CELL)}:${Math.floor(pt.y / CELL)}`
    const arr = cells.get(key)
    if (arr) arr.push(p)
    else cells.set(key, [p])
  }
  return [...cells.values()].map((pts) => ({
    lat: pts.reduce((a, p) => a + p.lat, 0) / pts.length,
    lon: pts.reduce((a, p) => a + p.lon, 0) / pts.length,
    points: pts,
  }))
}

export function MapPage() {
  const { t } = useI18n()
  const toast = useToast()
  const lb = useLightbox()
  const [scope, setScope, scopeOpts] = useScope('map_scope')
  const [params] = useSearchParams()
  const q = useQuery({ queryKey: ['map', scope], queryFn: () => api.map(scope) })
  const el = useRef<HTMLDivElement>(null)
  const mapRef = useRef<L.Map | null>(null)
  const layer = useRef<L.LayerGroup | null>(null)
  const pointsRef = useRef<MapPoint[]>([])
  const [ready, setReady] = useState(false)
  const [panel, setPanel] = useStored<boolean>('map_panel', window.innerWidth > 860)
  const [place, setPlace] = useState<PlaceSel | null>(null)
  const initial = useRef({ lat: params.get('lat'), lon: params.get('lon') })

  // Markers are keyed by cluster membership so unchanged clusters keep their DOM (and loaded thumbnail)
  // across pan/zoom instead of re-requesting every image on each move.
  const markers = useRef(new Map<string, L.Marker>())

  const render = () => {
    const map = mapRef.current
    const lg = layer.current
    if (!map || !lg) return
    const next = new Set<string>()
    for (const c of cluster(map, pointsRef.current)) {
      const first = c.points[0]
      const n = c.points.length
      const key = `${n}:${c.points.map((p) => p.id).join(',')}`
      next.add(key)
      if (markers.current.has(key)) continue
      const icon = L.divIcon({
        className: 'cluster-icon',
        html: `<div class="cluster-thumb"><img src="/api/v1/media/${first.id}/thumb/sm?v=${encodeURIComponent(first.thumbVersion)}" alt="" decoding="async">${n > 1 ? `<span>${n}</span>` : ''}</div>`,
        iconSize: [52, 52],
        iconAnchor: [26, 26],
      })
      const marker = L.marker([c.lat, c.lon], { icon, keyboard: true, title: String(n) })
      marker.on('click', () => {
        if (n > 1 && map.getZoom() < MAX_ZOOM) {
          map.fitBounds(L.latLngBounds(c.points.map((p) => [p.lat, p.lon] as [number, number])).pad(0.2), { maxZoom: MAX_ZOOM })
          return
        }
        const ids = c.points.slice(0, 300).map((p) => p.id)
        Promise.all(ids.map((id) => api.media(id)))
          .then((list) => list.length && lb.open(list, list[0].id))
          .catch((e) => toast.error(errorMessage(e)))
      })
      marker.addTo(lg)
      markers.current.set(key, marker)
    }
    for (const [key, marker] of markers.current) {
      if (next.has(key)) continue
      cancelImages(marker.getElement())
      lg.removeLayer(marker)
      markers.current.delete(key)
    }
  }
  const renderRef = useRef(render)
  renderRef.current = render

  useEffect(() => {
    const node = el.current
    if (!node) return
    const lat = Number(initial.current.lat)
    const lon = Number(initial.current.lon)
    const hasView = initial.current.lat !== null && initial.current.lon !== null && isFinite(lat) && isFinite(lon)
    const map = L.map(node, { center: hasView ? [lat, lon] : [30, 10], zoom: hasView ? 15 : 2, worldCopyJump: true })
    L.tileLayer(TILE_URL, { maxZoom: 19, attribution: `${TILE_ATTR} | ${tGlobal('places.attribution')}`, referrerPolicy: TILE_REFERRER_POLICY }).addTo(map)
    layer.current = L.layerGroup().addTo(map)
    mapRef.current = map
    const onMove = () => renderRef.current()
    map.on('moveend', onMove)
    setReady(true)
    const known = markers.current
    return () => {
      map.off('moveend', onMove)
      node.querySelectorAll('.cluster-thumb img').forEach((img) => img.removeAttribute('src'))
      known.clear()
      layer.current = null
      map.remove()
      mapRef.current = null
      setReady(false)
    }
  }, [])

  useEffect(() => {
    const pts = q.data?.points ?? []
    pointsRef.current = pts
    // a new data set (scope change) invalidates every marker
    for (const m of markers.current.values()) {
      cancelImages(m.getElement())
      layer.current?.removeLayer(m)
    }
    markers.current.clear()
    const map = mapRef.current
    if (!map || !ready) return
    if (pts.length && initial.current.lat === null) {
      map.fitBounds(L.latLngBounds(pts.map((p) => [p.lat, p.lon] as [number, number])).pad(0.1), { maxZoom: 12 })
    }
    renderRef.current()
  }, [q.data, ready])

  const selectPlace = (p: PlaceSel | null, lat?: number, lon?: number, zoom?: number) => {
    setPlace(p)
    if (p && lat !== undefined && lon !== undefined) mapRef.current?.flyTo([lat, lon], zoom ?? 8, { duration: 1 })
  }

  const empty = q.data && q.data.points.length === 0
  return (
    <div className="page fill">
      <PageBar title={t('nav.map')} subtitle={q.data ? t('map.count', { n: q.data.points.length }) : undefined}>
        <Segmented
          label={t('timeline.scope')}
          value={scope}
          onChange={setScope}
          options={scopeOpts.map((v) => ({ value: v, label: t(`scope.${v}`) }))}
        />
        <button className={`btn small${panel ? ' on' : ''}`} aria-pressed={panel} onClick={() => setPanel(!panel)}>
          <Icon name="globe" size={16} /> {t('places.title')}
        </button>
      </PageBar>
      <div className={`map-wrap${panel ? ' with-panel' : ''}`}>
        <div ref={el} className="bigmap" />
        {panel && (
          <aside className="map-panel" aria-label={t('places.togglePanel')}>
            <h2>{t('places.title')}</h2>
            <p className="muted small-text">{t('places.panelHint')}</p>
            <PlacesPanel scope={scope} selected={place} onSelect={selectPlace} />
          </aside>
        )}
        {q.isLoading && <div className="map-overlay"><Spinner /></div>}
        {q.isError && <div className="map-overlay"><ErrorState error={q.error} onRetry={() => void q.refetch()} /></div>}
        {empty && (
          <div className="map-overlay passive">
            <EmptyState icon="map" title={t('map.emptyTitle')} text={t('map.emptyText')} />
          </div>
        )}
      </div>
    </div>
  )
}
