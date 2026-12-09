import { useEffect, useRef } from 'react'
import { useI18n } from '../i18n'
import { autoScroll, dnd, useDragState } from '../state/dnd'
import { Icon } from './Icon'

/**
 * App-wide drag support: a badge that follows the pointer with the item count and the operation
 * (Move, or Copy while Ctrl/Alt is held), edge auto-scrolling, and cleanup when a drag ends.
 */
export function DragLayer() {
  const { t, tn } = useI18n()
  const state = useDragState()
  const badge = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const place = (x: number, y: number) => {
      const el = badge.current
      if (el) el.style.transform = `translate(${x + 16}px, ${y + 18}px)`
    }
    const over = (e: DragEvent) => {
      autoScroll(e.clientX, e.clientY)
      if (!dnd.active) return
      dnd.setCopy(e.ctrlKey || e.altKey)
      place(e.clientX, e.clientY)
    }
    const start = (e: DragEvent) => place(e.clientX, e.clientY)
    const end = () => dnd.end()
    window.addEventListener('dragover', over)
    window.addEventListener('dragstart', start, true)
    window.addEventListener('dragend', end)
    window.addEventListener('drop', end)
    return () => {
      window.removeEventListener('dragover', over)
      window.removeEventListener('dragstart', start, true)
      window.removeEventListener('dragend', end)
      window.removeEventListener('drop', end)
    }
  }, [])

  if (!state) return null
  const folders = state.items.filter((i) => i.isDir).length
  return (
    <div ref={badge} className={`drag-badge${state.copy ? ' copy' : ''}`} aria-hidden="true" data-testid="drag-badge">
      <Icon name={folders > 0 && folders === state.items.length ? 'folder' : 'camera'} size={16} />
      <strong>{tn('items', state.items.length)}</strong>
      <span className="drag-op">{state.copy ? t('common.copy') : t('common.move')}</span>
    </div>
  )
}
