import { useEffect } from 'react'
import { resolveScope, scopeOptions, type Scope } from '../lib/scope'
import { useMe } from './auth'
import { useStored } from './prefs'

/**
 * Persisted listing scope. "library" is only offered while the account has effective full access;
 * if it is lost (2FA turned off, flag removed) the stored value silently falls back to "all".
 */
export function useScope(key: string): [Scope, (s: Scope) => void, Scope[]] {
  const me = useMe()
  const active = !!me.data?.user.fullAccessActive
  const [stored, setStored] = useStored<string>(key, 'all')
  const scope = resolveScope(stored, active)
  useEffect(() => {
    if (me.data && stored !== scope) setStored(scope)
  }, [me.data, stored, scope, setStored])
  return [scope, setStored as (s: Scope) => void, scopeOptions(active)]
}

/** Scope options for a URL driven selector (search). */
export function useScopeOptions(): { options: Scope[]; resolve: (v: unknown) => Scope } {
  const me = useMe()
  const active = !!me.data?.user.fullAccessActive
  return { options: scopeOptions(active), resolve: (v) => resolveScope(v, active) }
}
