import { useInfiniteQuery, useQuery } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api, appUrls, type Order } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Album } from '../api/types'
import { AlbumEditDialog, AlbumShareDialog } from '../components/AlbumDialogs'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { MediaSections } from '../components/MediaSections'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { arrowNavigate } from '../lib/gridnav'
import { useDialogs } from '../state/confirm'
import { useStored } from '../state/prefs'
import { useRefreshAll } from '../state/refresh'
import { selection } from '../state/selection'
import { useToast } from '../state/toast'

function AlbumCard({ a }: { a: Album }) {
  const { t, tn, date } = useI18n()
  const range = a.startDate && a.endDate ? (date(a.startDate) === date(a.endDate) ? date(a.startDate) : t('albums.dates', { from: date(a.startDate), to: date(a.endDate) })) : ''
  return (
    <Link to={`/albums/${a.id}`} className="album-card folder-link" aria-label={a.name}>
      <div className="folder-cover album-cover">
        {a.coverId ? <img src={appUrls.thumb({ id: a.coverId, thumbVersion: a.coverThumbVersion ?? '' }, 'md')} alt="" loading="lazy" /> : <Icon name="timeline" size={40} />}
        {a.shared && <span className="shared-dot" title={t('albums.sharedBadge')}><Icon name="users" size={14} /></span>}
      </div>
      <div className="folder-meta">
        <strong title={a.name}>{a.name}</strong>
        <span className="muted small-text">{tn('items', a.itemCount)}{range && ` - ${range}`}</span>
        {a.permission !== 'owner' && <span className="muted small-text">{t('albums.by', { user: a.owner.displayName || a.owner.username })}</span>}
      </div>
    </Link>
  )
}

export function AlbumsPage() {
  const { t } = useI18n()
  const navigate = useNavigate()
  const [scope, setScope] = useStored<'mine' | 'shared'>('albums_scope', 'mine')
  const [creating, setCreating] = useState(false)
  const q = useQuery({ queryKey: ['albums', scope], queryFn: () => api.albums(scope) })
  return (
    <div className="page scroll">
      <PageBar title={t('nav.albums')}>
        <Segmented
          label={t('nav.albums')}
          value={scope}
          onChange={setScope}
          options={[
            { value: 'mine', label: t('albums.mine') },
            { value: 'shared', label: t('albums.sharedWithMe') },
          ]}
        />
        <button className="btn small primary" onClick={() => setCreating(true)}>
          <Icon name="plus" size={16} /> {t('albums.new')}
        </button>
      </PageBar>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : q.data!.length === 0 ? (
        scope === 'mine' ? <EmptyState icon="timeline" title={t('albums.emptyTitle')} text={t('albums.emptyText')} /> : <EmptyState icon="users" title={t('albums.emptySharedTitle')} text={t('albums.emptySharedText')} />
      ) : (
        <div className="folder-grid album-grid pad-x" onKeyDown={(e) => arrowNavigate(e, '.album-card')}>
          {q.data!.map((a) => <div key={a.id} className="folder-card"><AlbumCard a={a} /></div>)}
        </div>
      )}
      {creating && <AlbumEditDialog album={null} onClose={(saved) => { setCreating(false); if (saved) navigate(`/albums/${saved.id}`) }} />}
    </div>
  )
}

const PAGE = 200

