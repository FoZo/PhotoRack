export interface Rect {
  x: number
  y: number
  w: number
  h: number
}

export type Handle = 'nw' | 'n' | 'ne' | 'e' | 'se' | 's' | 'sw' | 'w' | 'move'

export const MIN_CROP = 0.04

/** Aspect ratio (w/h) for presets; 0 = free, null = original image ratio. */
export type Preset = 'free' | 'original' | '1:1' | '4:3' | '3:2' | '16:9'

export function presetRatio(preset: Preset, imageRatio: number): number {
  switch (preset) {
    case 'free': return 0
    case 'original': return imageRatio
    case '1:1': return 1
    case '4:3': return 4 / 3
    case '3:2': return 3 / 2
    case '16:9': return 16 / 9
  }
}

/** Largest centered rect with the given pixel ratio inside an image of ratio imageRatio. Rect is in fractions. */
export function fitRatio(ratio: number, imageRatio: number): Rect {
  if (ratio <= 0) return { x: 0, y: 0, w: 1, h: 1 }
  // in fractions: (w * W) / (h * H) = ratio -> w/h = ratio / imageRatio
  const wh = ratio / imageRatio
  let w = 1
  let h = w / wh
  if (h > 1) {
    h = 1
    w = wh
  }
  return { x: (1 - w) / 2, y: (1 - h) / 2, w, h }
}

const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v))

/**
 * Applies a drag of (dx, dy) fractions to a handle. `ratio` is the pixel aspect ratio (0 = free);
 * `imageRatio` is image width/height so the ratio can be converted to fractions.
 */
export function dragRect(start: Rect, handle: Handle, dx: number, dy: number, ratio: number, imageRatio: number): Rect {
  if (handle === 'move') {
    return {
      ...start,
      x: clamp(start.x + dx, 0, 1 - start.w),
      y: clamp(start.y + dy, 0, 1 - start.h),
    }
  }
  let left = start.x
  let top = start.y
  let right = start.x + start.w
  let bottom = start.y + start.h
  if (handle.includes('w')) left = clamp(left + dx, 0, right - MIN_CROP)
  if (handle.includes('e')) right = clamp(right + dx, left + MIN_CROP, 1)
  if (handle.includes('n')) top = clamp(top + dy, 0, bottom - MIN_CROP)
  if (handle.includes('s')) bottom = clamp(bottom + dy, top + MIN_CROP, 1)
  if (ratio <= 0) return { x: left, y: top, w: right - left, h: bottom - top }

  const wh = ratio / imageRatio // desired w/h in fractions
  let w = right - left
  let h = bottom - top
  const hasW = handle.includes('w') || handle.includes('e')
  const hasH = handle.includes('n') || handle.includes('s')
  if (hasW && !hasH) h = w / wh
  else if (hasH && !hasW) w = h * wh
  else if (w / h > wh) w = h * wh
  else h = w / wh
  // anchor is the opposite corner/edge
  let x = handle.includes('w') ? right - w : left
  let y = handle.includes('n') ? bottom - h : top
  if (handle === 'n' || handle === 's') x = start.x + (start.w - w) / 2
  if (handle === 'e' || handle === 'w') y = start.y + (start.h - h) / 2
  // keep inside the image, shrinking keeping the ratio
  const maxW = Math.min(w, 1, 1 * wh)
  if (maxW < w) {
    w = maxW
    h = w / wh
  }
  if (h > 1) {
    h = 1
    w = h * wh
  }
  x = clamp(x, 0, 1 - w)
  y = clamp(y, 0, 1 - h)
  return { x, y, w, h }
}

/** Rotation matrix helpers for CSS preview of a history of rotate/flip operations. */
export type TransformOp = { op: 'rotate'; degrees: 90 | 180 | 270 } | { op: 'flip'; direction: 'horizontal' | 'vertical' }

/** Merge consecutive ops: rotations add up, identical flips cancel. */
export function normalizeTransforms(ops: TransformOp[]): TransformOp[] {
  const out: TransformOp[] = []
  for (const o of ops) {
    const last = out[out.length - 1]
    if (o.op === 'rotate' && last && last.op === 'rotate') {
      const sum = (last.degrees + o.degrees) % 360
      out.pop()
      if (sum !== 0) out.push({ op: 'rotate', degrees: sum as 90 | 180 | 270 })
    } else if (o.op === 'flip' && last && last.op === 'flip' && last.direction === o.direction) {
      out.pop()
    } else {
      out.push(o)
    }
  }
  return out
}

/** 2x2 matrix [a b; c d] in CSS convention (x' = a*x + c*y, y' = b*x + d*y). */
export type Mat = [number, number, number, number]

export function composeTransforms(ops: TransformOp[]): Mat {
  let m: Mat = [1, 0, 0, 1]
  for (const o of ops) {
    let n: Mat
    if (o.op === 'rotate') {
      const r = (o.degrees * Math.PI) / 180
      const cos = Math.round(Math.cos(r))
      const sin = Math.round(Math.sin(r))
      n = [cos, sin, -sin, cos]
    } else if (o.direction === 'horizontal') n = [-1, 0, 0, 1]
    else n = [1, 0, 0, -1]
    // new = n * m
    m = [
      n[0] * m[0] + n[2] * m[1],
      n[1] * m[0] + n[3] * m[1],
      n[0] * m[2] + n[2] * m[3],
      n[1] * m[2] + n[3] * m[3],
    ]
  }
  return m.map((v) => v + 0) as Mat
}

/** True when the composed transform swaps width and height. */
export function swapsAxes(m: Mat): boolean {
  return m[0] === 0
}

export function cropToOp(r: Rect): { op: 'crop'; x: number; y: number; width: number; height: number } | null {
  if (r.x <= 0.0005 && r.y <= 0.0005 && r.w >= 0.999 && r.h >= 0.999) return null
  const round = (v: number) => Math.round(v * 10000) / 10000
  return { op: 'crop', x: round(r.x), y: round(r.y), width: round(r.w), height: round(r.h) }
}
