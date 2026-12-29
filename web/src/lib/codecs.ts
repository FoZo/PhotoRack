/** Codecs beyond H.264 that a browser may decode itself, with a common profile of each to ask about. */
const CODECS = { hevc: 'hvc1.1.6.L123.B0', vp9: 'vp09.00.40.08', av1: 'av01.0.08M.08' }

/** What to send as ?direct= so that such videos start at once instead of being converted first. */
export function directCodecs(canPlay: (type: string) => string): string | undefined {
  return Object.entries(CODECS).filter(([, c]) => canPlay(`video/mp4; codecs="${c}"`) !== '').map(([k]) => k).join(',') || undefined
}

let known: string | undefined | null = null

/** The answer of this browser. */
export function browserCodecs(): string | undefined {
  if (known === null) {
    const v = document.createElement('video')
    known = directCodecs((type) => v.canPlayType(type))
  }
  return known
}

/** Whether this device says it is on mobile data (only Chrome on Android tells). */
export function onMobileData(nav: { connection?: { type?: string } } = navigator as never): boolean {
  return nav.connection?.type === 'cellular'
}

/** The common name of a video size: 4K, 1440p, ... */
export function videoSize(w?: number | null, h?: number | null): string {
  const s = Math.min(w ?? 0, h ?? 0)
  return s >= 4320 ? '8K' : s >= 2160 ? '4K' : `${s}p`
}