export function AlbumPage() {
  const { id = '' } = useParams()
  const { t, tn, date } = useI18n()
  const navigate = useNavigate()
  const toast = useToast()
  const { confirm } = useDialogs()
  const refresh = useRefreshAll()
  const [order, setOrder] = useStored<Order>('album_order', 'asc')
  const [editing, setEditing] = useState(false)
  const [sharing, setSharing] = useState(false)
  const res = useInfiniteQuery({
    queryKey: ['album', id, order],
    queryFn: ({ pageParam }) => api.album(id, { offset: pageParam, limit: PAGE, order }),
    initialPageParam: 0,
    retry: false,
    getNextPageParam: (last, pages) => {
      const n = pages.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  const album = res.data?.pages[0].album
  const media = useMemo(() => res.data?.pages.flatMap((p) => p.media) ?? [], [res.data])
  const canWrite = album?.permission === 'owner' || album?.permission === 'write'
  const isOwner = album?.permission === 'owner'
  const albumId = album?.id
  useEffect(() => {
    if (albumId === undefined) return
    selection.setContext({ albumId, canWrite })
    return () => selection.setContext(null)
  }, [albumId, canWrite])

  const zip = async () => {
    if (!album) return
    try {
      toast.info(t('folders.zipStarted'))
      startDownload((await api.downloadAlbum(album.id)).url)
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const del = async () => {
    if (!album) return
    if (!(await confirm({ title: t('albums.deleteTitle'), message: t('albums.deleteMsg', { name: album.name }), confirmLabel: t('common.delete'), danger: true }))) return
    try {
      await api.deleteAlbum(album.id)
      toast.success(t('albums.deleted'))
      navigate('/albums', { replace: true })
      await refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  if (res.isError && res.error instanceof ApiError && (res.error.status === 404 || res.error.status === 403)) {
    return <EmptyState icon="timeline" title={t('albums.notFound')} text={t('albums.notFoundText')}><Link className="btn" to="/albums">{t('albums.back')}</Link></EmptyState>
  }
  const range = album?.startDate && album.endDate ? t('albums.dates', { from: date(album.startDate), to: date(album.endDate) }) : ''
  return (
    <div className="page fill">
      <PageBar
        title={album?.name ?? t('nav.albums')}
        subtitle={album ? `${tn('items', album.itemCount)}${range ? ` - ${range}` : ''}${album.permission !== 'owner' ? ` - ${t('albums.by', { user: album.owner.displayName || album.owner.username })}` : ''}` : undefined}
      >
        <Link className="btn small" to="/albums"><Icon name="left" size={16} /> {t('nav.albums')}</Link>
        <select aria-label={t('folders.sortBy')} value={order} onChange={(e) => setOrder(e.target.value as Order)}>
          <option value="asc">{t('albums.sortOldest')}</option>
          <option value="desc">{t('albums.sortNewest')}</option>
        </select>
        {album && <button className="btn small" onClick={() => void zip()}><Icon name="download" size={16} /> {t('albums.downloadZip')}</button>}
        {canWrite && <button className="btn small" onClick={() => setEditing(true)}><Icon name="edit" size={16} /> {t('common.edit')}</button>}
        {isOwner && <button className="btn small" onClick={() => setSharing(true)}><Icon name="share" size={16} /> {t('common.share')}</button>}
        {isOwner && <button className="btn small danger" onClick={() => void del()}><Icon name="trash" size={16} /> {t('common.delete')}</button>}
      </PageBar>
      {res.isLoading ? (
        <Spinner />
      ) : res.isError ? (
        <ErrorState error={res.error} onRetry={() => void res.refetch()} />
      ) : (
        <MediaSections
          sections={[{ key: 'album', level: 'plain', items: media, count: media.length }]}
          lightbox={album ? { album: { id: album.id, canWrite } } : undefined}
          header={album?.description ? <p className="album-desc pad-x">{album.description}</p> : undefined}
          onEndReached={() => res.hasNextPage && !res.isFetchingNextPage && void res.fetchNextPage()}
          loadMore={async (offset) => (await api.album(id, { offset, limit: PAGE, order })).media}
          empty={<EmptyState icon="timeline" title={t('albums.emptyAlbumTitle')} text={canWrite ? t('albums.emptyAlbumText') : undefined} />}
        />
      )}
      {editing && album && <AlbumEditDialog album={album} onClose={() => setEditing(false)} />}
      {sharing && album && <AlbumShareDialog album={album} onClose={() => setSharing(false)} />}
    </div>
  )
}
