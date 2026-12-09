import { useEffect, useRef } from 'react'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'

export const TILE_URL = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
// OSM's tile usage policy requires a Referer. The app sets Referrer-Policy: no-referrer
// globally (public link tokens live in URLs), so tile requests opt back in to sending
// only the site origin, never the path.
export const TILE_REFERRER_POLICY = 'strict-origin-when-cross-origin' as const
export const TILE_ATTR = '&copy; OpenStreetMap contributors'

export const pinIcon = L.divIcon({ className: 'pin-icon', html: '<span></span>', iconSize: [22, 22], iconAnchor: [11, 22] })

/** Small non-interactive-by-default map with a single marker. */
export function MiniMap({ lat, lon, zoom = 13, interactive = false }: { lat: number; lon: number; zoom?: number; interactive?: boolean }) {
  const ref = useRef<HTMLDivElement>(null)
  useEffect(() => {
    const el = ref.current
    if (!el) return
    const map = L.map(el, {
      center: [lat, lon],
      zoom,
      zoomControl: interactive,
      dragging: interactive,
      scrollWheelZoom: interactive,
      doubleClickZoom: interactive,
      touchZoom: interactive,
      keyboard: false,
      attributionControl: true,
    })
    L.tileLayer(TILE_URL, { maxZoom: 19, attribution: TILE_ATTR, referrerPolicy: TILE_REFERRER_POLICY }).addTo(map)
    L.marker([lat, lon], { icon: pinIcon, interactive: false }).addTo(map)
    return () => {
      map.remove()
    }
  }, [lat, lon, zoom, interactive])
  return <div ref={ref} className="minimap" />
}
