import { useQuery } from '@tanstack/react-query'
import { api } from '../api/api'

/** Server meta info (public, cached for the whole session). */
export function useMetaInfo() {
  return useQuery({ queryKey: ['meta-info'], queryFn: api.info, staleTime: Infinity, retry: 1 })
}

/** Optional server features; unknown while loading counts as disabled. */
export function useFeatures(): { faces: boolean; rawEditor: boolean } {
  const info = useMetaInfo()
  return { faces: Boolean(info.data?.features?.faces), rawEditor: Boolean(info.data?.features?.rawEditor) }
}
