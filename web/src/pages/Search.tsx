import { useInfiniteQuery, useQuery } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { api, type TypeFilter } from '../api/api'
import { useScopeOptions } from '../state/scope'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { MediaSections } from '../components/MediaSections'
import { dateSections } from '../lib/dateSections'
import { useI18n } from '../i18n'
import { useFeatures } from '../state/features'

const PAGE = 200

export function SearchPage() {
  const { t, tn, locale } = useI18n()
  const [params, setParams] = useSearchParams()
  const q = params.get('q') ?? ''
  const from = params.get('from') ?? ''
  const to = params.get('to') ?? ''
  const type = (params.get('type') ?? '') as TypeFilter
  const fav = params.get('fav') === '1'
  const scopes = useScopeOptions()
  const scope = scopes.resolve(params.get('scope'))
  const personId = params.get('personId') ?? ''
  const countryCode = params.get('countryCode') ?? ''
  const city = params.get('city') ?? ''
  const features = useFeatures()
  const people = useQuery({ queryKey: ['people', 'named'], queryFn: () => api.people({ named: true }), enabled: features.faces })
  const places = useQuery({ queryKey: ['places', scope], queryFn: () => api.places(scope), staleTime: 60_000 })
  const placeValue = countryCode ? `${countryCode}|${city}` : ''
  const [text, setText] = useState(q)
  useEffect(() => setText(q), [q])

  const set = (patch: Record<string, string | null>) => {
    const next = new URLSearchParams(params)
    for (const [k, v] of Object.entries(patch)) {
      if (v) next.set(k, v)
      else next.delete(k)
    }
    setParams(next, { replace: true })
  }

  const active = Boolean(q || from || to || type || fav || personId || countryCode)
  const res = useInfiniteQuery({
    queryKey: ['search', q, from, to, type, fav, scope, personId, countryCode, city],
    queryFn: ({ pageParam }) => api.search({ q, from, to, type, favorite: fav, scope, personId: personId || undefined, countryCode, city, offset: pageParam, limit: PAGE }),
    initialPageParam: 0,
    enabled: active,
    getNextPageParam: (last, all) => {
      const n = all.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  const media = useMemo(() => res.data?.pages.flatMap((p) => p.media) ?? [], [res.data])

  return (
    <div className="page fill">
      <PageBar title={t('nav.search')} subtitle={res.data ? tn('items', res.data.pages[0].total) : undefined} />
      <form
        className="filters"
        onSubmit={(e) => {
          e.preventDefault()
          set({ q: text.trim() || null })
        }}
      >
        <label className="field grow">
          <span>{t('search.query')}</span>
          <input type="search" value={text} onChange={(e) => setText(e.target.value)} placeholder={t('search.placeholder')} />
        </label>
        <label className="field">
          <span>{t('search.from')}</span>
          <input type="date" value={from} max={to || undefined} onChange={(e) => set({ from: e.target.value || null })} />
        </label>
        <label className="field">
          <span>{t('search.to')}</span>
          <input type="date" value={to} min={from || undefined} onChange={(e) => set({ to: e.target.value || null })} />
        </label>
        <label className="field">
          <span>{t('timeline.type')}</span>
          <select value={type} onChange={(e) => set({ type: e.target.value || null })}>
            <option value="">{t('type.all')}</option>
            <option value="image">{t('type.image')}</option>
            <option value="video">{t('type.video')}</option>
          </select>
        </label>
        <label className="field">
          <span>{t('timeline.scope')}</span>
          <select value={scope} onChange={(e) => set({ scope: e.target.value === 'all' ? null : e.target.value })}>
            {scopes.options.map((v) => (
              <option key={v} value={v}>{t(`scope.${v}`)}</option>
            ))}
          </select>
        </label>
        {features.faces && (
          <label className="field">
            <span>{t('people.filter')}</span>
            <select value={personId} onChange={(e) => set({ personId: e.target.value || null })}>
              <option value="">{t('people.anyone')}</option>
              {personId && !(people.data?.people ?? []).some((p) => String(p.id) === personId) && <option value={personId}>#{personId}</option>}
              {(people.data?.people ?? []).map((p) => (
                <option key={p.id} value={p.id}>{p.name}</option>
              ))}
            </select>
          </label>
        )}
        {((places.data?.countries.length ?? 0) > 0 || countryCode) && (
          <label className="field">
            <span>{t('places.filter')}</span>
            <select
              value={placeValue}
              onChange={(e) => {
                const [cc, c] = e.target.value.split('|')
                set({ countryCode: cc || null, city: c || null })
              }}
            >
              <option value="">{t('places.anyPlace')}</option>
              {countryCode && !(places.data?.countries ?? []).some((c) => c.countryCode === countryCode) && <option value={placeValue}>{city ? `${city}, ${countryCode}` : countryCode}</option>}
              {(places.data?.countries ?? []).map((c) => (
                <optgroup key={c.countryCode} label={c.country}>
                  <option value={`${c.countryCode}|`}>{c.country} ({c.count})</option>
                  {c.cities.map((ci) => (
                    <option key={ci.city} value={`${c.countryCode}|${ci.city}`}>{ci.city} ({ci.count})</option>
                  ))}
                </optgroup>
              ))}
            </select>
          </label>
        )}
        <label className="check">
          <input type="checkbox" checked={fav} onChange={(e) => set({ fav: e.target.checked ? '1' : null })} /> {t('search.onlyFavorites')}
        </label>
        <button type="submit" className="btn primary">{t('common.search')}</button>
        {active && <button type="button" className="btn" onClick={() => setParams({}, { replace: true })}>{t('common.clear')}</button>}
      </form>
      {!active ? (
        <EmptyState icon="search" title={t('search.emptyTitle')} text={t('search.emptyText')} />
      ) : res.isLoading ? (
        <Spinner />
      ) : res.isError ? (
        <ErrorState error={res.error} onRetry={() => void res.refetch()} />
      ) : (
        <MediaSections
          sections={dateSections(media, locale)}
          onEndReached={() => res.hasNextPage && !res.isFetchingNextPage && void res.fetchNextPage()}
          loadMore={async (offset) => (await api.search({ q, from, to, type, favorite: fav, scope, personId: personId || undefined, countryCode, city, offset, limit: PAGE })).media}
          empty={<EmptyState icon="search" title={t('search.noResults')} text={t('search.noResultsText')} />}
        />
      )}
    </div>
  )
}
