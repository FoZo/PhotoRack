import { useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import type { MediaUrls } from '../api/api'
import type { Media, VideoQuality } from '../api/types'
import { browserCodecs } from '../lib/codecs'

/**
 * How a video plays, polling while the server converts it. The original is used at once when the
 * browser says it can decode it; call `notPlayable` when it then cannot, to get a converted copy.
 * `quality` asks for the smaller copy of a large video instead.
 */
export function usePlayback(media: Media, urls: MediaUrls, enabled = true, quality?: VideoQuality) {
  const [refused, setRefused] = useState<number | null>(null)
  const convert = refused === media.id
  const query = useQuery({
    queryKey: ['playback', media.id, media.thumbVersion, convert, quality],
    queryFn: () => (convert ? urls.playback(media.id, undefined, '1080') : urls.playback(media.id, browserCodecs(), quality)),
    enabled,
    refetchInterval: (q) => (q.state.data?.status === 'processing' ? 1500 : false),
    // always ask the server again on mount (a cached "processing"/"failed" must not stick), but keep
    // the entry alive briefly so StrictMode's mount/unmount/mount cycle cannot drop the in-flight fetch
    staleTime: 0,
    refetchOnMount: 'always',
    gcTime: 10_000,
    retry: 1,
  })
  const notPlayable = () => {
    if (query.data?.direct || query.data?.quality === 'original') setRefused(media.id)
  }
  return { query, notPlayable }
}
