/** How often each brightness (0..255) occurs, per color, and the share of pixels at the ends. */
export interface Histogram {
  r: number[]
  g: number[]
  b: number[]
  /** Share (0..1) of pixels with a color at its maximum / with all colors at 0. */
  blown: number
  blocked: number
}

/** Counts RGBA pixels (as from a canvas). */
export function histogramOf(px: ArrayLike<number>): Histogram {
  const r = new Array<number>(256).fill(0)
  const g = new Array<number>(256).fill(0)
  const b = new Array<number>(256).fill(0)
  let blown = 0
  let blocked = 0
  for (let i = 0; i + 3 < px.length; i += 4) {
    const x = px[i]
    const y = px[i + 1]
    const z = px[i + 2]
    r[x]++
    g[y]++
    b[z]++
    // the preview is a JPEG: its ends are a little blurred
    if (x >= 254 || y >= 254 || z >= 254) blown++
    else if (x <= 1 && y <= 1 && z <= 1) blocked++
  }
  const n = Math.max(1, Math.floor(px.length / 4))
  return { r, g, b, blown: blown / n, blocked: blocked / n }
}

/** The height that fills the graph: the ends are left out, or a white sky would flatten the rest. */
export function histogramTop(h: Histogram): number {
  let top = 1
  for (const c of [h.r, h.g, h.b]) for (let i = 2; i < 254; i++) top = Math.max(top, c[i])
  return top
}

/** An SVG area (256 x 100) of one color. */
export function histogramPath(bins: number[], top: number): string {
  return `M0 100${bins.map((v, i) => `L${i} ${(100 - Math.min(1, v / top) * 100).toFixed(1)}`).join('')}L255 100Z`
}

/** Reads a picture's histogram; null when the browser cannot. */
export async function readHistogram(blob: Blob): Promise<Histogram | null> {
  try {
    const bmp = await createImageBitmap(blob)
    const c = document.createElement('canvas')
    c.width = bmp.width
    c.height = bmp.height
    const ctx = c.getContext('2d', { willReadFrequently: true })
    if (!ctx) return null
    ctx.drawImage(bmp, 0, 0)
    bmp.close()
    return histogramOf(ctx.getImageData(0, 0, c.width, c.height).data)
  } catch {
    return null
  }
}
