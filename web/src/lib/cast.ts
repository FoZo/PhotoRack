// Casting to a Chromecast or Google TV from Chrome and Edge, with Google's web sender SDK.
// The TV runs Google's default media receiver and fetches the item itself from a cast link of
// the server (docs/API.md, POST /media/{id}/cast). The browser's own picker chooses the TV.

import { useCallback, useEffect, useRef, useState } from 'react'
import { api } from '../api/api'
import { ApiError } from '../api/client'
import type { CastLinkInfo, Media } from '../api/types'

const SDK = 'https://www.gstatic.com/cv/js/sender/v1/cast_sender.js?loadCastFramework=1'
const DEFAULT_RECEIVER = 'CC1AD845'

// The small part of the SDK used here (it has no types of its own in this project).
interface CastSession {
  getCastDevice(): { friendlyName: string }
  loadMedia(req: unknown): Promise<unknown>
}
interface CastContextLike {
  setOptions(o: Record<string, unknown>): void
  getCastState(): string
  getCurrentSession(): CastSession | null
  requestSession(): Promise<unknown>
  endCurrentSession(stopCasting: boolean): void
  addEventListener(type: string, fn: (e: unknown) => void): void
  removeEventListener(type: string, fn: (e: unknown) => void): void
}
interface RemotePlayer {
  playerState: string | null
}
interface CastGlobal {
  framework: {
    CastContext: { getInstance(): CastContextLike }
    CastContextEventType: { CAST_STATE_CHANGED: string }
    CastState: { NO_DEVICES_AVAILABLE: string; CONNECTED: string; CONNECTING: string }
    RemotePlayer: new () => RemotePlayer
    RemotePlayerController: new (p: RemotePlayer) => {
      addEventListener(type: string, fn: () => void): void
      removeEventListener(type: string, fn: () => void): void
    }
    RemotePlayerEventType: { PLAYER_STATE_CHANGED: string }
  }
}
interface ChromeCastGlobal {
  cast: {
    AutoJoinPolicy: { ORIGIN_SCOPED: string }
    media: {
      MediaInfo: new (contentId: string, contentType: string) => Record<string, unknown>
      LoadRequest: new (info: unknown) => Record<string, unknown>
      PhotoMediaMetadata: new () => Record<string, unknown>
      GenericMediaMetadata: new () => Record<string, unknown>
      StreamType: { BUFFERED: string }
    }
  }
}
type CastWindow = Window & {
  __onGCastApiAvailable?: (ok: boolean) => void
  cast?: CastGlobal
  chrome?: ChromeCastGlobal
}

/** Casting needs Chrome or Edge on https (or localhost): the browser's Cast support works only there. */
export function castSupported(w: { isSecureContext: boolean; navigator: { userAgent: string } } = window): boolean {
  const ua = w.navigator.userAgent
  return w.isSecureContext && /Chrome\//.test(ua) && !/Firefox|FxiOS|OPR\//.test(ua)
}

/** The address the TV is sent: this site's own origin with the link's path (the TV is on the
 * same network as this browser), else the server's absolute link. */
export function castUrl(origin: string, link: CastLinkInfo): string | null {
  if (link.path?.startsWith('/')) return origin + link.path
  return link.url ?? null
}

let loading: Promise<boolean> | null = null

function loadSdk(): Promise<boolean> {
  if (loading) return loading
  loading = new Promise((resolve) => {
    if (!castSupported()) return resolve(false)
    const w = window as CastWindow
    w.__onGCastApiAvailable = (ok) => {
      if (ok && w.cast && w.chrome) {
        w.cast.framework.CastContext.getInstance().setOptions({
          receiverApplicationId: DEFAULT_RECEIVER,
          autoJoinPolicy: w.chrome.cast.AutoJoinPolicy.ORIGIN_SCOPED,
        })
      }
      resolve(ok)
    }
    const s = document.createElement('script')
    s.src = SDK
    s.async = true
    s.onerror = () => resolve(false)
    document.head.appendChild(s)
  })
  return loading
}

export type CastFailure = 'unsupported' | 'failed'

export interface CastApi {
  /** There is a TV to cast to (the button is shown). */
  available: boolean
  /** The TV in use, or null. */
  device: string | null
  preparing: boolean
  start(): void
  stop(): void
  /** Shows an item on the TV; a newer call wins over an older one still waiting. */
  show(m: Media): Promise<CastFailure | null>
}

