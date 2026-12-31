import { lazy, Suspense, useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { api, type MediaUrls } from '../api/api'
import type { VaultLightbox } from '../state/lightbox'
import { vaultItemId } from '../state/vaultSession'
import { useVaultsOptional } from '../state/vaults'
import { errorMessage } from '../api/client'
import type { Face, Media, MediaDetail, MeResponse, MetaInfo, PlaybackInfo } from '../api/types'
import { useI18n } from '../i18n'
import { parentPath, toLocalInput } from '../lib/format'
import { actionsFor, rightsOf } from '../lib/rights'
import { mediaDragItem } from '../lib/dropTargets'
import { useCast } from '../lib/cast'
import { useWakeLock } from '../lib/wakeLock'
import { stripWindow } from '../lib/strip'
import { useTransfer } from '../state/transfer'
import { useDialogs } from '../state/confirm'
import { useFeatures } from '../state/features'
import { useStored } from '../state/prefs'
import { ME_KEY } from '../state/auth'
import { useToast } from '../state/toast'
import { AddToAlbumDialog } from './AddToAlbumDialog'
import { Dialog } from './Dialog'
import { FolderCoverDialog } from './FolderCoverDialog'
import { FaceAssignDialog } from './FaceAssignDialog'
import { FolderPicker } from './FolderPicker'
import { Menu } from './Menu'
import { Icon } from './Icon'
import { ShortcutsHelp } from './ShortcutsHelp'
import { InfoPanel } from './InfoPanel'
import { ShareDialog } from './ShareDialog'
import { VideoPlayer } from './VideoPlayer'
import { onMobileData, videoSize } from '../lib/codecs'
import { ZoomImage, type ZoomHandle } from './ZoomImage'

const Editor = lazy(() => import('./Editor').then((m) => ({ default: m.Editor })))
const Develop = lazy(() => import('./Develop').then((m) => ({ default: m.Develop })))

interface Props {
  initialItems: Media[]
  initialIndex: number
  opts: { urls: MediaUrls; readOnly: boolean; allowDownload: boolean; loadMore: ((loaded: Media[]) => Promise<Media[] | null>) | null; album: { id: number; canWrite: boolean } | null; vault: VaultLightbox | null }
  onClose: () => void
}

type SlideTransition = 'kenburns' | 'fade' | 'none'
// Ken Burns: each slide drifts towards a different point.
const KB_ORIGINS = ['30% 35%', '70% 40%', '45% 70%', '60% 25%']

export function Lightbox({ initialItems, initialIndex, opts, onClose }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const { confirm, prompt } = useDialogs()
  const qc = useQueryClient()
  const navigate = useNavigate()
  const [items, setItems] = useState(initialItems)
  const [index, setIndex] = useState(initialIndex)
  const [info, setInfo] = useState(() => window.innerWidth > 1000 && localStorage.getItem('photorack_info') === '1')
  const [zoomed, setZoomed] = useState(false)
  const [editing, setEditing] = useState(false)
  // The RAW file open in the RAW editor.
  const [developing, setDeveloping] = useState<number | null>(null)
  const [sharing, setSharing] = useState(false)
  const [chrome, setChrome] = useState(true)
  const root = useRef<HTMLDivElement>(null)
  const zoomRef = useRef<ZoomHandle>(null)
  const [scale, setScale] = useState(1)
  const [playing, setPlaying] = useState(false)
  const [vq, setVq] = useState<{ id: number; playing: PlaybackInfo['quality']; want?: '1080' | 'original' } | null>(null)
  const [interval, setIntervalSec] = useStored<number>('lb_interval', 5)
  const [transition, setTransition] = useStored<SlideTransition>('lb_transition', 'kenburns')
  // The outgoing slide, drawn over the incoming one while it fades out.
  const [xfade, setXfade] = useState<{ src: string; box: { left: number; top: number; width: number; height: number }; n: number } | null>(null)
  const [strip, setStrip] = useStored<boolean>('lb_strip', false)
  // The toolbar buttons and the filmstrip stay hidden until asked for (remembered): only Close
  // and the Tools button are shown, so the photo has the screen.
  const [tools, setTools] = useStored<boolean>('lb_tools', false)
  const [isFs, setIsFs] = useState(false)
  const [help, setHelp] = useState(false)
  const [picker, setPicker] = useState<'move' | 'copy' | null>(null)
  const [albumDlg, setAlbumDlg] = useState(false)
  const [coverDlg, setCoverDlg] = useState(false)
  const [showFaces, setShowFaces] = useState(false)
  const doTransfer = useTransfer()
  const features = useFeatures()
  const [hoverFace, setHoverFace] = useState<number | null>(null)
  const [assign, setAssign] = useState<Face | null>(null)
  const [dateVal, setDateVal] = useState<string | null>(null)
  const { urls, readOnly } = opts
  const vault = opts.vault
  const vaultWritable = !vault || vault.writable
  const vaults = useVaultsOptional()

  const media = items[index]
  // A photo shown in place of its RAW file can be swapped for that RAW (and back): RAW id -> the photo.
  const rawOf = useRef(new Map<number, Media>())
  const openRaw = async () => {
    const m = media
    if (!m?.rawId) return
    try {
      const raw = await api.media(m.rawId)
      rawOf.current.set(raw.id, m)
      setItems((cur) => cur.map((x) => (x.id === m.id ? raw : x)))
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const backFromRaw = () => {
    const photo = media && rawOf.current.get(media.id)
    if (!photo) return
    rawOf.current.delete(media.id)
    setItems((cur) => cur.map((x) => (x.id === media.id ? photo : x)))
  }
  const detail = useQuery({
    queryKey: ['media', media?.id, media?.thumbVersion],
    queryFn: async (): Promise<MediaDetail> => {
      if (!vault) return api.media(media!.id)
      // vault items carry their metadata in the encrypted index; there are no places, albums or faces
      const d = await api.vaultItem(vault.id, vaultItemId(media!.id) ?? '')
      return { ...media!, exif: d.exif ?? {}, place: null, folderPath: d.path.replace(/\/[^/]*$/, '') || null, albums: [], faces: [] }
    },
    enabled: !!media && (!readOnly || !!vault) && (info || (showFaces && !vault)),
    gcTime: vault ? 0 : undefined,
  })

  // the vault locked (auto-lock, manual lock elsewhere): the viewer must not keep showing its content
  const lockedNow = !!vault && !!vaults?.vaults.find((v) => v.id === vault.id)?.locked
  useEffect(() => {
    if (lockedNow) onClose()
  }, [lockedNow, onClose])

  // keep paging while the user approaches the end of what is loaded
  const loadMore = opts.loadMore
  const exhausted = useRef(!loadMore)
  const loadingMore = useRef(false)
  const [loadTick, setLoadTick] = useState(0)
  // how far the filmstrip has been scrolled (item index), which may be far ahead of the current item
  const [stripEnd, setStripEnd] = useState(0)
  const reached = strip && tools ? Math.max(index, stripEnd) : index
  const itemsRef = useRef(items)
  itemsRef.current = items
  useEffect(() => {
    if (!loadMore || exhausted.current || loadingMore.current || reached < items.length - 5) return
    loadingMore.current = true
    void loadMore(itemsRef.current)
      .then((more) => {
        if (more === null) exhausted.current = true
        else if (more.length) {
          setItems((cur) => {
            const have = new Set(cur.map((m) => m.id))
            return [...cur, ...more.filter((m) => !have.has(m.id))]
          })
        }
      })
      .catch(() => {
        exhausted.current = true
      })
      .finally(() => {
        loadingMore.current = false
        // re-evaluate (an empty batch leaves the dependencies unchanged)
        setLoadTick((n) => n + 1)
      })
  }, [reached, items.length, loadMore, loadTick])
  const vaultChanged = vault?.changed
  const invalidate = useCallback(
    () => {
      vaultChanged?.()
      return qc.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' && q.queryKey[0] !== 'formats' && q.queryKey[0] !== 'playback' })
    },
    [qc, vaultChanged],
  )

  const go = useCallback(
    (d: -1 | 1) => setIndex((i) => Math.min(items.length - 1, Math.max(0, i + d))),
    [items.length],
  )

  // lock body scroll and restore focus on close
  useEffect(() => {
    const prev = document.activeElement as HTMLElement | null
    document.body.style.overflow = 'hidden'
    root.current?.focus()
    return () => {
      document.body.style.overflow = ''
      prev?.focus?.()
    }
  }, [])

  // preload neighbours
  useEffect(() => {
    for (const d of [1, -1, 2]) {
      const n = items[index + d]
      if (n && n.type === 'image') {
        const im = new Image()
        im.src = urls.thumb(n, d === 2 ? 'md' : 'lg')
      }
    }
  }, [index, items, urls])

  const setFavorite = useCallback(async () => {
    if (!media || readOnly || vault) return
    const next = !media.favorite
    setItems((l) => l.map((m) => (m.id === media.id ? { ...m, favorite: next } : m)))
    try {
      await api.setFavorite(media.id, next)
      void invalidate()
    } catch (e) {
      setItems((l) => l.map((m) => (m.id === media.id ? { ...m, favorite: !next } : m)))
      toast.error(errorMessage(e))
    }
  }, [media, readOnly, vault, invalidate, toast])

  const remove = useCallback(async () => {
    if (!media || readOnly || !media.path || !actionsFor(rightsOf(media)).remove) return
    if (vault) {
      if (!vault.writable || !(await vault.remove(media))) return
      void invalidate()
      if (items.length === 1) onClose()
      else {
        setItems((l) => l.filter((m) => m.id !== media.id))
        setIndex((i) => Math.min(i, items.length - 2))
      }
      return
    }
    const ok = await confirm({ title: t('lb.deleteTitle'), message: t('lb.deleteMsg', { name: media.name }), confirmLabel: t('common.delete'), danger: true })
    if (!ok) return
    try {
      await api.remove([media.path])
      toast.success(t('lb.deleted'))
      void invalidate()
      if (items.length === 1) onClose()
      else {
        setItems((l) => l.filter((m) => m.id !== media.id))
        setIndex((i) => Math.min(i, items.length - 2))
      }
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }, [media, readOnly, vault, confirm, t, toast, invalidate, items.length, onClose])

  const dropCurrent = useCallback(() => {
    if (!media) return
    if (items.length === 1) onClose()
    else {
      setItems((l) => l.filter((m) => m.id !== media.id))
      setIndex((i) => Math.min(i, items.length - 2))
    }
  }, [media, items.length, onClose])

  const transfer = async (mode: 'move' | 'copy', dest: string) => {
    const item = media ? mediaDragItem(media) : null
    if (!item) return
    const done = vault && media ? await vault.exportOut(media, mode, dest) : await doTransfer(mode, [item], dest)
    setPicker(null)
    if (done > 0) {
      void invalidate()
      if (mode === 'move') dropCurrent()
    }
  }

  const putOnLogin = async () => {
    if (!(await confirm({ title: t('loginPic.menu'), message: t('loginPic.confirm'), confirmLabel: t('loginPic.menu') }))) return
    try {
      const r = await api.setLoginPicture({ mediaId: media.id })
      qc.setQueryData<MetaInfo>(['meta-info'], (old) => (old ? { ...old, loginPicture: r.loginPicture } : old))
      toast.success(t('loginPic.set'))
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const setCover = async () => {
    if (!media || !opts.album) return
    try {
      await api.updateAlbum(opts.album.id, { coverId: media.id })
      toast.success(t('albums.coverSet'))
      void invalidate()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  const removeFromAlbum = async () => {
    if (!media || !opts.album) return
    const ok = await confirm({ title: t('albums.removeTitle'), message: t('albums.removeMsg', { n: 1 }), confirmLabel: t('albums.removeFrom'), danger: true })
    if (!ok) return
    try {
      await api.albumRemove(opts.album.id, [media.id])
      toast.success(t('albums.removed'))
      void invalidate()
      dropCurrent()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  const rename = async () => {
    if (!media?.path) return
    const name = await prompt({ title: t('common.rename'), label: t('common.name'), initial: media.name, confirmLabel: t('common.rename') })
    if (!name || name === media.name) return
    try {
      const newPath = vault ? await vault.rename(media, name) : (await api.rename(media.path, name)).path
      if (!newPath) return
      const r = { path: newPath }
      setItems((l) => l.map((m) => (m.id === media.id ? { ...m, name, path: r.path } : m)))
      toast.success(t('lb.renamed'))
      void invalidate()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  const saveDate = async () => {
    if (!media || !dateVal) return
    const d = new Date(dateVal)
    if (isNaN(d.getTime())) return
    try {
      const m = await api.patchMedia(media.id, d.toISOString())
      setItems((l) => l.map((x) => (x.id === m.id ? m : x)))
      setDateVal(null)
      toast.success(t('common.saved'))
      void invalidate()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  const toggleFullscreen = useCallback(() => {
    if (document.fullscreenElement) void document.exitFullscreen()
    else void root.current?.requestFullscreen?.().catch(() => undefined)
  }, [])
  useEffect(() => {
    const on = () => setIsFs(!!document.fullscreenElement)
    document.addEventListener('fullscreenchange', on)
    return () => {
      document.removeEventListener('fullscreenchange', on)
      if (document.fullscreenElement) void document.exitFullscreen()
    }
  }, [])

  // Toolbar: stays visible while browsing; a click on the photo or the dark area around it toggles
  // it, and while hidden the top edge and a small button bring it back. Only the slideshow hides it
  // by itself, after 3 s without pointer or key activity.
  const hideTimer = useRef<ReturnType<typeof setTimeout> | null>(null)
  const playingRef = useRef(playing)
  playingRef.current = playing
  const poke = useCallback(() => {
    if (!playingRef.current) return
    setChrome(true)
    if (hideTimer.current) clearTimeout(hideTimer.current)
    hideTimer.current = setTimeout(() => {
      if (document.querySelector('.lb-bar [aria-expanded=true], dialog[open]')) return poke()
      if (playingRef.current) setChrome(false)
    }, 3000)
  }, [])
  useEffect(() => {
    if (playing) poke()
    else {
      if (hideTimer.current) clearTimeout(hideTimer.current)
      setChrome(true)
    }
  }, [playing, poke])
  useEffect(() => () => {
    if (hideTimer.current) clearTimeout(hideTimer.current)
  }, [])
  const toggleChrome = useCallback(() => {
    if (hideTimer.current) clearTimeout(hideTimer.current)
    setChrome((v) => !v)
  }, [])

  // slideshow: images advance on a timer, videos advance when they end
  const atEnd = index >= items.length - 1
  const advance = useCallback(() => {
    const im = document.querySelector<HTMLImageElement>('.lb-stage .zoom-img:not(.hidden):not(.ph)')
    const stage = document.querySelector<HTMLElement>('.lb-stage')
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    if (transition !== 'none' && !reduced && im?.complete && im.currentSrc && stage) {
      const a = stage.getBoundingClientRect()
      const b = im.getBoundingClientRect()
      setXfade((x) => ({ src: im.currentSrc, box: { left: b.left - a.left, top: b.top - a.top, width: b.width, height: b.height }, n: (x?.n ?? 0) + 1 }))
    }
    go(1)
  }, [go, transition])
  useEffect(() => {
    if (!playing) setXfade(null)
  }, [playing])
  // The screen stays on while the slideshow runs, so it does not stop when the device would sleep.
  useWakeLock(playing)
  // Zooming in (wheel, pinch, double click) means a closer look: the slideshow pauses.
  useEffect(() => {
    if (zoomed) setPlaying(false)
  }, [zoomed])
  useEffect(() => {
    if (!playing || !media || media.type === 'video') return
    const id = setTimeout(() => {
      if (!atEnd) advance()
      else if (exhausted.current) setPlaying(false)
    }, interval * 1000)
    return () => clearTimeout(id)
  }, [playing, media, atEnd, interval, advance, items.length])
  const onVideoEnded = useCallback(() => {
    if (!playing) return
    if (!atEnd) go(1)
    else if (exhausted.current) setPlaying(false)
  }, [playing, atEnd, go])

  // Casting to a TV: once one is chosen, the open item follows on it (never vault items, and
  // not on public links, which have no session to sign the TV's link with).
  const cast = useCast(!readOnly && !vault, onVideoEnded)
  const castShow = cast.show
  useEffect(() => {
    if (!cast.device || !media) return
    void castShow(media).then((err) => {
      if (err) toast.error(t(err === 'unsupported' ? 'cast.unsupported' : 'cast.failed'))
    })
    // only a new item or a new TV sends again
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [cast.device, media?.id, castShow])

  const quickRotate = async (degrees: 90 | 270 = 90) => {
    if (!media || media.type !== 'image' || playing) return
    if (!(media.category === 'raw' ? act.editCopy : act.editOverwrite) || !vaultWritable) return
    try {
      const mode = media.category === 'raw' ? 'copy' : 'overwrite'
      const m = vault ? await vault.edit(media, mode, [{ op: 'rotate', degrees }]) : await api.edit(media.id, mode, [{ op: 'rotate', degrees }])
      if (media.category !== 'raw') setItems((l) => l.map((x) => (x.id === media.id ? m : x)))
      toast.success(t('lb.rotated'))
      void invalidate()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (editing || sharing || developing) return
      const tag = (e.target as HTMLElement)?.tagName
      if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return
      if (document.querySelector('dialog[open]')) return
      poke()
      if (e.ctrlKey || e.metaKey || e.altKey) return
      const video = document.querySelector<HTMLVideoElement>('.lb-video')
      switch (e.key) {
        // Arrow keys always change the item; Shift+arrow seeks the video (native seeking is suppressed
        // by preventDefault below, so a key press never does both).
        case 'ArrowLeft':
        case 'ArrowRight':
        case 'ArrowUp':
        case 'ArrowDown': {
          const dir = e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : 1
          const horizontal = e.key === 'ArrowLeft' || e.key === 'ArrowRight'
          if (zoomed) {
            // zoomed in: arrows pan the image
            zoomRef.current?.pan(horizontal ? -dir * 90 : 0, horizontal ? 0 : -dir * 90)
          } else if (!horizontal) {
            return
          } else if (e.shiftKey && video) {
            video.currentTime = Math.max(0, Math.min(video.duration || 1e9, video.currentTime + dir * 5))
          } else go(dir as -1 | 1)
          break
        }
        case 'Home': if (zoomed) return; setIndex(0); break
        case 'End': if (zoomed) return; setIndex(items.length - 1); break
        case ' ':
          if (video) {
            if (video.paused) void video.play()
            else video.pause()
          } else setPlaying((v) => !v)
          break
        case 'Escape':
          if (help) setHelp(false)
          else if (zoomed) zoomRef.current?.fit()
          else if (info) setInfo(false)
          else onClose()
          break
        // The slideshow only shows: no key changes a file or its metadata while it runs.
        case 'Delete': if (playingRef.current) return; void remove(); break
        case 'f': if (playingRef.current) return; void setFavorite(); break
        case 'F': toggleFullscreen(); break
        case 's': case 'S': setPlaying((v) => !v); break
        case 't': case 'T': setStrip(!strip); break
        case 'e': case 'E': setTools(!tools); break
        case '?': setHelp((v) => !v); break
        case '+': case '=': zoomRef.current?.zoomIn(); break
        case '-': zoomRef.current?.zoomOut(); break
        case '0': zoomRef.current?.fit(); break
        case '1': zoomRef.current?.actual(); break
        case 'i': case 'I': setInfo((v) => { localStorage.setItem('photorack_info', v ? '0' : '1'); return !v }); break
        default: return
      }
      e.preventDefault()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [editing, sharing, developing, info, help, zoomed, items.length, strip, setStrip, tools, setTools, poke, toggleFullscreen, go, onClose, remove, setFavorite])

  const act = actionsFor(rightsOf(media))
  const hasPath = !!media?.path
  const rawBadge = media && (media.category === 'raw' || media.hasRaw)
  // On a RAW file the edit button opens the RAW editor (when the server has one); on anything else,
  // the ordinary editor. A JPEG with a hidden RAW edits the JPEG: its RAW mark opens the RAW first.
  // The RAW editor saves a new JPEG beside the RAW, so it needs the right to create files there:
  // without it the button stays and says so.
  const developRaw = !!media && media.category === 'raw' && !vault && !readOnly && features.rawEditor
  const editPhoto = () => {
    if (!media) return
    if (!developRaw) setEditing(true)
    else if (act.editCopy) setDeveloping(media.id)
    else toast.error(t('develop.noCreateRight'))
  }
  // The quality of the video on screen: chosen by hand for this one, and the one that plays.
  const wantQ = vq?.id === media?.id ? vq?.want : undefined
  const playsQ = vq?.id === media?.id ? vq?.playing : undefined
  const onQuality = useCallback((id: number, playing: PlaybackInfo['quality']) => setVq((v) => ({ id, playing, want: v?.id === id ? v.want : undefined })), [])
  const mediaView = useMemo(() => {
    if (!media) return null
    if (media.type === 'video' && cast.device !== null)
      return (
        <div className="lb-cast" key={media.id}>
          <img src={urls.thumb(media, 'lg')} alt="" />
          <div className="lb-cast-note">
            <Icon name="cast" />
            <span>{cast.preparing ? t('cast.preparing') : t('cast.showingOn', { name: cast.device })}</span>
          </div>
        </div>
      )
    if (media.type === 'video') return <VideoPlayer key={media.id} media={media} urls={urls} onEnded={onVideoEnded} quality={wantQ ?? (onMobileData() ? 'auto' : undefined)} onQuality={onQuality} />
    const useOriginal = media.ext === 'gif'
    return (
      <ZoomImage
        ref={zoomRef}
        key={media.id}
        resetKey={media.id}
        onScale={setScale}
        hiSrc={useOriginal || media.category === 'raw' || ['heic', 'heif', 'tif', 'tiff', 'jxl', 'avif', 'bmp'].includes(media.ext) ? undefined : urls.original(media)}
        src={useOriginal ? urls.original(media) : urls.thumb(media, 'lg')}
        placeholder={urls.thumb(media, 'md')}
        alt={media.name}
        onSwipe={go}
        onDismiss={onClose}
        onTap={toggleChrome}
        onZoomed={setZoomed}
        faces={showFaces && !playing && features.faces && detail.data?.faces?.length ? { faces: detail.data.faces, active: hoverFace, onPick: setAssign, label: (f) => f.personName || t('people.faceUnknown') } : undefined}
      />
    )
  }, [media, urls, go, onClose, toggleChrome, onVideoEnded, showFaces, playing, features.faces, detail.data, hoverFace, t, cast.device, cast.preparing, wantQ, onQuality])

  if (!media) return null

  const isImage = media.type === 'image'
  const canRotate = !readOnly && vaultWritable && isImage && (media.category === 'raw' ? act.editCopy : act.editOverwrite)
  const pct = (() => {
    const im = document.querySelector<HTMLImageElement>('.lb-stage .zoom-img:not(.ph)')
    const w = media.width
    return im && w ? Math.round(scale * (im.clientWidth / w) * 100) : Math.round(scale * 100)
  })()
  const btn = (label: string, icon: Parameters<typeof Icon>[0]['name'], onClick: () => void, extra?: { on?: boolean; fav?: boolean; hideSm?: boolean; disabled?: boolean }) => (
    <button className={`icon-btn${extra?.on ? (extra.fav ? ' fav-on' : ' on') : ''}${extra?.hideSm ? ' hide-sm' : ''}`} onClick={onClick} aria-label={label} title={label} aria-pressed={extra?.on} disabled={extra?.disabled}>
      <Icon name={icon} filled={!!extra?.fav && !!extra.on} />
    </button>
  )

  return (
    <div className={`lightbox${info ? ' info-open' : ''}`} ref={root} tabIndex={-1} role="dialog" aria-modal="true" aria-label={media.name} onMouseMove={poke}>
      {!chrome && (
        <div className="lb-reveal" onMouseEnter={() => setChrome(true)}>
          <button className="icon-btn" onClick={() => setChrome(true)} aria-label={t('lb.showControls')} title={t('lb.showControls')}>
            <Icon name="down" />
          </button>
        </div>
      )}
      <header className={`lb-bar${chrome ? '' : ' faded'}`} aria-hidden={!chrome || undefined}>
        <button className="icon-btn" onClick={onClose} aria-label={t('common.close')} title={`${t('common.close')} (Esc)`}>
          <Icon name="close" />
        </button>
        <div className="lb-title">
          {tools && (
            <>
              <strong>{media.name}</strong>
              <span className="muted" aria-live="polite">
                {index + 1} / {items.length}
              </span>
            </>
          )}
        </div>
        {tools && rawBadge && (media.category !== 'raw' && media.rawId && !vault && !readOnly ? (
          // In the viewer a hidden RAW shows as an orange RAW mark that opens it (the grid keeps the dot).
          <button type="button" className="badge raw-hidden" onClick={() => void openRaw()} title={t('lb.rawHiddenOpen')} aria-label={t('lb.rawHiddenOpen')}>RAW</button>
        ) : media.category === 'raw' && rawOf.current.has(media.id) ? (
          <button type="button" className="badge raw" onClick={backFromRaw} title={t('lb.backFromRaw')}>RAW ✕</button>
        ) : (
          media.category === 'raw' ? <span className="badge raw">RAW</span> : <span className="badge raw-hidden" role="img" title={t('lb.rawHidden')} aria-label={t('lb.rawHidden')}>RAW</span>
        ))}
        {tools && <div className="lb-actions">
          {isImage && !playing && (
            <div className="lb-zoom" role="group" aria-label={t('lb.zoomLevel')}>
              {btn(t('lb.zoomOut'), 'minus', () => zoomRef.current?.zoomOut())}
              <output className="lb-zoom-pct" title={t('lb.zoomLevel')}>{pct}%</output>
              {btn(t('lb.zoomIn'), 'plus', () => zoomRef.current?.zoomIn())}
              {btn(t('lb.zoomFit'), 'fullscreen', () => zoomRef.current?.fit())}
              <button className="icon-btn txt" onClick={() => zoomRef.current?.actual()} aria-label={t('lb.zoomActual')} title={t('lb.zoomActual')}>1:1</button>
            </div>
          )}
          {!readOnly && !vault && !playing && btn(t('lb.favorite') + ' (F)', 'heart', () => void setFavorite(), { on: media.favorite, fav: true })}
          {canRotate && !playing && btn(t('lb.rotateLeft'), 'rotateCcw', () => void quickRotate(270))}
          {canRotate && !playing && btn(t('lb.rotateRight'), 'rotateCw', () => void quickRotate(90))}
          {btn(playing ? t('lb.slideshowPause') : t('lb.slideshowPlay'), playing ? 'pause' : 'play', () => setPlaying(!playing), { on: playing })}
          {playing && (
            <select className="lb-interval" value={transition} onChange={(e) => setTransition(e.target.value as SlideTransition)} aria-label={t('lb.transition')} title={t('lb.transition')}>
              <option value="kenburns">{t('lb.trKenBurns')}</option>
              <option value="fade">{t('lb.trFade')}</option>
              <option value="none">{t('lb.trNone')}</option>
            </select>
          )}
          {playing && (
            <select className="lb-interval" value={interval} onChange={(e) => setIntervalSec(Number(e.target.value))} aria-label={t('lb.slideshowInterval')} title={t('lb.slideshowInterval')}>
              {[3, 5, 10].map((n) => (
                <option key={n} value={n}>{t('lb.seconds', { n })}</option>
              ))}
            </select>
          )}
          {media.type === 'video' && cast.device === null && (playsQ || wantQ) && (
            <select className="lb-interval" value={wantQ ?? playsQ} onChange={(e) => setVq({ id: media.id, playing: playsQ, want: e.target.value as '1080' | 'original' })} aria-label={t('video.quality')} title={t('video.quality')}>
              <option value="original">{t('video.original', { size: videoSize(media.width, media.height) })}</option>
              <option value="1080">1080p</option>
            </select>
          )}
          {cast.available && btn(cast.device !== null ? t('cast.showingOn', { name: cast.device }) : t('cast.toTv'), 'cast', cast.start, { on: cast.device !== null })}
          {btn(t('lb.filmstrip'), 'timeline', () => setStrip(!strip), { on: strip })}
          {btn(isFs ? t('lb.exitFullscreen') : t('lb.fullscreen'), 'expand', toggleFullscreen, { on: isFs, hideSm: true })}
          {btn(`${t('lb.info')} (I)`, 'info', () => setInfo((v) => { localStorage.setItem('photorack_info', v ? '0' : '1'); return !v }), { on: info })}
          {!playing && (developRaw || (!readOnly && vaultWritable && (act.editOverwrite || act.editCopy))) &&
            btn(developRaw ? (act.editCopy ? t('develop.open') : t('develop.noCreateRight')) : t('lb.edit'), 'edit', editPhoto)}
          {!playing && !readOnly && !vault && act.share && hasPath && btn(t('common.share'), 'share', () => setSharing(true))}
          {!playing && !readOnly && vaultWritable && act.remove && hasPath && btn(vault ? `${t('vault.deleteForever')} (Del)` : `${t('common.delete')} (Del)`, 'trash', () => void remove())}
          {opts.allowDownload && (
            <a className="icon-btn" href={urls.original(media, true)} aria-label={t('lb.downloadOriginal')} title={t('lb.downloadOriginal')}>
              <Icon name="download" />
            </a>
          )}
          {opts.allowDownload && media.hasRaw && media.rawId && (
            <a className="icon-btn raw-dl" href={urls.original({ id: media.rawId }, true)} aria-label={t('lb.downloadRaw')} title={t('lb.downloadRaw')}>
              <Icon name="raw" />
            </a>
          )}
          {!playing && <Menu
            label={t('lb.more')}
            items={[
              { label: t('albums.addTo'), icon: 'plus', onClick: () => setAlbumDlg(true), hidden: readOnly || !!vault },
              { label: t('albums.setCover'), icon: 'timeline', onClick: () => void setCover(), hidden: readOnly || !opts.album?.canWrite },
              { label: t('cover.menu'), icon: 'folder', onClick: () => setCoverDlg(true), hidden: readOnly || !!vault || !hasPath },
              { label: t('loginPic.menu'), icon: 'key', onClick: () => void putOnLogin(), hidden: readOnly || !!vault || !isImage || !act.share || !qc.getQueryData<MeResponse>(ME_KEY)?.user.isAdmin },
              { label: t('albums.removeFrom'), icon: 'close', onClick: () => void removeFromAlbum(), hidden: readOnly || !opts.album?.canWrite },
              { label: vault ? t('vault.moveOut') : t('lb.move'), icon: 'move', onClick: () => setPicker('move'), hidden: readOnly || !act.move || !hasPath || !vaultWritable },
              { label: vault ? t('vault.copyOut') : t('lb.copyTo'), icon: 'copy', onClick: () => setPicker('copy'), hidden: readOnly || !act.copy || !hasPath || !vaultWritable },
              { label: t('lb.rename'), icon: 'edit', onClick: () => void rename(), hidden: readOnly || !act.rename || !hasPath || !vaultWritable },
              { label: t('lb.changeDate'), icon: 'calendar', onClick: () => setDateVal(toLocalInput(media.takenAt)), hidden: readOnly || !act.changeDate || !!vault },
              { label: t('common.delete'), icon: 'trash', danger: true, onClick: () => void remove(), hidden: readOnly || !act.remove || !hasPath || !vaultWritable },
              {
                label: t('lb.showInFolder'),
                icon: 'folder',
                hidden: readOnly || !hasPath || !!vault,
                onClick: () => {
                  navigate(`/folders?path=${encodeURIComponent(parentPath(media.path ?? '/'))}`)
                  onClose()
                },
              },
            ]}
          />}
          {btn(t('lb.help'), 'help', () => setHelp(true))}
        </div>}
        {btn(`${tools ? t('lb.hideTools') : t('lb.showTools')} (E)`, 'sliders', () => setTools(!tools), { on: tools })}
      </header>
      <div className="lb-main">
        <div
          className={`lb-stage${playing && transition === 'kenburns' && media.type === 'image' ? ' kb' : ''}`}
          style={{ '--kb-dur': `${interval + 1.5}s`, '--kb-origin': KB_ORIGINS[index % KB_ORIGINS.length] } as React.CSSProperties}
          onClick={(e) => { if (e.target === e.currentTarget) toggleChrome() }}
        >
          {mediaView}
          {xfade && <img key={xfade.n} className="lb-xfade" src={xfade.src} alt="" style={xfade.box} onAnimationEnd={() => setXfade(null)} />}
          {index > 0 && (
            <button className="lb-nav prev" onClick={() => go(-1)} aria-label={t('lb.prevItem')} title={t('lb.prevItem')}>
              <Icon name="left" size={28} />
            </button>
          )}
          {index < items.length - 1 && (
            <button className="lb-nav next" onClick={() => go(1)} aria-label={t('lb.nextItem')} title={t('lb.nextItem')}>
              <Icon name="right" size={28} />
            </button>
          )}
        </div>
        {info && (
          <InfoPanel
            media={media}
            detail={detail}
            showFaces={showFaces}
            onToggleFaces={() => setShowFaces((v) => !v)}
            onPickFace={setAssign}
            onHoverFace={setHoverFace}
            readOnly={readOnly || !!vault || playing}
            hideMap={!!vault}
            onClose={() => { localStorage.setItem('photorack_info', '0'); setInfo(false) }}
            onUpdated={(m) => setItems((l) => l.map((x) => (x.id === m.id ? m : x)))}
            onShowOnMap={(lat, lon) => {
              navigate(`/map?lat=${lat}&lon=${lon}`)
              onClose()
            }}
          />
        )}
      </div>
      {strip && tools && <Filmstrip items={items} index={index} urls={urls} label={t('lb.filmstripLabel')} onSelect={setIndex} onReach={setStripEnd} />}
      {editing && (
        <Suspense fallback={null}>
          <Editor
            media={media}
            canOverwrite={act.editOverwrite && media.category !== 'raw'}
            canCopy={act.editCopy}
            urls={urls}
            runEdit={vault ? (mode, ops) => vault.edit(media, mode, ops) : undefined}
            onClose={() => setEditing(false)}
            onSaved={(m, mode) => {
              setEditing(false)
              if (mode === 'overwrite') setItems((l) => l.map((x) => (x.id === media.id ? m : x)))
              toast.success(t('editor.saved'))
              void invalidate()
            }}
          />
        </Suspense>
      )}
      {developing && (
        <Suspense fallback={null}>
          <Develop
            rawId={developing}
            onClose={() => setDeveloping(null)}
            onSaved={(_m, replaced) => {
              setDeveloping(null)
              toast.success(replaced ? t('develop.replaced') : t('develop.saved'))
              void invalidate()
            }}
          />
        </Suspense>
      )}
      {coverDlg && (
        <FolderCoverDialog
          media={media}
          urls={urls}
          onClose={() => setCoverDlg(false)}
          onDone={() => {
            setCoverDlg(false)
            void invalidate()
          }}
        />
      )}
      {sharing && media.path && <ShareDialog path={media.path} name={media.name} isDir={false} onClose={() => setSharing(false)} />}
      {picker && (
        <FolderPicker
          title={picker === 'move' ? t('lb.move') : t('lb.copyTo')}
          confirmLabel={picker === 'move' ? t('common.move') : t('common.copy')}
          onClose={() => setPicker(null)}
          vaults={!vault}
          onPick={(dest) => void transfer(picker, dest)}
        />
      )}
      <Dialog
        open={dateVal !== null}
        onClose={() => setDateVal(null)}
        title={t('lb.dateTitle')}
        footer={
          <>
            <button className="btn" onClick={() => setDateVal(null)}>{t('common.cancel')}</button>
            <button className="btn primary" disabled={!dateVal} onClick={() => void saveDate()}>{t('common.save')}</button>
          </>
        }
      >
        <label className="field">
          <span>{t('info.taken')}</span>
          <input type="datetime-local" value={dateVal ?? ''} onChange={(e) => setDateVal(e.target.value)} />
        </label>
      </Dialog>
      {assign && <FaceAssignDialog face={assign} onClose={() => setAssign(null)} />}
      {albumDlg && <AddToAlbumDialog mediaIds={[media.id]} onClose={() => setAlbumDlg(false)} />}
      <ShortcutsHelp open={help} onClose={() => setHelp(false)} />
    </div>
  )
}

const THUMB = 68

/**
 * Windowed strip of thumbnails. It is centered on the current item when that changes and can be
 * scrolled freely in between, so the window follows the scroll position, not the current item.
 */
function Filmstrip({ items, index, urls, label, onSelect, onReach }: { items: Media[]; index: number; urls: MediaUrls; label: string; onSelect: (i: number) => void; onReach: (end: number) => void }) {
  const box = useRef<HTMLDivElement>(null)
  const [view, setView] = useState({ left: 0, width: 0 })
  const measure = useCallback(() => {
    const el = box.current
    if (el) setView((v) => (v.left === el.scrollLeft && v.width === el.clientWidth ? v : { left: el.scrollLeft, width: el.clientWidth }))
  }, [])
  useLayoutEffect(() => {
    const el = box.current
    if (el) el.scrollLeft = index * THUMB - el.clientWidth / 2 + THUMB / 2
    measure()
  }, [index, measure])
  useEffect(() => {
    const ro = new ResizeObserver(measure)
    if (box.current) ro.observe(box.current)
    return () => ro.disconnect()
  }, [measure])
  const visibleEnd = Math.ceil((view.left + view.width) / THUMB)
  useEffect(() => onReach(visibleEnd), [visibleEnd, onReach])
  const { start, end } = stripWindow(view.left, view.width, THUMB, items.length, 12)
  return (
    <nav
      className="lb-strip"
      aria-label={label}
      ref={box}
      onScroll={measure}
      onWheel={(e) => {
        // a plain mouse wheel scrolls the strip sideways
        if (!e.shiftKey && Math.abs(e.deltaY) > Math.abs(e.deltaX)) e.currentTarget.scrollLeft += e.deltaMode === 1 ? e.deltaY * 30 : e.deltaY
      }}
    >
      <div className="lb-strip-track" style={{ width: items.length * THUMB }}>
        {items.slice(start, end).map((m, k) => {
          const i = start + k
          return (
            <button
              key={m.id}
              className={`lb-strip-item${i === index ? ' current' : ''}`}
              style={{ left: i * THUMB }}
              onClick={() => onSelect(i)}
              aria-label={m.name}
              aria-current={i === index}
              title={m.name}
            >
              <img src={urls.thumb(m, 'sm')} alt="" loading="lazy" draggable={false} />
            </button>
          )
        })}
      </div>
    </nav>
  )
}
