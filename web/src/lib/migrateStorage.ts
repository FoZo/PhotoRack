/** Minimal Storage surface used by the migration (lets tests pass a fake). */
export interface KeyValueStore {
  readonly length: number
  key(i: number): string | null
  getItem(k: string): string | null
  setItem(k: string, v: string): void
  removeItem(k: string): void
}

const OLD_PREFIX = 'pf_'
const NEW_PREFIX = 'photorack_'

/**
 * One-time migration of localStorage keys written before the rename (pf_*) to photorack_*.
 * Existing new values win; old keys are removed after copying. Safe to call on every start.
 * Returns the number of migrated keys.
 */
export function migrateLegacyStorage(store: KeyValueStore = localStorage): number {
  try {
    const old: string[] = []
    for (let i = 0; i < store.length; i++) {
      const k = store.key(i)
      if (k && k.startsWith(OLD_PREFIX)) old.push(k)
    }
    for (const k of old) {
      const nk = NEW_PREFIX + k.slice(OLD_PREFIX.length)
      const v = store.getItem(k)
      if (v !== null && store.getItem(nk) === null) store.setItem(nk, v)
      store.removeItem(k)
    }
    return old.length
  } catch {
    return 0 // storage disabled or full: nothing to migrate
  }
}
