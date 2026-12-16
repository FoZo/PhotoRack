import { memo, useEffect, useState } from 'react'
import type { MediaUrls } from '../api/api'
import type { Media } from '../api/types'
import { useI18n } from '../i18n'
import { formatDuration } from '../lib/format'
import { dnd } from '../state/dnd'
import { useLongPress } from './useLongPress'
import { Icon } from './Icon'

interface Props {
  media: Media
  width: number
  height: number
  selected: boolean
  selecting: boolean
  selectable: boolean
  urls: MediaUrls
  /** Dragging starts a move/copy of the selection (or this item) onto a folder. */
  draggable?: boolean
  onDragStart?: (m: Media, e: React.DragEvent) => void
  /** Touch long-press: starts selection mode with this item. */
  onLongPress?: (m: Media) => void
  onActivate: (m: Media, e: React.MouseEvent | React.KeyboardEvent) => void
  onCheck: (m: Media, e: React.MouseEvent | React.KeyboardEvent) => void
  /** Right-click / context-menu key. */
  onContextMenu?: (m: Media, e: React.MouseEvent) => void
}

export const MediaTile = memo(function MediaTile({ media, width, height, selected, selecting, selectable, urls, draggable, onDragStart, onLongPress, onActivate, onCheck, onContextMenu }: Props) {
  const { t } = useI18n()
  const press = useLongPress(() => onLongPress?.(media))
  const lp = onLongPress ? press.handlers : null
  return (
    <div
      className={`tile${selected ? ' selected' : ''}${selecting ? ' selecting' : ''}`}
      style={{ width, height }}
      role="button"
      tabIndex={0}
      aria-label={media.name}
      data-mid={media.id}
      draggable={draggable || undefined}
      onDragStart={draggable ? (e) => (press.touching ? e.preventDefault() : onDragStart?.(media, e)) : undefined}
      onDragEnd={draggable ? () => dnd.end() : undefined}
      aria-pressed={selectable ? selected : undefined}
      onPointerDown={lp?.onPointerDown}
      onPointerMove={lp?.onPointerMove}
      onPointerUp={lp?.onPointerUp}
      onPointerCancel={lp?.onPointerCancel}
      onPointerLeave={lp?.onPointerLeave}
      onContextMenu={(e) => {
        lp?.onContextMenu(e)
        if (!e.defaultPrevented && !press.touching) onContextMenu?.(media, e)
      }}
      onClickCapture={lp?.onClickCapture}
      onClick={(e) => onActivate(media, e)}
      onKeyDown={(e) => {
        if (e.key === 'Enter') onActivate(media, e)
        else if (e.key === ' ' && selectable) {
          e.preventDefault()
          onCheck(media, e)
        }
      }}
    >
      <TileImage src={urls.thumb(media, 'sm')} />
      {selectable && (
        <button
          type="button"
          className="tile-check"
          role="checkbox"
          aria-checked={selected}
          aria-label={t('grid.select', { name: media.name })}
          onClick={(e) => {
            e.stopPropagation()
            onCheck(media, e)
          }}
        >
          <Icon name="check" size={14} />
        </button>
      )}
      <div className="tile-badges">
        {media.favorite && <Icon name="heart" size={14} filled className="fav" />}
        {media.category === 'raw' && <span className="badge raw">RAW</span>}
        {media.category !== 'raw' && media.hasRaw && <span className="raw-dot" role="img" title={t('lb.rawHidden')} aria-label={t('lb.rawHidden')} />}
        {media.type === 'video' && (
          <span className="badge video">
            <Icon name="play" size={10} filled /> {formatDuration(media.durationMs)}
          </span>
        )}
      </div>
    </div>
  )
})

// Retry delays after a thumbnail fails to load: the server answers "busy" while a long queue of
// thumbnails (a folder of RAW files) is being made.
const RETRY_MS = [4000, 15000]

/** The tile's thumbnail: tried again a couple of times, then a placeholder instead of a broken image. */
function TileImage({ src }: { src: string }) {
  const [state, setState] = useState({ src, tries: 0, failed: false })
  const cur = state.src === src ? state : { src, tries: 0, failed: false }
  useEffect(() => {
    if (!cur.failed || cur.tries >= RETRY_MS.length) return
    const t = window.setTimeout(() => setState({ src, tries: cur.tries + 1, failed: false }), RETRY_MS[cur.tries])
    return () => window.clearTimeout(t)
  }, [cur.failed, cur.tries, src])
  if (cur.failed && cur.tries >= RETRY_MS.length) {
    return (
      <span className="tile-missing" aria-hidden="true">
        <Icon name="camera" size={28} />
      </span>
    )
  }
  const url = cur.tries ? `${src}${src.includes('?') ? '&' : '?'}retry=${cur.tries}` : src
  return <img src={url} alt="" loading="lazy" decoding="async" draggable={false} onError={() => setState({ src, tries: cur.tries, failed: true })} />
}
