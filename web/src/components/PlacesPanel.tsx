import { useInfiniteQuery, useQuery } from '@tanstack/react-query'
import { useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { api, appUrls, type Scope } from '../api/api'
import type { PlaceCountry } from '../api/types'
import { useI18n } from '../i18n'
import { useLightbox } from '../state/lightbox'
import { ErrorState, Spinner } from './common'
import { Icon } from './Icon'

export interface PlaceSel {
  countryCode: string
  city?: string
  name: string
}

interface Props {
  scope: Scope
  selected: PlaceSel | null
  onSelect: (p: PlaceSel | null, lat?: number, lon?: number, zoom?: number) => void
}

const PAGE = 60

function Cover({ id, version }: { id: number | null; version: string | null }) {
  // A thumbnail that cannot be loaded shows the map icon, not a broken image.
  const src = id ? appUrls.thumb({ id, thumbVersion: version ?? '' }, 'sm') : null
  const [failed, setFailed] = useState<string | null>(null)
  return (
    <span className="place-cover">
      {src && failed !== src ? <img src={src} alt="" loading="lazy" onError={() => setFailed(src)} /> : <Icon name="map" size={18} />}
    </span>
  )
}

/** Countries -> cities with counts; picking one flies the map there and lists its media. */
export function PlacesPanel({ scope, selected, onSelect }: Props) {
  const { t, tn } = useI18n()
  const q = useQuery({ queryKey: ['places', scope], queryFn: () => api.places(scope) })
  const [open, setOpen] = useState<Set<string>>(new Set())
  const toggle = (cc: string) =>
    setOpen((s) => {
      const n = new Set(s)
      if (n.has(cc)) n.delete(cc)
      else n.add(cc)
      return n
    })
  return (
    <div className="places-panel">
      {selected ? (
        <PlaceMedia scope={scope} place={selected} onBack={() => onSelect(null)} />
      ) : q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (q.data?.countries.length ?? 0) === 0 ? (
        <p className="muted pad">{t('places.empty')}</p>
      ) : (
        <ul className="places-list">
          {q.data!.countries.map((c: PlaceCountry) => {
            const isOpen = open.has(c.countryCode)
            return (
              <li key={c.countryCode}>
                <div className="place-row">
                  <button className="place-toggle" aria-expanded={isOpen} aria-label={`${c.country} - ${t('places.cities')}`} onClick={() => toggle(c.countryCode)}>
                    <Icon name={isOpen ? 'down' : 'right'} size={14} />
                  </button>
                  <button className="place-main" onClick={() => onSelect({ countryCode: c.countryCode, name: c.country }, c.lat, c.lon, 5)}>
                    <Cover id={c.coverId} version={c.coverThumbVersion} />
                    <span className="grow"><strong>{c.country}</strong></span>
                    <span className="muted small-text">{c.count}</span>
                  </button>
                </div>
                {isOpen && (
                  <ul className="places-cities">
                    {c.cities.map((ci) => (
                      <li key={ci.city}>
                        <button className="place-main" onClick={() => onSelect({ countryCode: c.countryCode, city: ci.city, name: `${ci.city}, ${c.country}` }, ci.lat, ci.lon, 11)}>
                          <Cover id={ci.coverId} version={ci.coverThumbVersion} />
                          <span className="grow">{ci.city}{ci.region && ci.region !== ci.city ? <span className="muted small-text"> - {ci.region}</span> : null}</span>
                          <span className="muted small-text">{tn('items', ci.count)}</span>
                        </button>
                      </li>
                    ))}
                  </ul>
                )}
              </li>
            )
          })}
        </ul>
      )}
      <p className="muted small-text places-attr">{t('places.attribution')}</p>
    </div>
  )
}

function PlaceMedia({ scope, place, onBack }: { scope: Scope; place: PlaceSel; onBack: () => void }) {
  const { t, tn } = useI18n()
  const lb = useLightbox()
  const res = useInfiniteQuery({
    queryKey: ['search', 'place', place.countryCode, place.city ?? '', scope],
    queryFn: ({ pageParam }) => api.search({ countryCode: place.countryCode, city: place.city, scope, offset: pageParam, limit: PAGE }),
    initialPageParam: 0,
    getNextPageParam: (last, all) => {
      const n = all.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  const media = useMemo(() => res.data?.pages.flatMap((p) => p.media) ?? [], [res.data])
  const total = res.data?.pages[0].total ?? 0
  const searchUrl = `/search?countryCode=${encodeURIComponent(place.countryCode)}${place.city ? `&city=${encodeURIComponent(place.city)}` : ''}`
  return (
    <div className="place-media">
      <div className="place-media-head">
        <button className="btn small" onClick={onBack}><Icon name="left" size={14} /> {t('places.clear')}</button>
        <strong>{place.name}</strong>
        <span className="muted small-text">{tn('items', total)}</span>
      </div>
      {res.isLoading ? (
        <Spinner />
      ) : res.isError ? (
        <ErrorState error={res.error} onRetry={() => void res.refetch()} />
      ) : (
        <>
          <div className="place-thumbs">
            {media.map((m) => (
              <button
                key={m.id}
                className="place-thumb"
                aria-label={m.name}
                onClick={() =>
                  lb.open(media, m.id, {
                    loadMore: async (loaded) => {
                      const more = (await api.search({ countryCode: place.countryCode, city: place.city, scope, offset: loaded.length, limit: PAGE })).media
                      return more.length ? more : null
                    },
                  })
                }
              >
                <img src={appUrls.thumb(m, 'sm')} alt="" loading="lazy" />
              </button>
            ))}
          </div>
          {res.hasNextPage && (
            <button className="btn small" disabled={res.isFetchingNextPage} onClick={() => void res.fetchNextPage()}>{t('places.loadMore')}</button>
          )}
          <Link className="btn small" to={searchUrl}>{t('places.openAll')}</Link>
        </>
      )}
    </div>
  )
}
