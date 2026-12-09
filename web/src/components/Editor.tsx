import { useQuery } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { api, appUrls, type MediaUrls } from '../api/api'
import { errorMessage } from '../api/client'
import type { EditOp, Media } from '../api/types'
import { useI18n } from '../i18n'
import {
  composeTransforms, cropToOp, dragRect, fitRatio, normalizeTransforms, presetRatio, swapsAxes,
  type Handle, type Preset, type Rect, type TransformOp,
} from '../lib/crop'
import { formatDuration } from '../lib/format'
import { useToast } from '../state/toast'
import { Icon } from './Icon'

interface Props {
  media: Media
  /** Rights decide which save modes are offered (overwrite needs edit, copy needs create). */
  canOverwrite: boolean
  canCopy: boolean
  onClose: () => void
  onSaved: (m: Media, mode: 'overwrite' | 'copy') => void
  /** Media URL builder (vault items use their own endpoints). */
  urls?: MediaUrls
  /** Applies the edit; defaults to the media edit endpoint. */
  runEdit?: (mode: 'overwrite' | 'copy', ops: EditOp[]) => Promise<Media>
}

const PRESETS: Preset[] = ['free', 'original', '1:1', '4:3', '3:2', '16:9']
const HANDLES: Handle[] = ['nw', 'n', 'ne', 'e', 'se', 's', 'sw', 'w']

