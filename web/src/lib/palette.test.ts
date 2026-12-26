import { describe, expect, it } from 'vitest'
import { THEMES, cleanColors, contrast, derive, isDefault, mix, NO_COLORS, paletteFor } from './palette'

describe('palette', () => {
  it('knows contrast and mixing', () => {
    expect(contrast('#ffffff', '#000000')).toBeCloseTo(21, 1)
    expect(contrast('#777777', '#777777')).toBe(1)
    expect(mix('#000000', '#ffffff', 0.5)).toBe('#808080')
  })

  it('stays readable for any background and accent', () => {
    const steps = ['00', '40', '6f', '77', '80', 'b0', 'ff']
    for (const r of steps) for (const g of steps) for (const b of steps) {
      for (const accent of ['#3f6e66', '#ffff00', '#000000', '#ffffff', '#ff0000']) {
        const p = derive(`#${r}${g}${b}`, accent)
        for (const on of [p.bg, p.surface, p.surface2]) {
          for (const [what, c] of Object.entries({ text: p.text, muted: p.muted, accent: p.accent, danger: p.danger })) {
            expect(contrast(c, on), `${what} ${c} on ${on}, page #${r}${g}${b}, accent ${accent}`).toBeGreaterThanOrEqual(4.5)
          }
        }
        expect(contrast(p.accentText, p.accent)).toBeGreaterThanOrEqual(4.5)
        expect(contrast(p.text, p.accentSoft), `selected, page #${r}${g}${b}, accent ${accent}`).toBeGreaterThanOrEqual(4.5)
      }
    }
  })

  it('a theme keeps its own colors, light in light mode and dark in dark mode', () => {
    for (const t of THEMES) {
      const light = paletteFor({ ...NO_COLORS, name: t.name }, false)
      const dark = paletteFor({ ...NO_COLORS, name: t.name }, true)
      expect([light.dark, light.bg, light.accent]).toEqual([false, t.bgLight, t.accentLight])
      expect([dark.dark, dark.bg, dark.accent]).toEqual([true, t.bgDark, t.accentDark])
    }
  })

  it('own colors win over the theme, and a dark one makes the page dark', () => {
    const p = paletteFor({ name: 'ocean', accent: '#ffcc00', bgLight: '#101010', bgDark: '' }, false)
    expect([p.dark, p.bg, p.accent]).toEqual([true, '#101010', '#ffcc00'])
  })

  it('drops anything that is not a known theme or a color', () => {
    expect(cleanColors(null)).toEqual(NO_COLORS)
    expect(cleanColors({ name: 'x', accent: 'red', bgLight: '#FFF000', bgDark: '#000;' })).toEqual({ ...NO_COLORS, bgLight: '#fff000' })
    expect(isDefault(cleanColors({ name: 'green' }))).toBe(true)
    expect(isDefault(cleanColors({ name: 'rose' }))).toBe(false)
  })
})
