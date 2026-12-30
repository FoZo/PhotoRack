import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from 'react'
import { createPortal } from 'react-dom'
import { useI18n } from '../i18n'
import { Icon } from './Icon'

export interface MenuItem {
  label: string
  icon?: Parameters<typeof Icon>[0]['name']
  onClick: () => void
  danger?: boolean
  hidden?: boolean
  /** Why it cannot be used now: shown as a tooltip on the switched-off item. */
  disabledReason?: string | null
}

const GAP = 4
const MARGIN = 8

/**
 * Small popup menu button. The list is rendered in a portal with fixed
 * positioning so it is never clipped by a parent with overflow hidden (cards,
 * virtualized grids) and flips up/left when it would leave the viewport.
 */
export function Menu({ items, label, trigger }: { items: MenuItem[]; label?: string; trigger?: ReactNode }) {
  const { t } = useI18n()
  const [open, setOpen] = useState(false)
  const [pos, setPos] = useState<{ top: number; left: number; maxHeight: number } | null>(null)
  const btnRef = useRef<HTMLButtonElement>(null)
  const listRef = useRef<HTMLUListElement>(null)

  const place = () => {
    const b = btnRef.current?.getBoundingClientRect()
    const l = listRef.current
    if (!b || !l) return
    const vw = window.innerWidth
    const vh = window.innerHeight
    const w = l.offsetWidth
    const h = l.scrollHeight
    // Align right edges by default (button is usually at a right corner).
    let left = b.right - w
    if (left < MARGIN) left = Math.min(b.left, vw - w - MARGIN)
    left = Math.max(MARGIN, left)
    const below = vh - b.bottom - GAP - MARGIN
    const above = b.top - GAP - MARGIN
    let top: number
    let maxHeight: number
    if (h <= below || below >= above) {
      top = b.bottom + GAP
      maxHeight = below
    } else {
      maxHeight = above
      top = b.top - GAP - Math.min(h, above)
    }
    setPos({ top, left, maxHeight })
  }

  useLayoutEffect(() => {
    if (!open) {
      setPos(null)
      return
    }
    place()
  }, [open])

  // Focus the first item once the list is positioned (hidden elements cannot take focus).
  const placed = pos !== null
  useEffect(() => {
    if (placed) listRef.current?.querySelector<HTMLElement>('button')?.focus({ preventScroll: true })
  }, [placed])

  useEffect(() => {
    if (!open) return
    const onDown = (e: MouseEvent) => {
      const tgt = e.target as Node
      if (btnRef.current?.contains(tgt) || listRef.current?.contains(tgt)) return
      setOpen(false)
    }
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault()
        e.stopPropagation()
        setOpen(false)
        btnRef.current?.focus()
      } else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault()
        const btns = [...(listRef.current?.querySelectorAll<HTMLElement>('button') ?? [])]
        const i = btns.indexOf(document.activeElement as HTMLElement)
        btns[(i + (e.key === 'ArrowDown' ? 1 : -1) + btns.length) % btns.length]?.focus()
      }
    }
    // Close on outer scroll/resize: the anchor moved, a stale fixed position would float.
    const onScroll = (e: Event) => {
      if (listRef.current?.contains(e.target as Node)) return
      setOpen(false)
    }
    const onResize = () => setOpen(false)
    document.addEventListener('mousedown', onDown)
    document.addEventListener('keydown', onKey, true)
    window.addEventListener('scroll', onScroll, true)
    window.addEventListener('resize', onResize)
    return () => {
      document.removeEventListener('mousedown', onDown)
      document.removeEventListener('keydown', onKey, true)
      window.removeEventListener('scroll', onScroll, true)
      window.removeEventListener('resize', onResize)
    }
  }, [open])

  const visible = items.filter((i) => !i.hidden)
  if (visible.length === 0) return null
  return (
    <div className="menu">
      <button
        ref={btnRef}
        className="icon-btn"
        aria-haspopup="menu"
        aria-expanded={open}
        aria-label={label ?? t('common.more')}
        title={label ?? t('common.more')}
        onClick={(e) => {
          e.stopPropagation()
          setOpen(!open)
        }}
      >
        {trigger ?? <Icon name="dots" />}
      </button>
      {open &&
        createPortal(
          <ul
            ref={listRef}
            className="menu-list menu-list-floating"
            role="menu"
            style={pos ? { top: pos.top, left: pos.left, maxHeight: pos.maxHeight } : { top: 0, left: 0, visibility: 'hidden' }}
            onMouseDown={(e) => e.stopPropagation()}
            onClick={(e) => e.stopPropagation()}
            onContextMenu={(e) => e.preventDefault()}
          >
            {visible.map((i) => (
              <li key={i.label} role="none">
                <button
                  role="menuitem"
                  className={i.danger ? 'danger' : ''}
                  aria-disabled={i.disabledReason ? true : undefined}
                  title={i.disabledReason ?? undefined}
                  onClick={(e) => {
                    e.stopPropagation()
                    if (i.disabledReason) return
                    setOpen(false)
                    i.onClick()
                  }}
                >
                  {i.icon && <Icon name={i.icon} size={16} />} {i.label}
                </button>
              </li>
            ))}
          </ul>,
          document.body,
        )}
    </div>
  )
}
