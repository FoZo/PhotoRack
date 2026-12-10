import { useQuery } from '@tanstack/react-query'
import { api } from '../api/api'
import { checkLatestRelease, isNewer, type CheckResult, type ReleaseInfo } from '../lib/release'
import { useMe } from './auth'
import { useMetaInfo } from './features'

export interface UpdateState {
  /** The admin switched the check on (default). */
  enabled: boolean
  loading: boolean
  current: string
  latest: ReleaseInfo | null
  available: boolean
  result: CheckResult | undefined
  recheck: () => Promise<void>
}

/**
 * Update detection for administrators only: the browser asks GitHub for the newest release (see
 * lib/release.ts). Everyone else gets an inert state and no request is made.
 */
export function useUpdateState(): UpdateState {
  const isAdmin = !!useMe().data?.user.isAdmin
  const info = useMetaInfo()
  const settings = useQuery({ queryKey: ['admin', 'settings'], queryFn: api.adminSettings, enabled: isAdmin, staleTime: 5 * 60 * 1000 })
  const enabled = isAdmin && settings.data?.checkUpdates === true
  const rel = useQuery({ queryKey: ['release-check'], queryFn: () => checkLatestRelease(), enabled, staleTime: 60 * 60 * 1000, retry: false })
  const current = info.data?.version ?? ''
  const latest = rel.data?.release ?? null
  return {
    enabled,
    loading: enabled && rel.isLoading,
    current,
    latest,
    available: enabled && !!latest && !!current && isNewer(latest.version, current),
    result: rel.data,
    recheck: async () => {
      await checkLatestRelease({ force: true })
      await rel.refetch()
    },
  }
}

/** Storage health for the red banner (administrators only). */
export function useStorageAlert() {
  const isAdmin = !!useMe().data?.user.isAdmin
  return useQuery({ queryKey: ['admin', 'storage'], queryFn: api.adminStorage, enabled: isAdmin, refetchInterval: 60_000, retry: false })
}