export function Editor({ media, canOverwrite, canCopy, onClose, onSaved, urls = appUrls, runEdit }: Props) {
  const { t } = useI18n()
  const toast = useToast()
  const isVideo = media.type === 'video'
  const isRaw = media.category === 'raw'
  const [transforms, setTransforms] = useState<TransformOp[]>([])
  const [crop, setCrop] = useState<Rect>({ x: 0, y: 0, w: 1, h: 1 })
  const [preset, setPreset] = useState<Preset>('free')
  const [invert, setInvert] = useState(false)
  const [adjust, setAdjust] = useState({ brightness: 0, contrast: 0, saturation: 0 })
  const [resize, setResize] = useState<number>(0)
  const [muted, setMuted] = useState(false)
  const [trim, setTrim] = useState<[number, number]>([0, media.durationMs ?? 0])
  const [natural, setNatural] = useState<{ w: number; h: number }>({ w: media.width ?? 4, h: media.height ?? 3 })
  const [saveMode, setSaveMode] = useState<'overwrite' | 'copy'>(isRaw || !canOverwrite ? 'copy' : 'overwrite')
  const [busy, setBusy] = useState(false)
  const stageRef = useRef<HTMLDivElement>(null)
  const [stageSize, setStageSize] = useState({ w: 600, h: 400 })
  const videoRef = useRef<HTMLVideoElement>(null)
  const drag = useRef<{ handle: Handle; start: Rect; x: number; y: number } | null>(null)

  const norm = useMemo(() => normalizeTransforms(transforms), [transforms])
  const mat = useMemo(() => composeTransforms(norm), [norm])
  const swapped = swapsAxes(mat)
  const dispRatio = swapped ? natural.h / natural.w : natural.w / natural.h

  useEffect(() => {
    const el = stageRef.current
    if (!el) return
    const ro = new ResizeObserver(() => setStageSize({ w: el.clientWidth, h: el.clientHeight }))
    ro.observe(el)
    setStageSize({ w: el.clientWidth, h: el.clientHeight })
    return () => ro.disconnect()
  }, [])

  const boxW = Math.max(40, Math.min(stageSize.w - 16, (stageSize.h - 16) * dispRatio))
  const boxH = boxW / dispRatio
  const elW = swapped ? boxH : boxW
  const elH = swapped ? boxW : boxH

  const applyPreset = useCallback(
    (p: Preset, inv: boolean, ratioOverride?: number) => {
      const base = presetRatio(p, ratioOverride ?? dispRatio)
      const r = base > 0 && inv && p !== 'original' ? 1 / base : base
      setCrop(r > 0 ? fitRatio(r, ratioOverride ?? dispRatio) : { x: 0, y: 0, w: 1, h: 1 })
    },
    [dispRatio],
  )

  const addTransform = (op: TransformOp) => {
    setTransforms((l) => [...l, op])
    // crop is defined after the transforms, so it restarts
    setPreset('free')
    setCrop({ x: 0, y: 0, w: 1, h: 1 })
  }

  const currentRatio = () => {
    const base = presetRatio(preset, dispRatio)
    return base > 0 && invert && preset !== 'original' ? 1 / base : base
  }

  const onHandleDown = (e: React.PointerEvent, handle: Handle) => {
    e.preventDefault()
    e.stopPropagation()
    ;(e.currentTarget as HTMLElement).setPointerCapture(e.pointerId)
    drag.current = { handle, start: crop, x: e.clientX, y: e.clientY }
  }
  const onHandleMove = (e: React.PointerEvent) => {
    const d = drag.current
    if (!d) return
    setCrop(dragRect(d.start, d.handle, (e.clientX - d.x) / boxW, (e.clientY - d.y) / boxH, currentRatio(), dispRatio))
  }
  const onHandleUp = () => {
    drag.current = null
  }

  // video preview: keep playback inside the trim range
  useEffect(() => {
    const v = videoRef.current
    if (!v || !isVideo) return
    const onTime = () => {
      if (trim[1] > 0 && v.currentTime * 1000 >= trim[1]) {
        v.pause()
        v.currentTime = trim[0] / 1000
      }
    }
    v.addEventListener('timeupdate', onTime)
    return () => v.removeEventListener('timeupdate', onTime)
  }, [isVideo, trim])

  const playback = useQuery({
    queryKey: ['playback', media.id, media.thumbVersion],
    queryFn: () => urls.playback(media.id),
    enabled: isVideo,
    refetchInterval: (q) => (q.state.data?.status === 'processing' ? 1500 : false),
    staleTime: 0,
    refetchOnMount: 'always',
    gcTime: 10_000,
  })

  const buildOps = (): EditOp[] => {
    const ops: EditOp[] = [...norm]
    const c = cropToOp(crop)
    if (c) ops.push(c)
    if (!isVideo) {
      if (adjust.brightness || adjust.contrast || adjust.saturation) ops.push({ op: 'adjust', ...adjust })
      if (resize > 0) ops.push({ op: 'resize', maxEdge: resize })
    } else {
      const dur = media.durationMs ?? 0
      if (trim[0] > 0 || (dur > 0 && trim[1] < dur - 50)) ops.push({ op: 'trim', startMs: Math.round(trim[0]), endMs: Math.round(trim[1]) })
      if (muted) ops.push({ op: 'mute' })
    }
    return ops
  }
  const ops = buildOps()

  const save = async () => {
    if (ops.length === 0) return
    setBusy(true)
    try {
      const mode = isRaw || !canOverwrite ? 'copy' : !canCopy ? 'overwrite' : saveMode
      const m = await (runEdit ? runEdit(mode, ops) : api.edit(media.id, mode, ops))
      onSaved(m, mode)
    } catch (e) {
      toast.error(errorMessage(e))
      setBusy(false)
    }
  }

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !busy) {
        e.stopPropagation()
        onClose()
      }
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [busy, onClose])

  const filter = `brightness(${1 + adjust.brightness / 100}) contrast(${1 + adjust.contrast / 100}) saturate(${1 + adjust.saturation / 100})`
  const transformCss = `matrix(${mat[0]}, ${mat[1]}, ${mat[2]}, ${mat[3]}, 0, 0)`
  const mediaStyle: React.CSSProperties = {
    position: 'absolute', left: '50%', top: '50%', width: elW, height: elH, marginLeft: -elW / 2, marginTop: -elH / 2,
    transform: transformCss, filter: isVideo ? undefined : filter, objectFit: 'fill', userSelect: 'none',
  }
  const dur = media.durationMs ?? Math.round((videoRef.current?.duration ?? 0) * 1000)

  return (
    <div className="editor" role="dialog" aria-modal="true" aria-label={t('editor.title')}>
      <header className="editor-bar">
        <button className="icon-btn" onClick={onClose} disabled={busy} aria-label={t('common.close')}>
          <Icon name="close" />
        </button>
        <strong className="grow">{t('editor.title')} - {media.name}</strong>
        {!isRaw && canOverwrite && canCopy && (
          <label className="field inline">
            <span className="sr-only">{t('editor.saveMode')}</span>
            <select value={saveMode} onChange={(e) => setSaveMode(e.target.value as 'overwrite' | 'copy')} disabled={busy}>
              <option value="overwrite">{t('editor.overwrite')}</option>
              <option value="copy">{t('editor.copy')}</option>
            </select>
          </label>
        )}
        {isRaw && <span className="muted small-text">{t('editor.rawCopy')}</span>}
        {!isRaw && !canOverwrite && <span className="muted small-text">{t('editor.copyOnly')}</span>}
        {!isRaw && canOverwrite && !canCopy && <span className="muted small-text">{t('editor.overwriteOnly')}</span>}
        <button className="btn primary" onClick={() => void save()} disabled={busy || ops.length === 0}>
          {t('common.save')}
        </button>
      </header>
      <div className="editor-body">
        <div className="editor-stage" ref={stageRef}>
          <div className="editor-box" style={{ width: boxW, height: boxH }}>
            {isVideo ? (
              playback.data?.status === 'ready' && playback.data.url ? (
                <video
                  ref={videoRef}
                  src={playback.data.url}
                  style={mediaStyle}
                  muted={muted}
                  playsInline
                  controls={false}
                  preload="metadata"
                  onLoadedMetadata={(e) => {
                    const v = e.currentTarget
                    if (v.videoWidth) setNatural({ w: v.videoWidth, h: v.videoHeight })
                    if (!media.durationMs && isFinite(v.duration)) setTrim([0, Math.round(v.duration * 1000)])
                  }}
                />
              ) : (
                <div className="video-state" role="status">
                  {playback.data?.status === 'failed' ? <p>{t('video.failed')}</p> : (<><div className="spinner" /><p>{t('video.processing')}</p></>)}
                </div>
              )
            ) : (
              <img
                src={urls.thumb(media, 'lg')}
                alt=""
                draggable={false}
                style={mediaStyle}
                onLoad={(e) => setNatural({ w: e.currentTarget.naturalWidth, h: e.currentTarget.naturalHeight })}
              />
            )}
            <div
              className="crop-rect"
              style={{ left: `${crop.x * 100}%`, top: `${crop.y * 100}%`, width: `${crop.w * 100}%`, height: `${crop.h * 100}%` }}
              onPointerDown={(e) => onHandleDown(e, 'move')}
              onPointerMove={onHandleMove}
              onPointerUp={onHandleUp}
            >
              <span className="grid-line v1" /><span className="grid-line v2" /><span className="grid-line h1" /><span className="grid-line h2" />
              {HANDLES.map((h) => (
                <span
                  key={h}
                  className={`crop-handle ${h}`}
                  onPointerDown={(e) => onHandleDown(e, h)}
                  onPointerMove={onHandleMove}
                  onPointerUp={onHandleUp}
                />
              ))}
            </div>
          </div>
          {busy && (
            <div className="editor-busy" role="status">
              <div className="spinner" />
              <p>{isVideo ? t('editor.processingVideo') : t('editor.processing')}</p>
            </div>
          )}
        </div>
        <div className="editor-side">
          <section>
            <h3>{t('editor.transform')}</h3>
            <div className="row wrap">
              <button className="btn icon" onClick={() => addTransform({ op: 'rotate', degrees: 270 })} title={t('editor.rotateLeft')} aria-label={t('editor.rotateLeft')}><Icon name="rotateCcw" /></button>
              <button className="btn icon" onClick={() => addTransform({ op: 'rotate', degrees: 90 })} title={t('editor.rotateRight')} aria-label={t('editor.rotateRight')}><Icon name="rotateCw" /></button>
              <button className="btn icon" onClick={() => addTransform({ op: 'flip', direction: 'horizontal' })} title={t('editor.flipH')} aria-label={t('editor.flipH')}><Icon name="flipH" /></button>
              <button className="btn icon" onClick={() => addTransform({ op: 'flip', direction: 'vertical' })} title={t('editor.flipV')} aria-label={t('editor.flipV')}><Icon name="flipV" /></button>
            </div>
          </section>
          <section>
            <h3>{t('editor.crop')}</h3>
            <div className="row wrap">
              {PRESETS.map((p) => (
                <button
                  key={p}
                  className={`chip${preset === p ? ' active' : ''}`}
                  aria-pressed={preset === p}
                  onClick={() => {
                    setPreset(p)
                    applyPreset(p, invert)
                  }}
                >
                  {p === 'free' ? t('editor.free') : p === 'original' ? t('editor.original') : p}
                </button>
              ))}
            </div>
            <div className="row wrap mt">
              <button
                className="btn small"
                disabled={preset === 'free' || preset === 'original' || preset === '1:1'}
                onClick={() => {
                  setInvert(!invert)
                  applyPreset(preset, !invert)
                }}
              >
                {t('editor.swapOrientation')}
              </button>
              <button className="btn small" onClick={() => { setPreset('free'); setCrop({ x: 0, y: 0, w: 1, h: 1 }) }}>{t('editor.resetCrop')}</button>
            </div>
          </section>
          {!isVideo && (
            <>
              <section>
                <h3>{t('editor.adjust')}</h3>
                {(['brightness', 'contrast', 'saturation'] as const).map((k) => (
                  <label key={k} className="slider">
                    <span>{t(`editor.${k}`)}<output>{adjust[k]}</output></span>
                    <input type="range" min={-100} max={100} value={adjust[k]} onChange={(e) => setAdjust({ ...adjust, [k]: Number(e.target.value) })} onDoubleClick={() => setAdjust({ ...adjust, [k]: 0 })} />
                  </label>
                ))}
              </section>
              <section>
                <h3>{t('editor.resize')}</h3>
                <select value={resize} onChange={(e) => setResize(Number(e.target.value))} aria-label={t('editor.resize')}>
                  <option value={0}>{t('editor.noResize')}</option>
                  {[3840, 2048, 1600, 1280, 1024, 800].map((v) => (
                    <option key={v} value={v}>{t('editor.maxEdge', { n: v })}</option>
                  ))}
                </select>
              </section>
            </>
          )}
          {isVideo && (
            <>
              <section>
                <h3>{t('editor.trim')}</h3>
                <RangeSelector
                  max={Math.max(dur, 1)}
                  value={trim}
                  onChange={(v, which) => {
                    setTrim(v)
                    const el = videoRef.current
                    if (el) el.currentTime = (which === 0 ? v[0] : v[1]) / 1000
                  }}
                  labelStart={t('editor.trimStart')}
                  labelEnd={t('editor.trimEnd')}
                />
                <div className="row between small-text">
                  <span>{formatDuration(trim[0])}</span>
                  <span>{t('editor.length')}: {formatDuration(trim[1] - trim[0])}</span>
                  <span>{formatDuration(trim[1])}</span>
                </div>
                <div className="row mt">
                  <button
                    className="btn small"
                    onClick={() => {
                      const v = videoRef.current
                      if (!v) return
                      if (v.paused) {
                        if (v.currentTime * 1000 < trim[0] || v.currentTime * 1000 >= trim[1]) v.currentTime = trim[0] / 1000
                        void v.play()
                      } else v.pause()
                    }}
                  >
                    <Icon name="play" size={16} /> {t('editor.previewPlay')}
                  </button>
                </div>
              </section>
              <section>
                <label className="check">
                  <input type="checkbox" checked={muted} onChange={(e) => setMuted(e.target.checked)} />
                  <Icon name="volumeOff" size={16} /> {t('editor.mute')}
                </label>
              </section>
            </>
          )}
          <p className="muted small-text">{isVideo ? t('editor.videoHint') : t('editor.imageHint')}</p>
        </div>
      </div>
    </div>
  )
}

function RangeSelector({ max, value, onChange, labelStart, labelEnd }: { max: number; value: [number, number]; onChange: (v: [number, number], which: 0 | 1) => void; labelStart: string; labelEnd: string }) {
  const step = Math.max(1, Math.round(max / 1000))
  const pct = (v: number) => `${(v / max) * 100}%`
  return (
    <div className="range2">
      <div className="range2-track" />
      <div className="range2-fill" style={{ left: pct(value[0]), width: `${((value[1] - value[0]) / max) * 100}%` }} />
      <input
        type="range" min={0} max={max} step={step} value={value[0]} aria-label={labelStart}
        onChange={(e) => onChange([Math.min(Number(e.target.value), value[1] - 100), value[1]], 0)}
      />
      <input
        type="range" min={0} max={max} step={step} value={value[1]} aria-label={labelEnd}
        onChange={(e) => onChange([value[0], Math.max(Number(e.target.value), value[0] + 100)], 1)}
      />
    </div>
  )
}
