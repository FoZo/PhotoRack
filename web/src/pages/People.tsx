import { useInfiniteQuery, useQuery, useQueryClient } from '@tanstack/react-query'
import { useEffect, useMemo, useRef, useState } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom'
import { api, personThumbUrl } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Person } from '../api/types'
import { Dialog } from '../components/Dialog'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { useScope, useScopeOptions } from '../state/scope'
import { Icon } from '../components/Icon'
import { MediaSections } from '../components/MediaSections'
import { useI18n } from '../i18n'
import { arrowNavigate } from '../lib/gridnav'
import { useFeatures } from '../state/features'
import { useToast } from '../state/toast'
import { useStored } from '../state/prefs'
import { byAlbum, byFolder, byMonth, GROUP_ORDERS, PERSON_SORTS, type AlbumRef, type GroupOrder, type PersonSort } from '../lib/personSections'

const PAGE = 200

function useInvalidatePeople() {
  const qc = useQueryClient()
  return () => Promise.all([qc.invalidateQueries({ queryKey: ['people'] }), qc.invalidateQueries({ queryKey: ['person'] }), qc.invalidateQueries({ queryKey: ['search'] })])
}

/** Picks any person of the user (named ones first), to merge the selected people into. */
function PickPersonDialog({ exclude, onPick, onClose }: { exclude: number[]; onPick: (p: Person) => void; onClose: () => void }) {
  const { t, tn } = useI18n()
  const [filter, setFilter] = useState('')
  const all = useQuery({ queryKey: ['people', true], queryFn: () => api.people({ hidden: true }) })
  const f = filter.trim().toLowerCase()
  const list = (all.data?.people ?? []).filter((p) => !exclude.includes(p.id) && (f === '' || p.name.toLowerCase().includes(f)))
  return (
    <Dialog open onClose={onClose} title={t('people.mergeInto')} footer={<button className="btn" onClick={onClose}>{t('common.cancel')}</button>}>
      {all.isLoading ? (
        <Spinner />
      ) : all.isError ? (
        <ErrorState error={all.error} onRetry={() => void all.refetch()} />
      ) : (
        <>
          <input type="search" autoFocus aria-label={t('people.search')} placeholder={t('people.search')} value={filter} onChange={(e) => setFilter(e.target.value)} />
          <ul className="list person-pick">
            {list.slice(0, 300).map((p) => (
              <li key={p.id}>
                <button className="list-btn" onClick={() => onPick(p)}>
                  <img className="person-mini" src={personThumbUrl(p)} alt="" loading="lazy" />
                  <span className="grow">{p.name || t('people.unnamed')}</span>
                  <span className="muted small-text">{tn('people.photos', p.faceCount)}</span>
                </button>
              </li>
            ))}
            {list.length === 0 && <li className="muted">{t('people.noMatch')}</li>}
          </ul>
        </>
      )}
    </Dialog>
  )
}

