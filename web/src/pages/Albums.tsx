import { useInfiniteQuery, useQuery } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api, appUrls, type Order } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Album, AlbumFolder } from '../api/types'
import { AlbumEditDialog, AlbumShareDialog } from '../components/AlbumDialogs'
import { AlbumImportDialog } from '../components/AlbumImportDialog'
import { EmptyState, ErrorState, PageBar, Segmented, Spinner } from '../components/common'
import { FolderCard } from '../components/FolderCard'
import { Icon } from '../components/Icon'
import { MediaSections } from '../components/MediaSections'
import { dateSections } from '../lib/dateSections'
import { Menu } from '../components/Menu'
import { useI18n } from '../i18n'
import { startDownload } from '../lib/clipboard'
import { folderDragItem } from '../lib/dropTargets'
import { arrowNavigate } from '../lib/gridnav'
import { NO_RIGHTS } from '../lib/rights'
import { useDialogs } from '../state/confirm'
import { useItemActions } from '../state/itemActions'
import { useStored } from '../state/prefs'
import { useRefreshAll } from '../state/refresh'
import { selection, useSelection } from '../state/selection'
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

/** Pinned first card: the user's favorites (photos, videos and folders). Not an album, so it cannot be edited, shared or deleted. */
function FavoritesCard() {
  const { t, tn } = useI18n()
  const q = useQuery({ queryKey: ['favorites', 'summary'], queryFn: () => api.favorites(0, 1) })
  const cover = q.data?.media[0]
  const count = q.data ? q.data.total + q.data.folders.length : 0
  return (
    <Link to="/favorites" className="album-card folder-link favorites-card" aria-label={t('albums.favoritesCard')} title={t('albums.favoritesHint')}>
      <div className="folder-cover album-cover">
        {cover ? <img src={appUrls.thumb(cover, 'md')} alt="" loading="lazy" /> : <Icon name="heart" size={40} />}
        <span className="fav-badge"><Icon name="heart" size={14} filled /></span>
      </div>
      <div className="folder-meta">
        <strong>{t('albums.favoritesCard')}</strong>
        <span className="muted small-text">{q.data ? tn('items', count) : '\u00a0'}</span>
      </div>
    </Link>
  )
}

export function AlbumsPage() {
  const { t } = useI18n()
  const navigate = useNavigate()
  const [scope, setScope] = useStored<'mine' | 'shared'>('albums_scope', 'mine')
  const [creating, setCreating] = useState(false)
  const [importing, setImporting] = useState(false)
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
        <button className="btn small" onClick={() => setImporting(true)}>
          <Icon name="upload" size={16} /> {t('albumImport.button')}
        </button>
        <button className="btn small primary" onClick={() => setCreating(true)}>
          <Icon name="plus" size={16} /> {t('albums.new')}
        </button>
      </PageBar>
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <>
          {(scope === 'mine' || q.data!.length > 0) && (
            <div className="folder-grid album-grid pad-x" onKeyDown={(e) => arrowNavigate(e, '.album-card')}>
              {scope === 'mine' && <div className="folder-card"><FavoritesCard /></div>}
              {q.data!.map((a) => <div key={a.id} className="folder-card"><AlbumCard a={a} /></div>)}
            </div>
          )}
          {q.data!.length === 0 &&
            (scope === 'mine' ? <EmptyState icon="timeline" title={t('albums.emptyTitle')} text={t('albums.emptyText')} /> : <EmptyState icon="users" title={t('albums.emptySharedTitle')} text={t('albums.emptySharedText')} />)}
        </>
      )}
      {importing && <AlbumImportDialog onClose={() => setImporting(false)} />}
      {creating && <AlbumEditDialog album={null} onClose={(saved) => { setCreating(false); if (saved) navigate(`/albums/${saved.id}`) }} />}
    </div>
  )
}

const PAGE = 200
const noop = () => undefined

