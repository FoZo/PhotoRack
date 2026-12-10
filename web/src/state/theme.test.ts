import { describe, expect, it } from 'vitest'
import { nextToggleMode, parseMode, resolveAppearance } from './theme'

describe('theme', () => {
  it('parses stored values and falls back to system', () => {
    expect(parseMode('dark')).toBe('dark')
    expect(parseMode('light')).toBe('light')
    expect(parseMode('system')).toBe('system')
    expect(parseMode('bogus')).toBe('system')
    expect(parseMode(null)).toBe('system')
  })

  it('resolves system mode from the OS preference', () => {
    expect(resolveAppearance('system', true)).toBe('dark')
    expect(resolveAppearance('system', false)).toBe('light')
    expect(resolveAppearance('light', true)).toBe('light')
    expect(resolveAppearance('dark', false)).toBe('dark')
  })

  it('every toggle visibly flips the appearance', () => {
    for (const systemDark of [true, false]) {
      let mode = parseMode(null)
      for (let i = 0; i < 4; i++) {
        const before = resolveAppearance(mode, systemDark)
        mode = nextToggleMode(mode, systemDark)
        expect(resolveAppearance(mode, systemDark)).not.toBe(before)
      }
    }
  })

  it('returns to system mode when the choice matches the OS', () => {
    expect(nextToggleMode('system', true)).toBe('light')
    expect(nextToggleMode('light', true)).toBe('system')
    expect(nextToggleMode('system', false)).toBe('dark')
    expect(nextToggleMode('dark', false)).toBe('system')
  })
})
