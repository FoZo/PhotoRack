import { describe, expect, it } from 'vitest'
import { migrateLegacyStorage, type KeyValueStore } from './migrateStorage'

function fakeStore(init: Record<string, string>): KeyValueStore & { data: Map<string, string> } {
  const data = new Map(Object.entries(init))
  return {
    data,
    get length() {
      return data.size
    },
    key: (i) => [...data.keys()][i] ?? null,
    getItem: (k) => data.get(k) ?? null,
    setItem: (k, v) => void data.set(k, v),
    removeItem: (k) => void data.delete(k),
  }
}

describe('migrateLegacyStorage', () => {
  it('copies pf_* keys to photorack_* and removes the old ones', () => {
    const s = fakeStore({ pf_theme: 'dark', pf_nav_compact_7: '1', other: 'x' })
    expect(migrateLegacyStorage(s)).toBe(2)
    expect(s.getItem('photorack_theme')).toBe('dark')
    expect(s.getItem('photorack_nav_compact_7')).toBe('1')
    expect(s.getItem('pf_theme')).toBeNull()
    expect(s.getItem('other')).toBe('x')
  })
  it('does not overwrite existing new values and is idempotent', () => {
    const s = fakeStore({ pf_lang: 'bg', photorack_lang: 'en' })
    migrateLegacyStorage(s)
    expect(s.getItem('photorack_lang')).toBe('en')
    expect(migrateLegacyStorage(s)).toBe(0)
  })
})
