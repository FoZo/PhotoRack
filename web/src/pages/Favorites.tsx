import { useInfiniteQuery } from '@tanstack/react-query'
import { useEffect, useMemo } from 'react'
import { api } from '../api/api'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { FolderCard } from '../components/FolderCard'
import { MediaSections } from '../components/MediaSections'
import { dateSections } from '../lib/dateSections'
import { Menu } from '../components/Menu'
import { useI18n } from '../i18n'
import { folderDragItem } from '../lib/dropTargets'
import { arrowNavigate } from '../lib/gridnav'
import { NO_RIGHTS } from '../lib/rights'
import { useItemActions } from '../state/itemActions'
import { selection, useSelection } from '../state/selection'

const PAGE = 200
const noop = () => undefined

export function FavoritesPage() {
  const { t, tn, locale } = useI18n()
  const actions = useItemActions()
  const sel = useSelection()
  const q = useInfiniteQuery({
    queryKey: ['favorites'],
    queryFn: ({ pageParam }) => api.favorites(pageParam, PAGE),
    initialPageParam: 0,
    getNextPageParam: (last, all) => {
      const n = all.reduce((c, p) => c + p.media.length, 0)
      return n < last.total ? n : undefined
    },
  })
  const media = useMemo(() => q.data?.pages.flatMap((p) => p.media) ?? [], [q.data])
  const folders = q.data?.pages[0].folders
  // favorite folders are selectable together with the media (bulk unfavorite, add to album)
  useEffect(() => {
    selection.setFolders(folders ?? [], NO_RIGHTS)
  }, [folders])
  useEffect(() => () => selection.setFolders([], NO_RIGHTS), [])
  const total = q.data ? q.data.pages[0].total + (folders?.length ?? 0) : undefined

  const header =
    folders && folders.length > 0 ? (
      <section className="fav-folders" aria-label={t('favorites.foldersTitle')}>
        <h2 className="section-head pad-x">{t('favorites.foldersTitle')}</h2>
        <div className="folder-grid pad-x" onKeyDown={(e) => arrowNavigate(e, '.folder-link')}>
          {folders.map((f) => {
            const item = folderDragItem(f, NO_RIGHTS)
            const menu = actions.folderItems(f)
            return (
              <FolderCard
                key={f.path}
                f={f}
                parentRights={NO_RIGHTS}
                selected={sel.hasFolder(f.path)}
                selecting={sel.count > 0}
                cut={false}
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
        {media.length > 0 && <h2 className="section-head pad-x">{t('favorites.mediaTitle')}</h2>}
      </section>
    ) : undefined

  return (
    <div className="page fill">
      <PageBar title={t('nav.favorites')} subtitle={total !== undefined ? `${tn('items', q.data!.pages[0].total)}${folders && folders.length > 0 ? ` - ${tn('folders', folders.length)}` : ''}` : undefined} />
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <MediaSections
          sections={dateSections(media, locale)}
          header={header}
          onEndReached={() => q.hasNextPage && !q.isFetchingNextPage && void q.fetchNextPage()}
          loadMore={async (offset) => (await api.favorites(offset, PAGE)).media}
          empty={folders && folders.length > 0 ? undefined : <EmptyState icon="heart" title={t('favorites.emptyTitle')} text={t('favorites.emptyText')} />}
        />
      )}
    </div>
  )
}
