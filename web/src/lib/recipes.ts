import type { DevelopSettings } from '../api/types'

// Recipes of the RAW editor: named looks. Most are film looks, color tables on the server
// (server/internal/develop/films). The ones below imitate looks for which there is no freely
// licensed table, with the editor's own sliders and curves.

type Curve = [number, number][]

/** What a recipe sets. Exposure, sharpening and noise reduction belong to the photo and stay. */
type Look = Omit<DevelopSettings, 'exposure' | 'sharpen' | 'denoise'>

interface LookInput extends Partial<Omit<Look, 'curves' | 'hsl'>> {
  curves?: Partial<Look['curves']>
  hsl?: Partial<Look['hsl']>
}

export interface Recipe {
  name: string
  settings: DevelopSettings
}

const ZERO = [0, 0, 0, 0, 0, 0, 0, 0]

export const NEUTRAL: DevelopSettings = {
  temperature: 0, tint: 0, exposure: 0, contrast: 0, highlights: 0, shadows: 0, whites: 0, blacks: 0,
  vibrance: 0, saturation: 0, sharpen: 0, denoise: 0,
  curves: { rgb: [], r: [], g: [], b: [] },
  hsl: { hue: ZERO, saturation: ZERO, luminance: ZERO },
  film: '', filmAmount: 0,
}

const recipe = (name: string, { curves, hsl, ...rest }: LookInput): Recipe => ({
  name,
  settings: { ...NEUTRAL, ...rest, curves: { ...NEUTRAL.curves, ...curves }, hsl: { ...NEUTRAL.hsl, ...hsl } },
})

/** A curve with its black point, middle and white point moved by the given amounts. */
const tone = (black: number, middle: number, white: number): Curve => [[0, Math.max(0, black)], [0.5, 0.5 + middle], [1, Math.min(1, 1 + white)]]

// Color bands, in this order: red, orange, yellow, green, aqua, blue, purple, magenta. Hue: positive
// turns red to orange, yellow to green, green to aqua and blue to purple.

export const APPROXIMATE: Recipe[] = [
  recipe('Classic Chrome', {
    contrast: 18, highlights: -10, saturation: -16,
    hsl: { hue: [6, 0, -10, -12, 0, -20, 0, 0], saturation: [-8, -6, -6, -22, -10, -14, -20, -20], luminance: [-10, 0, 0, -12, -10, -20, 0, 0] },
  }),
  recipe('Classic Negative', {
    contrast: 26, saturation: -8,
    curves: { r: tone(0, 0.01, 0), b: tone(0.02, 0, -0.03) },
    hsl: { hue: [14, 0, -6, 30, 0, -22, 0, 0], saturation: [6, -4, -14, -22, -8, -8, -20, -10], luminance: [-10, 0, 0, -16, -10, -14, 0, 0] },
  }),
  recipe('Eterna', {
    contrast: -16, highlights: -14, shadows: 12, saturation: -24, curves: { rgb: tone(0.02, 0, -0.02) },
    hsl: { hue: [0, 0, 0, 10, 0, -10, 0, 0] },
  }),
  recipe('Gold 200', {
    temperature: 26, tint: 2, contrast: 12, highlights: -8, saturation: 4, vibrance: 6,
    curves: { b: tone(0.02, -0.03, -0.06) },
    hsl: { hue: [6, 4, -8, -10, 0, -10, 0, 0], saturation: [4, 8, 14, -8, -6, -10, 0, 0], luminance: [0, 4, 6, -4, 0, -6, 0, 0] },
  }),
  recipe('CineStill 800T', {
    temperature: -42, tint: 6, contrast: 10, highlights: -12, shadows: 12, saturation: -4,
    curves: { r: tone(0, -0.01, 0), g: tone(0.01, 0, 0), b: tone(0.035, 0.01, -0.02) },
    hsl: { hue: [6, 0, 0, 16, 0, -14, 0, 0], saturation: [12, 6, 0, -14, 6, 0, 0, 0] },
  }),
  recipe('Acros + R', { contrast: 26, saturation: -100, hsl: { luminance: [70, 45, 25, -20, -85, -100, -30, 30] } }),
]

/** The look of a film: its color table and nothing else. */
export const filmRecipe = (f: { id: string; name: string }): Recipe => ({ name: f.name, settings: { ...NEUTRAL, film: f.id, filmAmount: 100 } })

/** The recipe's look on a photo: exposure, sharpening and noise reduction of the photo stay. */
export function applyRecipe(current: DevelopSettings, look: DevelopSettings): DevelopSettings {
  return { ...look, exposure: current.exposure, sharpen: current.sharpen, denoise: current.denoise }
}

/** The part of the settings that a recipe holds. */
export const lookOf = (s: DevelopSettings): DevelopSettings => applyRecipe(NEUTRAL, s)
