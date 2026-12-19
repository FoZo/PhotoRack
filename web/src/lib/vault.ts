import type { Vault } from '../api/types'

export const MIN_PASSWORD = 10

export type Strength = 0 | 1 | 2 | 3 | 4

/**
 * Rough password strength 0-4 for the strength meter. Length dominates, character variety and
 * obvious weaknesses (repeats, sequences, single class) reduce it. Not a security gate: the only
 * hard rule is the server-enforced minimum length.
 */
export function passwordStrength(pw: string): Strength {
  if (pw.length === 0) return 0
  if (pw.length < MIN_PASSWORD) return pw.length < 6 ? 0 : 1
  const classes = [/[a-z]/, /[A-Z]/, /\d/, /[^A-Za-z0-9]/].filter((r) => r.test(pw)).length
  const distinct = new Set(pw).size
  let score = 1
  if (pw.length >= 12) score++
  if (pw.length >= 16 || classes >= 3) score++
  if (pw.length >= 20 && classes >= 2) score++
  if (distinct <= Math.max(3, Math.floor(pw.length / 4))) score = Math.min(score, 1)
  if (classes === 1 && pw.length < 16) score = Math.min(score, 2)
  return Math.max(1, Math.min(4, score)) as Strength
}

export function passwordOk(pw: string): boolean {
  return pw.length >= MIN_PASSWORD
}

/** Groups a recovery key as XXXXXXX-XXXXXXX-... (8 groups of 7 base32 characters); accepts any separators/case from user input. */
export function formatRecoveryKey(raw: string): string {
  const clean = raw.toUpperCase().replace(/[^A-Z2-7]/g, '')
  return clean.match(/.{1,7}/g)?.join('-') ?? ''
}

/** Normalises user input to what the server expects (grouped with dashes, upper case). */
export function normalizeRecoveryKey(raw: string): string {
  return formatRecoveryKey(raw)
}

/** A complete key has 56 base32 characters (8 groups of 7: 32 key bytes plus a 3 byte checksum). */
export function recoveryKeyComplete(raw: string): boolean {
  return raw.toUpperCase().replace(/[^A-Z2-7]/g, '').length >= 56
}

export type VaultPhase = 'locked' | 'unlocked' | 'busy' | 'failed'

/** State machine view of a vault: a job that is running makes it read-only ("busy"). */
export function vaultPhase(v: Vault): VaultPhase {
  if (v.locked) return 'locked'
  if (v.job) return v.job.error ? 'failed' : 'busy'
  return 'unlocked'
}

export function vaultWritable(v: Vault): boolean {
  return vaultPhase(v) === 'unlocked'
}

/** Milliseconds left before auto-lock given the last activity time. Never negative. */
export function idleRemaining(lastActivity: number, minutes: number, now: number): number {
  return Math.max(0, lastActivity + minutes * 60_000 - now)
}

/** m:ss countdown text. */
export function formatCountdown(ms: number): string {
  const total = Math.ceil(ms / 1000)
  const m = Math.floor(total / 60)
  const s = total % 60
  return `${m}:${String(s).padStart(2, '0')}`
}

/** Absolute server limit: a vault always locks 2 h after unlocking. */
export const ABSOLUTE_LOCK_MS = 2 * 3_600_000

/** Remaining time before auto-lock considering both the idle and the absolute limit. */
export function lockRemaining(unlockedAt: number, lastActivity: number, minutes: number, now: number): number {
  return Math.min(idleRemaining(lastActivity, minutes, now), Math.max(0, unlockedAt + ABSOLUTE_LOCK_MS - now))
}

/** The unlocked vaults set to lock on leaving (autoLockMinutes 0) that a move from one page
 * (pathname) to another leaves. */
export function leftVaults<V extends { id: number; locked: boolean; autoLockMinutes: number }>(vaults: V[], from: string, to: string): V[] {
  const inside = (p: string, id: number) => p === `/vault/${id}` || p.startsWith(`/vault/${id}/`)
  return vaults.filter((v) => !v.locked && v.autoLockMinutes === 0 && inside(from, v.id) && !inside(to, v.id))
}

/** Relative path inside a vault from a virtual path of the vault root; '/' for the root. */
export function vaultRelative(vaultPath: string, p: string): string {
  if (p === vaultPath) return '/'
  return p.startsWith(`${vaultPath}/`) ? p.slice(vaultPath.length) : p
}

/** Joins a vault-relative folder and a name. */
export function vjoin(dir: string, name: string): string {
  return dir === '/' || dir === '' ? `/${name}` : `${dir}/${name}`
}

export function vparent(p: string): string {
  const i = p.lastIndexOf('/')
  return i <= 0 ? '/' : p.slice(0, i)
}

/** Whether a virtual path lies inside the (locked or unlocked) vault root path. */
export function insideVault(vaults: Pick<Vault, 'path' | 'id'>[], p: string): Pick<Vault, 'path' | 'id'> | undefined {
  return vaults.find((v) => p === v.path || p.startsWith(`${v.path}/`))
}

/** Virtual path for a path the vault API returned (relative to the vault root, or already virtual). */
export function vaultVirtual(vaultPath: string, p: string): string {
  if (p === vaultPath || p.startsWith(`${vaultPath}/`)) return p
  return p === '/' || p === '' ? vaultPath : `${vaultPath}${p.startsWith('/') ? '' : '/'}${p}`
}
