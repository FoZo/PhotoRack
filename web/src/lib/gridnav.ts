/** Moves focus between focusable items of a visual grid by geometry (arrow keys). */
export function arrowNavigate(e: React.KeyboardEvent<HTMLElement>, itemSelector: string) {
  const keys = ['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown']
  if (!keys.includes(e.key) || e.ctrlKey || e.metaKey || e.altKey || e.shiftKey) return
  const cur = (e.target as HTMLElement).closest<HTMLElement>(itemSelector)
  if (!cur) return
  const items = [...e.currentTarget.querySelectorAll<HTMLElement>(itemSelector)]
  const c = cur.getBoundingClientRect()
  const cx = c.left + c.width / 2
  const cy = c.top + c.height / 2
  let best: HTMLElement | null = null
  let bestScore = Infinity
  for (const el of items) {
    if (el === cur) continue
    const r = el.getBoundingClientRect()
    const dx = r.left + r.width / 2 - cx
    const dy = r.top + r.height / 2 - cy
    const ok =
      e.key === 'ArrowRight' ? dx > 4 && Math.abs(dy) < c.height / 2
      : e.key === 'ArrowLeft' ? dx < -4 && Math.abs(dy) < c.height / 2
      : e.key === 'ArrowDown' ? dy > 4
      : dy < -4
    if (!ok) continue
    const score = e.key === 'ArrowLeft' || e.key === 'ArrowRight' ? Math.abs(dx) : Math.abs(dy) * 1000 + Math.abs(dx)
    if (score < bestScore) {
      bestScore = score
      best = el
    }
  }
  if (best) {
    e.preventDefault()
    best.focus()
  }
}