/** Folders linked to an album as real folder cards (or a placeholder when unavailable). */
function AlbumFolders({ album, canWrite }: { album: Album; canWrite: boolean }) {
  const { t } = useI18n()
  const toast = useToast()
  const { confirm } = useDialogs()
  const refresh = useRefreshAll()
  const actions = useItemActions()
  const sel = useSelection()
  const sources = album.folders ?? []
  const unlink = async (s: AlbumFolder) => {
    if (!(await confirm({ title: t('albums.unlinkTitle'), message: t('albums.unlinkMsg', { name: s.name }), confirmLabel: t('albums.unlinkFolder'), danger: true }))) return
    try {
      await api.albumUnlinkFolder(album.id, s.id)
      toast.success(t('albums.unlinked'))
      await refresh()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const cards = sources.flatMap((s) => (s.folder ? [s.folder] : []))
  useEffect(() => {
    selection.setFolders(cards, NO_RIGHTS)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [album])
  useEffect(() => () => selection.setFolders([], NO_RIGHTS), [])
  if (sources.length === 0) return null
  return (
    <section className="fav-folders" aria-label={t('albums.folders')}>
      <h2 className="section-head pad-x">{t('albums.folders')}</h2>
      <div className="folder-grid pad-x" onKeyDown={(e) => arrowNavigate(e, '.folder-link')}>
        {sources.map((s) => {
          const f = s.folder
          const unlinkItem = { label: t('albums.unlinkFolder'), icon: 'close' as const, danger: true, onClick: () => void unlink(s), hidden: !canWrite }
          if (!f) {
            return (
              <div key={`m${s.id}`} className="folder-card missing" data-source={s.id}>
                <div className="folder-link" title={t('albums.folderMissingHint')}>
                  <div className="folder-cover"><Icon name="folder" size={40} /></div>
                  <div className="folder-meta">
                    <strong title={s.name}>{s.name}</strong>
                    <span className="muted small-text">{t('albums.folderMissing')}</span>
                  </div>
                </div>
                <span className="link-dot" title={t('albums.folderLinked')}><Icon name="link" size={14} /></span>
                {canWrite && (
                  <div className="folder-menu">
                    <Menu label={s.name} items={[unlinkItem]} />
                  </div>
                )}
              </div>
            )
          }
          const item = folderDragItem(f, NO_RIGHTS)
          const menu = [...actions.folderItems(f), unlinkItem]
          return (
            <FolderCard
              key={s.id}
              f={f}
              parentRights={NO_RIGHTS}
              selected={sel.hasFolder(f.path)}
              selecting={sel.count > 0}
              cut={false}
              linked
              noDrop
              onDrop={noop}
              onFiles={noop}
              onContextMenu={(e) => (item ? actions.menu(e, item, menu) : actions.showMenu(e, menu))}
            >
              <div className="folder-menu">
                <Menu label={f.name} items={menu} />
              </div>
            </FolderCard>
          )
        })}
      </div>
    </section>
  )
}

export function AlbumPage() {
  const { id = '' } = useParams()
  const { t, tn, date, locale } = useI18n()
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
        back={{ to: '/albums', label: t('nav.albums') }}
      >
        <select aria-label={t('folders.sortBy')} value={order} onChange={(e) => setOrder(e.target.value as Order)}>
          <option value="asc">{t('albums.sortOldest')}</option>
          <option value="desc">{t('albums.sortNewest')}</option>
        </select>
        {isOwner && <button className="btn small" onClick={() => setSharing(true)}><Icon name="share" size={16} /> {t('common.share')}</button>}
        {album && (
          <Menu
            label={t('lb.more')}
            items={[
              { label: t('common.edit'), icon: 'edit', onClick: () => setEditing(true), hidden: !canWrite },
              { label: t('albums.downloadZip'), icon: 'download', onClick: () => void zip() },
              { label: t('common.delete'), icon: 'trash', danger: true, onClick: () => void del(), hidden: !isOwner },
            ]}
          />
        )}
      </PageBar>
      {res.isLoading ? (
        <Spinner />
      ) : res.isError ? (
        <ErrorState error={res.error} onRetry={() => void res.refetch()} />
      ) : (
        <MediaSections
          sections={dateSections(media, locale)}
          lightbox={album ? { album: { id: album.id, canWrite } } : undefined}
          header={
            album && (album.description || (album.folders?.length ?? 0) > 0) ? (
              <>
                {album.description && <p className="album-desc pad-x">{album.description}</p>}
                <AlbumFolders album={album} canWrite={canWrite} />
              </>
            ) : undefined
          }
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
