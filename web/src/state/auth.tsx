import { useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../api/api'
import { ApiError } from '../api/client'
import type { MeResponse } from '../api/types'

export const ME_KEY = ['me']

export function useMe() {
  return useQuery<MeResponse>({
    queryKey: ME_KEY,
    queryFn: api.me,
    retry: false,
    staleTime: 5 * 60_000,
  })
}

const SWITCH_KEY = 'photorack-user-switch'

/** Loads the site again after the signed-in user changed, in the other open tabs too: nothing of the previous user stays. */
export function reopenSite(path: string) {
  try {
    localStorage.setItem(SWITCH_KEY, String(Date.now()))
  } catch {
    /* private mode: only this tab */
  }
  window.location.assign(path)
}

window.addEventListener('storage', (e) => {
  if (e.key === SWITCH_KEY && !window.location.pathname.startsWith('/s/')) window.location.assign('/')
})

/** From another user's account back to the administrator's own. */
export async function endActing() {
  try {
    await api.loginAsEnd()
  } catch (e) {
    // 409: already back (another tab); 401: the own session is over, the sign-in page follows
    if (!(e instanceof ApiError && (e.status === 401 || e.status === 409))) throw e
  }
  reopenSite('/admin')
}

export function useSettingsUpdate() {
  const qc = useQueryClient()
  return async (patch: Parameters<typeof api.saveSettings>[0]) => {
    const s = await api.saveSettings(patch)
    qc.setQueryData<MeResponse>(ME_KEY, (old) => (old ? { ...old, settings: s } : old))
    // visibility filter changes affect every list
    await qc.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' })
    return s
  }
}

export function useFormats() {
  return useQuery({ queryKey: ['formats'], queryFn: api.formats, staleTime: Infinity, retry: 1 })
}
