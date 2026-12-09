import { useQuery } from '@tanstack/react-query'
import { useMemo } from 'react'
import { api } from '../api/api'
import { EmptyState, ErrorState, PageBar, Spinner } from '../components/common'
import { MediaSections, type Section } from '../components/MediaSections'
import { useI18n } from '../i18n'

export function MemoriesPage() {
  const { t, tn, date } = useI18n()
  const q = useQuery({ queryKey: ['memories'], queryFn: api.memories })
  const sections = useMemo<Section[]>(
    () =>
      (q.data?.memories ?? []).flatMap((m) => [
        { key: `mh:${m.date}`, level: 'month' as const, title: `${tn('years_ago', m.yearsAgo)} - ${date(m.date, { day: 'numeric', month: 'long', year: 'numeric' })}`, items: [], count: m.media.length },
        { key: `m:${m.date}`, level: 'plain' as const, items: m.media, count: m.media.length },
      ]),
    [q.data, tn, date],
  )
  return (
    <div className="page fill">
      <PageBar title={t('nav.memories')} subtitle={t('memories.subtitle')} />
      {q.isLoading ? (
        <Spinner />
      ) : q.isError ? (
        <ErrorState error={q.error} onRetry={() => void q.refetch()} />
      ) : (
        <MediaSections sections={sections} empty={<EmptyState icon="clock" title={t('memories.emptyTitle')} text={t('memories.emptyText')} />} />
      )}
    </div>
  )
}
