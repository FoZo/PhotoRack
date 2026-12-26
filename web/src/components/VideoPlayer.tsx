import { useI18n } from '../i18n'
import type { MediaUrls } from '../api/api'
import type { Media } from '../api/types'
import { usePlayback } from '../state/playback'

/** Plays a video through the playback endpoint, polling while the server transcodes. */
export function VideoPlayer({ media, urls, autoPlay = true, onEnded }: { media: Media; urls: MediaUrls; autoPlay?: boolean; onEnded?: () => void }) {
  const { t } = useI18n()
  const { query: q, notPlayable } = usePlayback(media, urls)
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
      onError={notPlayable}
      // some browsers play only the sound of a video they cannot decode
      onLoadedMetadata={(e) => { if (!e.currentTarget.videoWidth) notPlayable() }}
      preload="auto"
      poster={urls.thumb(media, 'md')}
    />
  )
}
