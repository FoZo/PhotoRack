// Unlocking a vault with its own PIN or pattern in this browser.
//
// The server keeps the vault key wrapped under a random device key AND the PIN together and
// counts wrong PINs (5, then this unlock is removed). The device key is kept in this browser's
// storage: the PIN alone is useless without it, and it alone is useless without the PIN.

export type PinKind = 'pin' | 'pattern'

export interface PinCreds {
  deviceId: string
  deviceKey: string
  kind: PinKind
}

export const MIN_PIN_DIGITS = 4
export const MIN_PATTERN_DOTS = 4

export const validPin = (p: string) => /^\d{4,16}$/.test(p)
export const validPattern = (dots: number[]) =>
  dots.length >= MIN_PATTERN_DOTS && new Set(dots).size === dots.length && dots.every((d) => Number.isInteger(d) && d >= 0 && d <= 8)

/** The secret sent for a pattern: its dots (0..8, row by row) after a "P" (as in the app). */
export const patternSecret = (dots: number[]) => `P${dots.join('')}`

const slot = (userId: number, vaultId: number) => `photorack.vaultPin.${userId}.${vaultId}`

export function loadPin(userId: number, vaultId: number, store: Storage = localStorage): PinCreds | null {
  try {
    const raw = store.getItem(slot(userId, vaultId))
    if (!raw) return null
    const j = JSON.parse(raw) as Partial<PinCreds>
    if (typeof j.deviceId !== 'string' || typeof j.deviceKey !== 'string') return null
    return { deviceId: j.deviceId, deviceKey: j.deviceKey, kind: j.kind === 'pattern' ? 'pattern' : 'pin' }
  } catch {
    return null
  }
}

export function savePin(userId: number, vaultId: number, c: PinCreds, store: Storage = localStorage) {
  store.setItem(slot(userId, vaultId), JSON.stringify(c))
}

export function forgetPin(userId: number, vaultId: number, store: Storage = localStorage) {
  store.removeItem(slot(userId, vaultId))
}

/** The point (0..8) under a position in a square pad of the given size, or null between dots. */
export function dotAt(x: number, y: number, size: number, radius = size / 9): number | null {
  const step = size / 3
  for (let i = 0; i < 9; i++) {
    const cx = step * (i % 3) + step / 2
    const cy = step * Math.floor(i / 3) + step / 2
    if (Math.hypot(x - cx, y - cy) <= radius) return i
  }
  return null
}

/** Adds a dot to a pattern; a dot passed over in a straight line between two others joins too. */
export function addDot(dots: number[], i: number): number[] {
  if (dots.includes(i)) return dots
  const out = [...dots]
  const a = out[out.length - 1]
  if (a !== undefined) {
    const ra = Math.floor(a / 3), ca = a % 3, ri = Math.floor(i / 3), ci = i % 3
    if ((ra + ri) % 2 === 0 && (ca + ci) % 2 === 0) {
      const mid = ((ra + ri) / 2) * 3 + (ca + ci) / 2
      if (!out.includes(mid)) out.push(mid)
    }
  }
  out.push(i)
  return out
}
