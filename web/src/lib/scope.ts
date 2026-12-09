/** Listing scopes. "library" (every user's space) is only available to effective full-access users. */
export type Scope = 'all' | 'personal' | 'shared' | 'library'

export function scopeOptions(fullAccessActive: boolean): Scope[] {
  return fullAccessActive ? ['all', 'personal', 'shared', 'library'] : ['all', 'personal', 'shared']
}

/** Validates a stored/URL scope; anything unknown or no longer permitted falls back to "all". */
export function resolveScope(value: unknown, fullAccessActive: boolean): Scope {
  return typeof value === 'string' && (scopeOptions(fullAccessActive) as string[]).includes(value) ? (value as Scope) : 'all'
}
