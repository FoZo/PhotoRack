import { describe, expect, it } from 'vitest'
import { describeClient, parseClient, relativeTime } from './ua'
import { resolveScope, scopeOptions } from './scope'
import { formatCountdown, formatRecoveryKey, idleRemaining, insideVault, leftVaults, lockRemaining, passwordOk, passwordStrength, recoveryKeyComplete, vaultPhase, vaultRelative, vaultVirtual, vaultWritable, vjoin, vparent } from './vault'
import type { Vault } from '../api/types'

const tr = {
  app: (d: string) => `PhotoRack app on ${d}`,
  appNoDevice: 'PhotoRack app',
  api: 'API client',
  browserOn: (b: string, o: string) => `${b} on ${o}`,
  browser: (b: string) => b,
}

describe('parseClient', () => {
  const chromeLinux = 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36'
  it('names Chrome on Linux', () => expect(describeClient(parseClient('web', chromeLinux), tr)).toBe('Chrome on Linux'))
  it('names Firefox on Windows', () =>
    expect(describeClient(parseClient('web', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:128.0) Gecko/20100101 Firefox/128.0'), tr)).toBe('Firefox on Windows'))
  it('names Safari on iPhone', () =>
    expect(describeClient(parseClient('web', 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'), tr)).toBe('Safari on iPhone'))
  it('prefers Edge over Chrome', () =>
    expect(parseClient('web', chromeLinux + ' Edg/126.0.0.0').browser).toBe('Edge'))
  it('names the mobile app with the device', () => expect(describeClient(parseClient('mobile', 'Dart/3.4 (dart:io)', 'Pixel 8'), tr)).toBe('PhotoRack app on Pixel 8'))
  it('treats curl and empty agents as API clients', () => {
    expect(describeClient(parseClient('web', 'curl/8.5.0'), tr)).toBe('API client')
    expect(parseClient('web', '').kind).toBe('api')
  })
})

describe('relativeTime', () => {
  const now = Date.parse('2026-01-10T12:00:00Z')
  it('says now for recent', () => expect(relativeTime('2026-01-10T11:59:50Z', now, 'en')).toMatch(/now|0 seconds/))
  it('uses minutes and days', () => {
    expect(relativeTime('2026-01-10T11:55:00Z', now, 'en')).toBe('5 minutes ago')
    expect(relativeTime('2026-01-08T12:00:00Z', now, 'en')).toBe('2 days ago')
  })
})

describe('scope availability', () => {
  it('offers library only to full-access users', () => {
    expect(scopeOptions(false)).not.toContain('library')
    expect(scopeOptions(true)).toContain('library')
  })
  it('falls back to all when access is lost or value is unknown', () => {
    expect(resolveScope('library', true)).toBe('library')
    expect(resolveScope('library', false)).toBe('all')
    expect(resolveScope('bogus', true)).toBe('all')
    expect(resolveScope(null, true)).toBe('all')
    expect(resolveScope('shared', false)).toBe('shared')
  })
})

describe('password strength', () => {
  it('rejects short passwords', () => {
    expect(passwordOk('123456789')).toBe(false)
    expect(passwordOk('1234567890')).toBe(true)
    expect(passwordStrength('')).toBe(0)
    expect(passwordStrength('abc')).toBe(0)
    expect(passwordStrength('abcdefgh')).toBe(1)
  })
  it('grows with length and variety', () => {
    expect(passwordStrength('aaaaaaaaaa')).toBe(1)
    expect(passwordStrength('abcdefghijkl')).toBeLessThan(passwordStrength('Abcdef-ghijkl9xyz'))
    expect(passwordStrength('correct Horse battery staple 42!')).toBe(4)
  })
})

describe('recovery key', () => {
  it('formats into groups of four', () => {
    expect(formatRecoveryKey('abcd2345efgh6723')).toBe('ABCD234-5EFGH67-23')
    expect(formatRecoveryKey('abcd 2345-efgh')).toBe('ABCD234-5EFGH')
    expect(formatRecoveryKey('')).toBe('')
  })
  it('detects complete keys', () => {
    const key = '3IQGHRA-EUU4EGL-ZYCIB3O-CUMSBFZ-ZNEJ7C5-53KCZHC-E6NWAY7-YYPQB5T'
    expect(recoveryKeyComplete(key)).toBe(true)
    expect(recoveryKeyComplete('ABCD-EFGH')).toBe(false)
  })
})

const base: Vault = { id: 1, path: '/personal/P', name: 'P', locked: false, autoLockMinutes: 5, createdAt: '', itemCount: 1, job: null }
describe('vault state machine', () => {
  it('derives the phase', () => {
    expect(vaultPhase({ ...base, locked: true })).toBe('locked')
    expect(vaultPhase(base)).toBe('unlocked')
    expect(vaultPhase({ ...base, job: { type: 'encrypt', progress: 0.1, error: null } })).toBe('busy')
    expect(vaultPhase({ ...base, job: { type: 'encrypt', progress: 0.1, error: 'x' } })).toBe('failed')
  })
  it('is writable only when unlocked and idle', () => {
    expect(vaultWritable(base)).toBe(true)
    expect(vaultWritable({ ...base, job: { type: 'decrypt', progress: 0, error: null } })).toBe(false)
    expect(vaultWritable({ ...base, locked: true })).toBe(false)
  })
})

describe('idle countdown', () => {
  it('counts down and resets with activity', () => {
    const t0 = 1_000_000
    expect(idleRemaining(t0, 5, t0)).toBe(300_000)
    expect(idleRemaining(t0, 5, t0 + 1000)).toBe(299_000)
    expect(idleRemaining(t0 + 60_000, 5, t0 + 61_000)).toBe(299_000)
    expect(idleRemaining(t0, 5, t0 + 999_999)).toBe(0)
  })
  it('formats m:ss', () => {
    expect(formatCountdown(299_000)).toBe('4:59')
    expect(formatCountdown(0)).toBe('0:00')
    expect(formatCountdown(61_500)).toBe('1:02')
  })
  it('honours the absolute 2 h limit', () => {
    const t0 = 0
    expect(lockRemaining(t0, 2 * 3_600_000 - 1000, 60, 2 * 3_600_000 - 500)).toBe(500)
  })
})

describe('vault paths', () => {
  it('maps virtual to relative paths', () => {
    expect(vaultRelative('/personal/P', '/personal/P')).toBe('/')
    expect(vaultRelative('/personal/P', '/personal/P/a/b')).toBe('/a/b')
    expect(vaultVirtual('/personal/P', '/a')).toBe('/personal/P/a')
    expect(vaultVirtual('/personal/P', '/')).toBe('/personal/P')
    expect(vaultVirtual('/personal/P', '/personal/P/a')).toBe('/personal/P/a')
    expect(vjoin('/', 'x')).toBe('/x')
    expect(vjoin('/a', 'x')).toBe('/a/x')
    expect(vparent('/a/b')).toBe('/a')
    expect(vparent('/a')).toBe('/')
  })
  it('finds the enclosing vault', () => {
    expect(insideVault([base], '/personal/P/x')?.id).toBe(1)
    expect(insideVault([base], '/personal/Pq')).toBeUndefined()
  })
})

import { auditLabel, humanizeAction } from './audit'
import { gridGap, resolveCompact } from '../state/layout'
import { countEntries } from './deleteText'
import { folderDragItem, isRealFolder, isVirtualPath } from './dropTargets'
import { ALL_RIGHTS } from './rights'
import type { Folder } from '../api/types'

describe('compact sidebar and density', () => {
  it('stored choice wins, otherwise tablets default to compact', () => {
    expect(resolveCompact('1', false)).toBe(true)
    expect(resolveCompact('0', true)).toBe(false)
    expect(resolveCompact(null, true)).toBe(true)
    expect(resolveCompact(null, false)).toBe(false)
  })
  it('compact density tightens the grid', () => {
    expect(gridGap('compact')).toBeLessThan(gridGap('comfortable'))
  })
})

describe('audit labels', () => {
  it('uses translations and falls back to readable text', () => {
    expect(auditLabel('vault_unlock', (k) => (k === 'audit.vault_unlock' ? 'Unlocked' : k))).toBe('Unlocked')
    expect(auditLabel('vault_weird_thing', (k) => k)).toBe('Vault: weird thing')
    expect(humanizeAction('login_failed')).toBe('Login failed')
  })
})

describe('delete counts and /users paths', () => {
  it('counts folders and files separately', () => {
    expect(countEntries([{ isDir: true }, { isDir: true }, { isDir: false }, { isDir: false }, { isDir: false }])).toEqual({ folders: 2, files: 3 })
  })
  it('treats /users and a user root as non-ordinary folders', () => {
    expect(isVirtualPath('/users')).toBe(true)
    expect(isRealFolder('/users/bob')).toBe(false)
    expect(isRealFolder('/users/bob/Trips')).toBe(true)
  })
  it('never offers vault roots for drag, copy or delete', () => {
    const f: Folder = { path: '/personal/V', name: 'V', itemCount: 0, folderCount: 0, coverId: null, coverThumbVersion: null, modifiedAt: '', permission: 'write', shared: false, rights: ALL_RIGHTS, vault: { id: 1, locked: true } }
    expect(folderDragItem(f, ALL_RIGHTS)).toBeNull()
    expect(folderDragItem({ ...f, vault: null }, ALL_RIGHTS)).not.toBeNull()
  })
})

describe('leftVaults', () => {
  const v = (id: number, autoLockMinutes: number, locked = false) => ({ id, autoLockMinutes, locked })
  const all = [v(1, 0), v(2, 5), v(3, 0, true), v(12, 0)]
  it('returns lock-on-leave vaults that the move leaves', () => {
    expect(leftVaults(all, '/vault/1/Trip', '/folders').map((x) => x.id)).toEqual([1])
    expect(leftVaults(all, '/vault/2', '/folders')).toEqual([])
    expect(leftVaults(all, '/vault/3', '/folders')).toEqual([])
  })
  it('keeps it unlocked while moving inside the vault', () => {
    expect(leftVaults(all, '/vault/1', '/vault/1/Trip')).toEqual([])
    expect(leftVaults(all, '/folders', '/vault/1')).toEqual([])
    expect(leftVaults(all, '/vault/1', '/vault/12').map((x) => x.id)).toEqual([1])
  })
})