/** Inline rename: shows the name as a button, turns into an input on click. */
function InlineName({ person, className }: { person: Person; className?: string }) {
  const { t } = useI18n()
  const toast = useToast()
  const inval = useInvalidatePeople()
  const [editing, setEditing] = useState(false)
  const [val, setVal] = useState(person.name)
  const save = async () => {
    const n = val.trim()
    setEditing(false)
    if (n === person.name) return
    try {
      await api.updatePerson(person.id, { name: n })
      await inval()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  if (!editing)
    return (
      <button
        className={`inline-name ${className ?? ''}`}
        title={t('people.rename')}
        onClick={() => {
          setVal(person.name)
          setEditing(true)
        }}
      >
        {person.name || <span className="muted">{t('people.unnamed')}</span>} <Icon name="edit" size={12} />
      </button>
    )
  return (
    <input
      className="inline-name-input"
      autoFocus
      value={val}
      maxLength={80}
      aria-label={t('people.rename')}
      placeholder={t('people.namePlaceholder')}
      onChange={(e) => setVal(e.target.value)}
      onBlur={() => void save()}
      onKeyDown={(e) => {
        if (e.key === 'Enter') void save()
        else if (e.key === 'Escape') setEditing(false)
      }}
    />
  )
}

function MergeDialog({ people, onClose, onDone, title, keepId }: { people: Person[]; onClose: () => void; onDone: (target: Person) => void; title?: string; keepId?: number }) {
  const { t, tn } = useI18n()
  const toast = useToast()
  // the named one stays by default: an unnamed person merges into a named one
  const [keep, setKeep] = useState(keepId ?? (people.find((p) => p.name) ?? people[0])?.id)
  const [busy, setBusy] = useState(false)
  const run = async () => {
    const target = people.find((p) => p.id === keep)
    if (!target) return
    setBusy(true)
    try {
      await api.mergePeople(target.id, people.filter((p) => p.id !== target.id).map((p) => p.id))
      toast.success(t('people.merged'))
      onDone(target)
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }
  return (
    <Dialog
      open
      onClose={onClose}
      title={title ?? t('people.mergeTitle')}
      footer={
        <>
          <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
          <button className="btn primary" disabled={busy || people.length < 2} onClick={() => void run()}>{t('people.mergeConfirm')}</button>
        </>
      }
    >
      <p className="muted">{t('people.mergeChoose')}</p>
      <div role="radiogroup" className="list person-pick">
        {people.map((p) => (
          <label key={p.id} className="list-btn">
            <input type="radio" name="keep" checked={keep === p.id} onChange={() => setKeep(p.id)} />
            <img className="person-mini" src={personThumbUrl(p)} alt="" />
            <span className="grow">{p.name || t('people.unnamed')}</span>
            <span className="muted small-text">{tn('people.photos', p.faceCount)}</span>
          </label>
        ))}
      </div>
    </Dialog>
  )
}

/** People loaded per request while scrolling. */
const PEOPLE_PAGE = 60

export function PeoplePage() {
  const { t, tn } = useI18n()
  const features = useFeatures()
  const toast = useToast()
  const inval = useInvalidatePeople()
  const [showHidden, setShowHidden] = useStored<boolean>('people_hidden', false)
  const [selecting, setSelecting] = useState(false)
  const [picked, setPicked] = useState<Set<number>>(new Set())
  const [merging, setMerging] = useState(false)
  // merging the selected people into another person: picking it, then the merge dialog
  const [intoOpen, setIntoOpen] = useState(false)
  const [into, setInto] = useState<Person | null>(null)
  const [scope, setScope, scopeOpts] = useScope('people_scope')
  // Named people only unless asked; the list loads in pages while scrolling.
  const [showUnnamed, setShowUnnamed] = useStored<boolean>('people_unnamed', false)
  const q = useInfiniteQuery({
    queryKey: ['people', showHidden, scope, showUnnamed],
    queryFn: ({ pageParam }) => api.people({ hidden: showHidden, scope, named: !showUnnamed, offset: pageParam, limit: PEOPLE_PAGE }),
    initialPageParam: 0,
    getNextPageParam: (last, pages) => {
      const n = pages.reduce((s, p) => s + p.people.length, 0)
      return last.people.length > 0 && n < last.total ? n : undefined
    },
    enabled: features.faces,
  })
  const people = useMemo(() => q.data?.pages.flatMap((p) => p.people) ?? [], [q.data])
  const first = q.data?.pages[0]
  const more = useRef<HTMLDivElement>(null)
  const { hasNextPage, isFetchingNextPage, fetchNextPage } = q
  useEffect(() => {
    const el = more.current
    if (!el || !hasNextPage) return
    const io = new IntersectionObserver((es) => {
      if (es.some((e) => e.isIntersecting) && !isFetchingNextPage) void fetchNextPage()
    }, { rootMargin: '600px' })
    io.observe(el)
    return () => io.disconnect()
  }, [hasNextPage, isFetchingNextPage, fetchNextPage, people.length])
  const chosen = people.filter((p) => picked.has(p.id))

  const toggle = (id: number) =>
    setPicked((s) => {
      const n = new Set(s)
      if (n.has(id)) n.delete(id)
      else n.add(id)
      return n
    })
  const hide = async (p: Person) => {
    try {
      await api.updatePerson(p.id, { hidden: !p.hidden })
      await inval()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const stopSelect = () => {
    setSelecting(false)
    setPicked(new Set())
  }

  if (!features.faces) return <EmptyState icon="warn" title={t('common.notFound')} text={t('common.notFoundText')} />
  return (
    <div className="page scroll">
      <PageBar title={t('people.title')} subtitle={first ? tn('items', first.total) : undefined}>
        {scopeOpts.includes('library') && (
          <Segmented label={t('timeline.scope')} value={scope === 'library' ? 'library' : 'all'} onChange={(v) => setScope(v)} options={(['all', 'library'] as const).map((v) => ({ value: v, label: t(`scope.${v}`) }))} />
        )}
        <label className="check">
          <input type="checkbox" checked={showUnnamed} onChange={(e) => setShowUnnamed(e.target.checked)} /> {t('people.showUnnamed')}
          {first && !showUnnamed && first.unnamed > 0 ? ` (${first.unnamed})` : ''}
        </label>
        <label className="check">
          <input type="checkbox" checked={showHidden} onChange={(e) => setShowHidden(e.target.checked)} /> {t('people.showHidden')}
        </label>
        {selecting ? (
          <>
            <button className="btn small primary" disabled={chosen.length < 2} onClick={() => setMerging(true)}>
              <Icon name="users" size={16} /> {t('people.mergeSelected')} ({chosen.length})
            </button>
            <button className="btn small" disabled={chosen.length < 1} onClick={() => setIntoOpen(true)}>{t('people.mergeInto')}</button>
            <button className="btn small" onClick={stopSelect}>{t('people.cancelSelect')}</button>
          </>
        ) : (
          <button className="btn small" disabled={people.length < 2} onClick={() => setSelecting(true)}>{t('people.selectMode')}</button>
        )}
      </PageBar>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : people.length === 0 && !showUnnamed && (first?.unnamed ?? 0) > 0 ? (
        <EmptyState icon="users" title={t('people.noNamedTitle')} text={t('people.noNamedText')}>
          <button className="btn primary" onClick={() => setShowUnnamed(true)}>{t('people.showUnnamed')} ({first?.unnamed})</button>
        </EmptyState>
      ) : people.length === 0 ? (
        <EmptyState icon="users" title={t('people.emptyTitle')} text={t('people.emptyText')} />
      ) : (
        <div className="people-grid pad-x" onKeyDown={(e) => arrowNavigate(e, '.person-link')}>
          {people.map((p) => (
            <div key={p.id} className={`person-card${picked.has(p.id) ? ' selected' : ''}${p.hidden ? ' hidden-person' : ''}`}>
              {selecting ? (
                <button className="person-link" role="checkbox" aria-checked={picked.has(p.id)} aria-label={t('people.select', { name: p.name || t('people.unnamed') })} onClick={() => toggle(p.id)}>
                  <img src={personThumbUrl(p)} alt="" loading="lazy" />
                  <span className="person-check"><Icon name="check" size={14} /></span>
                </button>
              ) : (
                <Link className="person-link" to={scope === 'library' ? `/people/${p.id}?scope=library` : `/people/${p.id}`} aria-label={p.name || t('people.unnamed')}>
                  <img src={personThumbUrl(p)} alt="" loading="lazy" />
                </Link>
              )}
              <div className="person-meta">
                <InlineName person={p} />
                <span className="muted small-text">{tn('people.photos', p.faceCount)}{p.hidden ? ` - ${t('people.hidden')}` : ''}</span>
              </div>
              {!selecting && (
                <button className="icon-btn person-hide" onClick={() => void hide(p)} aria-label={p.hidden ? t('people.unhide') : t('people.hide')} title={p.hidden ? t('people.unhide') : t('people.hide')}>
                  <Icon name="eye" size={16} />
                </button>
              )}
            </div>
          ))}
          {hasNextPage && <div ref={more} className="people-more">{isFetchingNextPage && <Spinner />}</div>}
        </div>
      )}
      {merging && (
        <MergeDialog
          people={chosen}
          onClose={() => setMerging(false)}
          onDone={() => {
            setMerging(false)
            stopSelect()
            void inval()
          }}
        />
      )}
      {intoOpen && !into && (
        <PickPersonDialog exclude={chosen.map((p) => p.id)} onClose={() => setIntoOpen(false)} onPick={setInto} />
      )}
      {into && (
        <MergeDialog
          title={t('people.mergeInto')}
          people={[into, ...chosen]}
          keepId={into.id}
          onClose={() => setInto(null)}
          onDone={() => {
            setInto(null)
            setIntoOpen(false)
            stopSelect()
            void inval()
          }}
        />
      )}
    </div>
  )
}

export function PersonPage() {
  const { id = '' } = useParams()
  const [pparams] = useSearchParams()
  const pscope = useScopeOptions().resolve(pparams.get('scope'))
  const { t, tn, locale } = useI18n()
  const navigate = useNavigate()
  const features = useFeatures()
  const toast = useToast()
  const inval = useInvalidatePeople()
  const [merging, setMerging] = useState(false)
  const [targetOpen, setTargetOpen] = useState(false)
  const [storedSort, setSort] = useStored<PersonSort>('personSort', 'newest')
  const sort: PersonSort = PERSON_SORTS.includes(storedSort) ? storedSort : 'newest'
  const byDate = sort === 'newest' || sort === 'oldest'
  const [storedGroupOrder, setGroupOrder] = useStored<GroupOrder>('personGroupOrder', 'name')
  const groupOrder: GroupOrder = GROUP_ORDERS.includes(storedGroupOrder) ? storedGroupOrder : 'name'
  const order = sort === 'oldest' ? 'asc' : 'desc'
  const all = useQuery({ queryKey: ['people', true], queryFn: () => api.people({ hidden: true }), enabled: features.faces && targetOpen })
  // By date: page by page, as the list scrolls. By album or folder: every photo at once, since a
  // group can take photos from anywhere in the list.
  const res = useInfiniteQuery({
    queryKey: ['person', id, pscope, order],
    // The first page quickly, then the rest in bigger ones (all are loaded, see below).
    queryFn: ({ pageParam }) => api.person(id, pageParam, pageParam === 0 ? PAGE : 1000, pscope, { order }),
    initialPageParam: 0,
    enabled: features.faces && byDate,
    retry: false,
    getNextPageParam: (last, pages) => {
      const n = pages.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  // In date order every page is loaded one after the other, so that the date scrubber reaches
  // the person's whole history (the months show as the pages come).
  const { hasNextPage: moreDated, isFetchingNextPage: fetchingDated, fetchNextPage: nextDated } = res
  useEffect(() => {
    if (byDate && moreDated && !fetchingDated) void nextDated()
  }, [byDate, moreDated, fetchingDated, nextDated])
  const grouped = useQuery({
    queryKey: ['person', id, pscope, 'all', sort === 'album'],
    queryFn: async () => {
      const first = await api.person(id, 0, PAGE, pscope, { albums: sort === 'album' })
      const media = [...first.media]
      const albums: Record<string, AlbumRef[]> = { ...first.albums }
      while (media.length < first.total) {
        const next = await api.person(id, media.length, PAGE, pscope, { albums: sort === 'album' })
        if (!next.media.length) break
        media.push(...next.media)
        Object.assign(albums, next.albums)
      }
      return { person: first.person, total: first.total, media, albums, nameSuggestions: first.nameSuggestions }
    },
    enabled: features.faces && !byDate,
    retry: false,
  })
  const q = byDate ? res : grouped
  const person = byDate ? res.data?.pages[0].person : grouped.data?.person
  const total = byDate ? res.data?.pages[0].total : grouped.data?.total
  const nameSuggestions = (byDate ? res.data?.pages[0].nameSuggestions : grouped.data?.nameSuggestions) ?? []
  const applyName = async (name: string) => {
    if (!person) return
    try {
      await api.updatePerson(person.id, { name })
      await inval()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const media = useMemo(() => res.data?.pages.flatMap((p) => p.media) ?? [], [res.data])
  const sections = useMemo(() => {
    if (byDate) return byMonth(media, locale)
    const g = grouped.data
    if (!g) return []
    return sort === 'album' ? byAlbum(g.media, g.albums, t('people.noAlbum'), locale, groupOrder) : byFolder(g.media, t('people.noFolder'), locale, groupOrder)
  }, [byDate, media, locale, grouped.data, sort, t, groupOrder])
  const others = (all.data?.people ?? []).filter((p) => p.id !== person?.id)
  const [target, setTarget] = useState<number | null>(null)
  const similar = useQuery({ queryKey: ['person', id, 'similar', pscope], queryFn: () => api.similarPeople(id, pscope), enabled: features.faces && !!person, retry: false })
  const [mergeWith, setMergeWith] = useState<Person | null>(null)
  const notSame = async (p: Person) => {
    if (!person) return
    try {
      await api.notSamePerson(person.id, p.id)
      await similar.refetch()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  const hide = async () => {
    if (!person) return
    try {
      await api.updatePerson(person.id, { hidden: !person.hidden })
      await inval()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  if (!features.faces) return <EmptyState icon="warn" title={t('common.notFound')} text={t('common.notFoundText')} />
  if (q.isError && q.error instanceof ApiError && q.error.status === 404) return <EmptyState icon="users" title={t('people.notFound')} text={t('people.notFoundText')} />
  return (
    <div className="page fill">
      <PageBar
        title={
          <span className="person-title">
            {person && <img className="person-mini big" src={personThumbUrl(person)} alt="" />}
            {person ? <InlineName person={person} className="h1" /> : t('people.title')}
          </span>
        }
        subtitle={person ? tn('people.photos', total ?? 0) : undefined}
        back={{ to: '/people', label: t('people.title') }}
      >
        <select aria-label={t('folders.sortBy')} value={sort} onChange={(e) => setSort(e.target.value as PersonSort)}>
          <option value="newest">{t('people.sortNewest')}</option>
          <option value="oldest">{t('people.sortOldest')}</option>
          <option value="album">{t('people.sortAlbum')}</option>
          <option value="folder">{t('people.sortFolder')}</option>
        </select>
        {!byDate && (
          <select aria-label={t('people.groupOrder')} value={groupOrder} onChange={(e) => setGroupOrder(e.target.value as GroupOrder)}>
            <option value="name">{t('people.groupName')}</option>
            <option value="newest">{t('people.sortNewest')}</option>
            <option value="oldest">{t('people.sortOldest')}</option>
            <option value="count">{t('people.groupCount')}</option>
          </select>
        )}
        {person && <button className="btn small" onClick={() => void hide()}>{person.hidden ? t('people.unhide') : t('people.hide')}</button>}
        {person && <button className="btn small" onClick={() => setTargetOpen(true)}>{t('people.mergeInto')}</button>}
      </PageBar>
      {person && !person.name && nameSuggestions.length > 0 && (
        <section className="name-suggestions pad-x" aria-label={t('people.nameSuggested')}>
          {nameSuggestions.map((n) => (
            <span key={`${n.name}|${n.by}`} className="row">
              <span>{t('people.nameSuggestedBy', { by: n.by, name: n.name })}</span>
              <button className="btn small primary" onClick={() => void applyName(n.name)}>{t('people.nameUse')}</button>
            </span>
          ))}
        </section>
      )}
      {person && (similar.data?.people.length ?? 0) > 0 && (
        <section className="similar-people pad-x" aria-label={t('people.similarTitle')}>
          <h2 className="small-text muted">{t('people.similarTitle')}</h2>
          <ul>
            {similar.data!.people.map((p) => (
              <li key={p.id}>
                <Link to={pscope === 'library' ? `/people/${p.id}?scope=library` : `/people/${p.id}`} className="similar-link">
                  <img src={personThumbUrl(p)} alt="" loading="lazy" />
                  <span className="similar-name">{p.name || t('people.unnamed')}</span>
                  <span className="muted small-text">{tn('people.photos', p.faceCount)}</span>
                </Link>
                <span className="similar-actions">
                  <button className="btn small primary" onClick={() => setMergeWith(p)}>{t('people.similarMerge')}</button>
                  <button className="btn small" onClick={() => void notSame(p)}>{t('people.similarNot')}</button>
                </span>
              </li>
            ))}
          </ul>
        </section>
      )}
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <MediaSections
          key={`${sort}:${byDate ? '' : groupOrder}`}
          sections={sections}
          scrubber={byDate}
          onEndReached={byDate ? () => res.hasNextPage && !res.isFetchingNextPage && void res.fetchNextPage() : undefined}
          loadMore={byDate ? async (offset) => (await api.person(id, offset, PAGE, pscope, { order })).media : undefined}
          empty={<EmptyState icon="timeline" title={t('search.noResults')} />}
        />
      )}
      <Dialog
        open={targetOpen && !merging}
        onClose={() => setTargetOpen(false)}
        title={t('people.mergeInto')}
        footer={<button className="btn" onClick={() => setTargetOpen(false)}>{t('common.cancel')}</button>}
      >
        {all.isLoading ? (
          <Spinner />
        ) : (
          <ul className="list person-pick">
            {others.map((p) => (
              <li key={p.id}>
                <button
                  className="list-btn"
                  onClick={() => {
                    setTarget(p.id)
                    setMerging(true)
                  }}
                >
                  <img className="person-mini" src={personThumbUrl(p)} alt="" loading="lazy" />
                  <span className="grow">{p.name || t('people.unnamed')}</span>
                  <span className="muted small-text">{tn('people.photos', p.faceCount)}</span>
                </button>
              </li>
            ))}
            {others.length === 0 && <li className="muted">{t('people.noMatch')}</li>}
          </ul>
        )}
      </Dialog>
      {mergeWith && person && (
        <MergeDialog
          title={t('people.similarMerge')}
          people={person.name || !mergeWith.name ? [person, mergeWith] : [mergeWith, person]}
          onClose={() => setMergeWith(null)}
          onDone={(keep) => {
            setMergeWith(null)
            void inval()
            if (keep.id !== person.id) navigate(`/people/${keep.id}`, { replace: true })
          }}
        />
      )}
      {merging && person && target !== null && (
        <MergeDialog
          title={t('people.mergeInto')}
          people={[person, ...others.filter((p) => p.id === target)]}
          onClose={() => {
            setMerging(false)
            setTargetOpen(false)
          }}
          onDone={(keep) => {
            setMerging(false)
            setTargetOpen(false)
            void inval()
            navigate(`/people/${keep.id}`, { replace: true })
          }}
        />
      )}
    </div>
  )
}
