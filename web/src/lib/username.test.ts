import { describe, expect, it } from 'vitest'
import { USERNAME_PATTERN, usernameFrom } from './username'

const valid = (u: string) => new RegExp(`^(?:${USERNAME_PATTERN})$`, 'v').test(u) && !u.endsWith('.')

describe('usernameFrom', () => {
  it('lowercases and joins words with a dot', () => {
    expect(usernameFrom('Joro')).toBe('joro')
    expect(usernameFrom('  Anna   Maria ')).toBe('anna.maria')
  })
  it('transliterates Bulgarian', () => {
    expect(usernameFrom('Георги Василев')).toBe('georgi.vasilev')
    expect(usernameFrom('Щерю Цонев')).toBe('shteryu.tsonev')
    expect(usernameFrom('Ъгъл Жоро Юлия')).toBe('agal.zhoro.yuliya')
  })
  it('drops accents and other characters', () => {
    expect(usernameFrom('José Müller')).toBe('jose.muller')
    expect(usernameFrom("O'Brien & Co.")).toBe('obrien.co')
    expect(usernameFrom('a -- b')).toBe('a.b')
  })
  it('returns nothing usable as empty', () => {
    expect(usernameFrom('')).toBe('')
    expect(usernameFrom('Я')).toBe('ya')
    expect(usernameFrom('!')).toBe('')
    expect(usernameFrom('🙂')).toBe('')
  })
  it('always gives a valid username', () => {
    for (const n of ['Георги Василев', '...ivan...', '-x-', 'Ana ' + 'ж'.repeat(40), '_a', 'Мария-Елена Петрова-Иванова']) {
      const u = usernameFrom(n)
      expect(u === '' || valid(u), `${n} -> ${u}`).toBe(true)
      expect(u.length).toBeLessThanOrEqual(32)
    }
  })
})
