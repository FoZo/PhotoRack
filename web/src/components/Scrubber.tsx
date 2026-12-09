import { useMemo, useRef, useState } from 'react'
import { useI18n } from '../i18n'

export interface ScrubMark {
  year: number
  month: number
  label: string
  top: number
}

interface Props {
  marks: ScrubMark[]
  scrollTop: number
  total: number
  viewport: number
  onJump: (top: number) => void
}

/** Vertical date scrubber: year/month ticks proportional to content height; click or drag to jump. */
export function Scrubber({ marks, scrollTop, total, viewport, onJump }: Props) {
  const { t } = useI18n()
  const track = useRef<HTMLDivElement>(null)
  const [hover, setHover] = useState<{ y: number; label: string } | null>(null)
  const [dragging, setDragging] = useState(false)
  const trackH = Math.max(100, viewport - 24)
  const contentH = Math.max(1, total)

  const positioned = useMemo(() => {
    let lastLabelY = -100
    let lastYear = -1
    return marks.map((m) => {
      const y = (m.top / contentH) * trackH
      const showYear = m.year !== lastYear && y - lastLabelY >= 16
      if (showYear) {
        lastLabelY = y
      }
      lastYear = m.year
      return { ...m, y, showYear }
    })
  }, [marks, contentH, trackH])

  const markAt = (top: number) => {
    let cur = marks[0]
    for (const m of marks) {
      if (m.top <= top + 1) cur = m
      else break
    }
    return cur
  }

  const fromEvent = (e: React.PointerEvent) => {
    const r = track.current!.getBoundingClientRect()
    const y = Math.min(trackH, Math.max(0, e.clientY - r.top))
    const top = (y / trackH) * contentH
    return { y, top, mark: markAt(top) }
  }

  const current = markAt(scrollTop + 1)
  const thumbY = Math.min(trackH - 2, Math.max(0, (scrollTop / contentH) * trackH))

  return (
    <div
      className="scrubber"
      style={{ height: trackH }}
      ref={track}
      role="slider"
      aria-label={t('grid.scrubber')}
      aria-valuetext={current?.label}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-valuenow={Math.round((scrollTop / contentH) * 100)}
      tabIndex={0}
      onKeyDown={(e) => {
        const idx = marks.indexOf(current)
        if (e.key === 'ArrowDown' && marks[idx + 1]) onJump(marks[idx + 1].top)
        else if (e.key === 'ArrowUp' && marks[idx - 1]) onJump(marks[idx - 1].top)
        else return
        e.preventDefault()
      }}
      onPointerDown={(e) => {
        track.current?.setPointerCapture(e.pointerId)
        setDragging(true)
        const p = fromEvent(e)
        setHover({ y: p.y, label: p.mark.label })
        onJump(p.top)
      }}
      onPointerMove={(e) => {
        const p = fromEvent(e)
        setHover({ y: p.y, label: p.mark.label })
        if (dragging) onJump(p.top)
      }}
      onPointerUp={() => setDragging(false)}
      onPointerLeave={() => !dragging && setHover(null)}
    >
      <div className="scrub-line" />
      {positioned.map((m) => (
        <div key={`${m.year}-${m.month}`} className={`scrub-mark${m.showYear ? ' year' : ''}`} style={{ top: m.y }}>
          {m.showYear ? <span>{m.year}</span> : <i />}
        </div>
      ))}
      <div className="scrub-thumb" style={{ top: thumbY }} />
      {hover && (
        <div className="scrub-tip" style={{ top: hover.y }}>
          {hover.label}
        </div>
      )}
    </div>
  )
}
