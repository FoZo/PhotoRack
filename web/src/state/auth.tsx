import { useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../api/api'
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
