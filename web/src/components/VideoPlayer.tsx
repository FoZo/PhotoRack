import { useEffect, useRef } from 'react'
import { useI18n } from '../i18n'
import type { MediaUrls } from '../api/api'
import type { Media, PlaybackInfo, VideoQuality } from '../api/types'
import { usePlayback } from '../state/playback'

interface Props {
  media: Media
  urls: MediaUrls
  autoPlay?: boolean
  onEnded?: () => void
  quality?: VideoQuality
  /** Tells which quality plays, when the video can be had in more than one. */
  onQuality?: (id: number, playing: PlaybackInfo['quality']) => void
}

/** Plays a video through the playback endpoint, polling while the server transcodes. */
export function VideoPlayer({ media, urls, autoPlay = true, onEnded, quality, onQuality }: Props) {
  const { t } = useI18n()
  const { query: q, notPlayable } = usePlayback(media, urls, true, quality)
  const d = q.data
  // Where it was, to go on from there in another quality.
  const at = useRef(0)
  const playing = d?.status === 'ready' ? d.quality : undefined
  useEffect(() => {
    if (d?.status === 'ready') onQuality?.(media.id, playing)
  }, [d?.status, playing, media.id, onQuality])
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
      onLoadedMetadata={(e) => {
        if (!e.currentTarget.videoWidth) notPlayable()
        else if (at.current > 0) e.currentTarget.currentTime = at.current
      }}
      onTimeUpdate={(e) => { at.current = e.currentTarget.currentTime }}
      preload="auto"
      poster={urls.thumb(media, 'md')}
    />
  )
}
