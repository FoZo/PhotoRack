/** Range [start, end) of equally wide cells to render for a horizontally scrolled strip. */
export function stripWindow(scrollLeft: number, width: number, cell: number, count: number, overscan: number): { start: number; end: number } {
  const first = Math.floor(Math.max(0, scrollLeft) / cell)
  const last = Math.ceil((Math.max(0, scrollLeft) + width) / cell)
  const end = Math.min(count, last + overscan)
  return { start: Math.max(0, Math.min(first - overscan, end)), end }
}
