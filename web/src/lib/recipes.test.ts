import { describe, expect, it } from 'vitest'
import { sampleCurve } from './curve'
import { BLACK_WHITE, COLOR_FILM, FUJIFILM, NEUTRAL, applyRecipe, lookOf } from './recipes'

const ALL = [...FUJIFILM, ...COLOR_FILM, ...BLACK_WHITE]

describe('RAW recipes', () => {
  it('are all settings the server accepts, with unique names', () => {
    expect(new Set(ALL.map((r) => r.name)).size).toBe(ALL.length)
    for (const { name, settings: s } of ALL) {
      const { exposure, sharpen, denoise, curves, hsl, ...sliders } = s
      expect([exposure, sharpen, denoise], name).toEqual([0, 0, 0])
      for (const v of [...Object.values(sliders), ...hsl.hue, ...hsl.saturation, ...hsl.luminance]) {
        expect(Number.isInteger(v) && Math.abs(v) <= 100, `${name}: ${v}`).toBe(true)
      }
      for (const band of Object.values(hsl)) expect(band, name).toHaveLength(8)
      for (const c of Object.values(curves)) {
        for (const p of c.flat()) expect(p >= 0 && p <= 1, name).toBe(true)
        const y = sampleCurve(c)
        expect(y.every((v, i) => i === 0 || v >= y[i - 1]), name).toBe(true)
      }
    }
  })
  it('keep exposure, sharpening and noise reduction of the photo', () => {
    const photo = { ...NEUTRAL, exposure: 1.2, sharpen: 30, denoise: 20, contrast: 50 }
    const s = applyRecipe(photo, COLOR_FILM[0].settings)
    expect([s.exposure, s.sharpen, s.denoise]).toEqual([1.2, 30, 20])
    expect(s.contrast).toBe(COLOR_FILM[0].settings.contrast)
    expect(lookOf(s)).toEqual(COLOR_FILM[0].settings)
    expect(applyRecipe(s, NEUTRAL).contrast).toBe(0)
  })
  it('black and white recipes leave no color', () => {
    for (const r of BLACK_WHITE) expect(r.settings.saturation).toBe(-100)
  })
})
