import qrcode from 'qrcode-generator'

/** Builds an SVG path (one rect per dark module) for the text; rendered inline, so no script or image sources are needed. */
export function qrPath(text: string): { path: string; size: number } {
  const qr = qrcode(0, 'M')
  qr.addData(text)
  qr.make()
  const n = qr.getModuleCount()
  let path = ''
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) {
      if (qr.isDark(y, x)) path += `M${x},${y}h1v1h-1z`
    }
  }
  return { path, size: n }
}
