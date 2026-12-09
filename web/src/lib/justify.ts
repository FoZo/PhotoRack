export interface JustifiedRow {
  start: number
  end: number // exclusive
  height: number
  /** Widths of each item in the row (same length as end-start). */
  widths: number[]
}

/**
 * Row based justified layout. Items are packed until the row at target height would reach the
 * container width, then the row height is scaled so the row fills the width exactly. The last row
 * is not stretched (it keeps at most the target height).
 */
export function justify(aspects: number[], width: number, targetHeight: number, gap: number, maxHeight = targetHeight * 1.6): JustifiedRow[] {
  const rows: JustifiedRow[] = []
  if (width <= 0 || aspects.length === 0) return rows
  const asp = aspects.map((a) => (Number.isFinite(a) && a > 0.05 ? Math.min(a, 8) : 1))
  let start = 0
  let sum = 0
  for (let i = 0; i < asp.length; i++) {
    sum += asp[i]
    const count = i - start + 1
    const rowWidthAtTarget = sum * targetHeight + gap * (count - 1)
    if (rowWidthAtTarget >= width) {
      const h = Math.min((width - gap * (count - 1)) / sum, maxHeight)
      rows.push(makeRow(asp, start, i + 1, h, gap, width, true))
      start = i + 1
      sum = 0
    }
  }
  if (start < asp.length) {
    rows.push(makeRow(asp, start, asp.length, targetHeight, gap, width, false))
  }
  return rows
}

function makeRow(asp: number[], start: number, end: number, h: number, gap: number, width: number, fill: boolean): JustifiedRow {
  const widths: number[] = []
  for (let i = start; i < end; i++) widths.push(asp[i] * h)
  if (fill) {
    // distribute rounding so that the row exactly fills the width
    const total = widths.reduce((a, b) => a + b, 0) + gap * (end - start - 1)
    if (total > 0 && total < width * 1.0001) {
      const scale = (width - gap * (end - start - 1)) / widths.reduce((a, b) => a + b, 0)
      if (scale > 0.9 && scale < 1.1) for (let i = 0; i < widths.length; i++) widths[i] *= scale
    }
  }
  return { start, end, height: h, widths }
}

/** Rough height estimate of a not yet loaded section with `count` items. */
export function estimateSectionHeight(count: number, width: number, targetHeight: number, gap: number, avgAspect = 1.4): number {
  if (count <= 0 || width <= 0) return 0
  const perRow = Math.max(1, Math.floor((width + gap) / (targetHeight * avgAspect + gap)))
  const rows = Math.ceil(count / perRow)
  return rows * (targetHeight + gap)
}
