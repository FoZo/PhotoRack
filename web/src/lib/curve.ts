// Tone curves of the RAW editor: the same monotone cubic (Fritsch-Carlson) the server applies
// (server/internal/develop/pipeline.go newLUT), used to draw the curve and edit its points.

export type CurvePoint = [number, number]

/** The curve that changes nothing. */
export const IDENTITY: CurvePoint[] = [[0, 0], [1, 1]]

/** Smallest gap between two points' inputs, so they stay in increasing order. */
export const MIN_GAP = 0.02

/** At most this many points (the server's limit). */
export const MAX_POINTS = 16

/** Whether the points leave the image as it is. */
export function isIdentity(pts: CurvePoint[]): boolean {
  return pts.length < 2 || (pts[0][0] === 0 && pts[pts.length - 1][0] === 1 && pts.every(([x, y]) => Math.abs(x - y) < 1e-6))
}

/** Samples the curve at n+1 evenly spaced inputs from 0 to 1. */
export function sampleCurve(pts: CurvePoint[], n = 128): number[] {
  if (pts.length < 2) return Array.from({ length: n + 1 }, (_, i) => i / n)
  const k = pts.length
  const d = new Array<number>(k - 1)
  for (let i = 0; i < k - 1; i++) d[i] = (pts[i + 1][1] - pts[i][1]) / (pts[i + 1][0] - pts[i][0])
  const m = new Array<number>(k)
  m[0] = d[0]
  m[k - 1] = d[k - 2]
  for (let i = 1; i < k - 1; i++) m[i] = d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2
  for (let i = 0; i < k - 1; i++) {
    if (d[i] === 0) {
      m[i] = 0
      m[i + 1] = 0
      continue
    }
    const a = m[i] / d[i]
    const b = m[i + 1] / d[i]
    const s = a * a + b * b
    if (s > 9) {
      const t = 3 / Math.sqrt(s)
      m[i] = t * a * d[i]
      m[i + 1] = t * b * d[i]
    }
  }
  const out: number[] = []
  let seg = 0
  for (let j = 0; j <= n; j++) {
    const x = j / n
    let y: number
    if (x <= pts[0][0]) y = pts[0][1]
    else if (x >= pts[k - 1][0]) y = pts[k - 1][1]
    else {
      while (seg < k - 2 && x > pts[seg + 1][0]) seg++
      const x0 = pts[seg][0]
      const h = pts[seg + 1][0] - x0
      const t = (x - x0) / h
      const t2 = t * t
      const t3 = t2 * t
      y = (2 * t3 - 3 * t2 + 1) * pts[seg][1] + (t3 - 2 * t2 + t) * h * m[seg] + (-2 * t3 + 3 * t2) * pts[seg + 1][1] + (t3 - t2) * h * m[seg + 1]
    }
    out.push(Math.min(1, Math.max(0, y)))
  }
  return out
}

const clamp01 = (v: number) => Math.min(1, Math.max(0, v))
const round = (v: number) => Math.round(v * 1000) / 1000

/** Adds a point at x (keeping the curve's value there), returning the new points and its index; null when there is no room. */
export function addPoint(pts: CurvePoint[], x: number, y: number): { pts: CurvePoint[]; index: number } | null {
  if (pts.length >= MAX_POINTS) return null
  x = round(clamp01(x))
  const i = pts.findIndex(([px]) => px > x)
  if (i <= 0) return null
  if (x - pts[i - 1][0] < MIN_GAP || pts[i][0] - x < MIN_GAP) return null
  const next = [...pts.slice(0, i), [x, round(clamp01(y))] as CurvePoint, ...pts.slice(i)]
  return { pts: next, index: i }
}

/** Moves point i to (x, y): the end points keep their inputs, the others stay between their neighbours. */
export function movePoint(pts: CurvePoint[], i: number, x: number, y: number): CurvePoint[] {
  const next = pts.map((p) => [...p] as CurvePoint)
  if (i === 0 || i === pts.length - 1) x = pts[i][0]
  else x = Math.min(pts[i + 1][0] - MIN_GAP, Math.max(pts[i - 1][0] + MIN_GAP, x))
  next[i] = [round(clamp01(x)), round(clamp01(y))]
  return next
}

/** Removes point i (never an end point). */
export function removePoint(pts: CurvePoint[], i: number): CurvePoint[] {
  if (i <= 0 || i >= pts.length - 1) return pts
  return pts.filter((_, j) => j !== i)
}
