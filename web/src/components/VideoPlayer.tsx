import { useQuery } from '@tanstack/react-query'
import { useI18n } from '../i18n'
import type { MediaUrls } from '../api/api'
import type { Media } from '../api/types'

/** Plays a video through the playback endpoint, polling while the server transcodes. */
export function VideoPlayer({ media, urls, autoPlay = true, onEnded }: { media: Media; urls: MediaUrls; autoPlay?: boolean; onEnded?: () => void }) {
  const { t } = useI18n()
  const q = useQuery({
    queryKey: ['playback', media.id, media.thumbVersion],
    queryFn: () => urls.playback(media.id),
    refetchInterval: (query) => (query.state.data?.status === 'processing' ? 1500 : false),
    // always ask the server again on mount (a cached "processing"/"failed" must not stick), but keep
    // the entry alive briefly so StrictMode's mount/unmount/mount cycle cannot drop the in-flight fetch
    staleTime: 0,
    refetchOnMount: 'always',
    gcTime: 10_000,
    retry: 1,
  })
  const d = q.data
  if (q.isError || d?.status === 'failed') {
    return (
      <div className="video-state">
        <p>{t('video.failed')}</p>
        <a className="btn" href={urls.original(media, true)}>
          {t('common.download')}
        </a>
      </div>
    )
  }
  if (!d || d.status === 'processing') {
    const pct = Math.round((d?.progress ?? 0) * 100)
    return (
      <div className="video-state" role="status">
        <div className="spinner" />
        <p>{t('video.processing')}</p>
        <div className="progress" aria-label={t('video.processing')} role="progressbar" aria-valuenow={pct} aria-valuemin={0} aria-valuemax={100}>
          <div style={{ width: `${pct}%` }} />
        </div>
        <small>{pct}%</small>
      </div>
    )
  }
  return (
    <video
      className="lb-video"
      key={d.url}
      src={d.url}
      controls
      autoPlay={autoPlay}
      playsInline
      onEnded={onEnded}
      preload="auto"
      poster={urls.thumb(media, 'md')}
    />
  )
}
