/**
 * Colors of the interface. A theme is only an accent and a page background for light and for dark;
 * everything else is worked out from these two, so that any color somebody picks stays readable.
 * The app does the same (mobile/lib/ui/palette.dart); keep the two and their tests in step.
 */

export interface ThemeColors {
  /** One of THEMES; anything else means the first. */
  name: string
  /** Own colors, #rrggbb; empty = the ones of the theme. */
  accent: string
  bgLight: string
  bgDark: string
}

export const NO_COLORS: ThemeColors = { name: '', accent: '', bgLight: '', bgDark: '' }

export interface ThemePreset {
  name: string
  accentLight: string
  accentDark: string
  bgLight: string
  bgDark: string
}

export const THEMES = [
  { name: 'green', accentLight: '#3f6e66', accentDark: '#7fb5a9', bgLight: '#f5f3ee', bgDark: '#121514' },
  { name: 'ocean', accentLight: '#1f6391', accentDark: '#7db8e0', bgLight: '#eff4f8', bgDark: '#0e151b' },
  { name: 'violet', accentLight: '#6a4fa3', accentDark: '#b7a2ea', bgLight: '#f4f1fa', bgDark: '#15121c' },
  { name: 'rose', accentLight: '#a8415f', accentDark: '#eb9db2', bgLight: '#fbf1f3', bgDark: '#1b1215' },
  { name: 'terracotta', accentLight: '#a5512b', accentDark: '#e7a27d', bgLight: '#faf2ea', bgDark: '#1a130f' },
  { name: 'gold', accentLight: '#7d6212', accentDark: '#dcbd62', bgLight: '#f9f5e6', bgDark: '#17150d' },
  { name: 'graphite', accentLight: '#4a5560', accentDark: '#b3bec9', bgLight: '#f3f4f6', bgDark: '#131517' },
] as const satisfies readonly ThemePreset[]

export type ThemeName = (typeof THEMES)[number]['name']

export function presetOf(name: string): (typeof THEMES)[number] {
  return THEMES.find((p) => p.name === name) ?? THEMES[0]
}

const COLOR = /^#[0-9a-f]{6}$/

/** Makes sure stored or received colors are what they should be; they end up in styles. */
export function cleanColors(v: unknown): ThemeColors {
  const o = (v && typeof v === 'object' ? v : {}) as Record<string, unknown>
  const color = (k: string) => (typeof o[k] === 'string' && COLOR.test(o[k].toLowerCase()) ? o[k].toLowerCase() : '')
  return { name: THEMES.some((p) => p.name === o.name) ? (o.name as string) : '', accent: color('accent'), bgLight: color('bgLight'), bgDark: color('bgDark') }
}

export function isDefault(c: ThemeColors): boolean {
  return presetOf(c.name) === THEMES[0] && !c.accent && !c.bgLight && !c.bgDark
}

type Rgb = [number, number, number]
const rgb = (hex: string): Rgb => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)) as Rgb
const hex = (c: Rgb) => '#' + c.map((v) => Math.round(v).toString(16).padStart(2, '0')).join('')

/** a with the share t of b. */
export function mix(a: string, b: string, t: number): string {
  const x = rgb(a), y = rgb(b)
  return hex([0, 1, 2].map((i) => x[i] + (y[i] - x[i]) * t) as Rgb)
}

function luminance(c: string): number {
  const [r, g, b] = rgb(c).map((v) => {
    const s = v / 255
    return s <= 0.04045 ? s / 12.92 : ((s + 0.055) / 1.055) ** 2.4
  })
  return 0.2126 * r + 0.7152 * g + 0.0722 * b
}

/** WCAG contrast ratio, 1 to 21. */
export function contrast(a: string, b: string): number {
  const x = luminance(a), y = luminance(b)
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}

/** Moves a color toward `to` until it can be read on every one of the backgrounds. */
function readable(c: string, on: string[], min: number, to: string): string {
  for (let t = 0; t < 1; t += 0.05) {
    const x = mix(c, to, t)
    if (on.every((b) => contrast(x, b) >= min)) return x
  }
  return to
}

export interface Palette {
  dark: boolean
  bg: string
  surface: string
  surface2: string
  text: string
  muted: string
  border: string
  accent: string
  accentText: string
  accentSoft: string
  danger: string
}

/** The whole palette from a page background and an accent. */
export function derive(bg: string, accent: string): Palette {
  // Whether the page is dark depends on its color, not on the mode it was picked for.
  const dark = contrast(bg, '#ffffff') > contrast(bg, '#000000')
  const ink = dark ? '#ffffff' : '#000000'
  // On a medium dark page panels get darker, on a nearly black one lighter.
  const deep = luminance(bg) < 0.03
  const surface = dark ? (deep ? mix(bg, '#ffffff', 0.04) : mix(bg, '#000000', 0.18)) : mix(bg, '#ffffff', 0.8)
  const surface2 = dark ? (deep ? mix(bg, '#ffffff', 0.085) : mix(bg, '#000000', 0.3)) : mix(bg, '#ffffff', 0.4)
  const pages = [bg, surface, surface2]
  const text = readable(mix(bg, ink, 0.88), pages, 7, ink)
  const muted = readable(mix(bg, ink, 0.58), pages, 4.5, ink)
  const acc = readable(accent, pages, 4.5, ink)
  // The tint behind something selected gets weaker until text can be read on it.
  let soft = mix(surface, acc, 0.16)
  for (let t = 0.14; t > 0 && contrast(text, soft) < 4.5; t -= 0.02) soft = mix(surface, acc, t)
  return {
    dark,
    bg,
    surface,
    surface2,
    text,
    muted,
    border: mix(bg, ink, dark ? 0.15 : 0.12),
    accent: acc,
    accentText: contrast(acc, '#ffffff') >= contrast(acc, '#0e1213') ? '#ffffff' : '#0e1213',
    accentSoft: soft,
    danger: readable(dark ? '#e0715f' : '#b3402f', pages, 4.5, ink),
  }
}

/** What the chosen colors look like in light or dark mode. */
export function paletteFor(c: ThemeColors, dark: boolean): Palette {
  const p = presetOf(c.name)
  return derive((dark ? c.bgDark : c.bgLight) || (dark ? p.bgDark : p.bgLight), c.accent || (dark ? p.accentDark : p.accentLight))
}

/** Colors of the drawing on the sign-in page: always deep, so that light text can sit on it. */
export function artVars(c: ThemeColors, dark: boolean): Record<string, string> {
  const base = c.accent || presetOf(c.name).accentLight
  return {
    '--art': readable(mix(base, '#000000', dark ? 0.62 : 0.26), ['#f6f4f0'], 6, '#000000'),
    '--art-mist': mix(base, '#ffffff', 0.62),
    '--art-photo': base,
  }
}

/** CSS variables of a palette (styles/app.css has the default ones). */
export function cssVars(p: Palette): Record<string, string> {
  return {
    '--bg': p.bg,
    '--surface': p.surface,
    '--surface-2': p.surface2,
    '--text': p.text,
    '--muted': p.muted,
    '--border': p.border,
    '--accent': p.accent,
    '--accent-text': p.accentText,
    '--accent-soft': p.accentSoft,
    '--danger': p.danger,
    '--shadow': p.dark ? '0 8px 28px rgba(0, 0, 0, 0.5)' : '0 8px 28px rgba(30, 36, 34, 0.14)',
  }
}