/** Casting for the viewer. [enabled] is false for vault items and public links. [onEnded] fires
 * when a video ends on the TV (the slideshow goes on). */
export function useCast(enabled: boolean, onEnded?: () => void): CastApi {
  const [ready, setReady] = useState(false)
  const [state, setState] = useState('')
  const [device, setDevice] = useState<string | null>(null)
  const [preparing, setPreparing] = useState(false)
  const seq = useRef(0)
  const ended = useRef(onEnded)
  useEffect(() => {
    ended.current = onEnded
  }, [onEnded])

  useEffect(() => {
    if (!enabled) return
    let alive = true
    void loadSdk().then((ok) => alive && setReady(ok))
    return () => {
      alive = false
    }
  }, [enabled])

  useEffect(() => {
    if (!ready) return
    const w = window as CastWindow
    const fw = w.cast!.framework
    const ctx = fw.CastContext.getInstance()
    const sync = () => {
      const st = ctx.getCastState()
      setState(st)
      setDevice(st === fw.CastState.CONNECTED ? ctx.getCurrentSession()?.getCastDevice().friendlyName ?? '' : null)
    }
    sync()
    ctx.addEventListener(fw.CastContextEventType.CAST_STATE_CHANGED, sync)
    const player = new fw.RemotePlayer()
    const ctl = new fw.RemotePlayerController(player)
    let wasPlaying = false
    const onPlayer = () => {
      if (player.playerState === 'PLAYING') wasPlaying = true
      else if (player.playerState === 'IDLE' && wasPlaying) {
        wasPlaying = false
        ended.current?.()
      }
    }
    ctl.addEventListener(fw.RemotePlayerEventType.PLAYER_STATE_CHANGED, onPlayer)
    return () => {
      ctx.removeEventListener(fw.CastContextEventType.CAST_STATE_CHANGED, sync)
      ctl.removeEventListener(fw.RemotePlayerEventType.PLAYER_STATE_CHANGED, onPlayer)
    }
  }, [ready])

  const start = useCallback(() => {
    if (!ready) return
    ;(window as CastWindow).cast!.framework.CastContext.getInstance().requestSession().catch(() => {})
  }, [ready])

  const stop = useCallback(() => {
    if (!ready) return
    seq.current++
    setPreparing(false)
    ;(window as CastWindow).cast!.framework.CastContext.getInstance().endCurrentSession(true)
  }, [ready])

  const show = useCallback(
    async (m: Media, convert = false): Promise<CastFailure | null> => {
      const w = window as CastWindow
      const session = ready ? w.cast!.framework.CastContext.getInstance().getCurrentSession() : null
      if (!enabled || !session || !w.chrome) return null
      const n = ++seq.current
      try {
        for (let i = 0; i < 400; i++) {
          const link = await api.castLink(m.id, convert)
          if (n !== seq.current) return null
          if (link.status === 'ready') {
            setPreparing(false)
            const url = castUrl(location.origin, link)
            if (!url) return 'failed'
            const cm = w.chrome.cast.media
            const info = new cm.MediaInfo(url, link.mime ?? '')
            const meta = link.image ? new cm.PhotoMediaMetadata() : new cm.GenericMediaMetadata()
            meta.title = link.title
            info.metadata = meta
            if (!link.image) info.streamType = cm.StreamType.BUFFERED
            try {
              await session.loadMedia(new cm.LoadRequest(info))
            } catch (e) {
              // The TV could not play the original (HEVC on an older Chromecast): the converted copy.
              if (link.direct && !convert && n === seq.current) return show(m, true)
              throw e
            }
            return null
          }
          if (link.status !== 'processing') break
          setPreparing(true)
          await new Promise((r) => setTimeout(r, 3000))
          if (n !== seq.current) return null
        }
        setPreparing(false)
        return 'unsupported'
      } catch (e) {
        if (n === seq.current) setPreparing(false)
        return e instanceof ApiError && e.code === 'unsupported_type' ? 'unsupported' : 'failed'
      }
    },
    [enabled, ready],
  )

  const fw = ready ? (window as CastWindow).cast?.framework : undefined
  const available = enabled && !!fw && state !== '' && state !== fw.CastState.NO_DEVICES_AVAILABLE
  return { available, device: enabled ? device : null, preparing, start, stop, show }
}
