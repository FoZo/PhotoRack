import { useInfiniteQuery } from '@tanstack/react-query'
import { useMemo } from 'react'
import { api } from '../api/api'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { MediaSections } from '../components/MediaSections'
import { useI18n } from '../i18n'

const PAGE = 200

export function FavoritesPage() {
  const { t, tn } = useI18n()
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
  return (
    <div className="page fill">
      <PageBar title={t('nav.favorites')} subtitle={q.data ? tn('items', q.data.pages[0].total) : undefined} />
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <MediaSections
          sections={[{ key: 'fav', level: 'plain', items: media, count: media.length }]}
          onEndReached={() => q.hasNextPage && !q.isFetchingNextPage && void q.fetchNextPage()}
          loadMore={async (offset) => (await api.favorites(offset, PAGE)).media}
          empty={<EmptyState icon="heart" title={t('favorites.emptyTitle')} text={t('favorites.emptyText')} />}
        />
      )}
    </div>
  )
}
