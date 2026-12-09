import { useQueryClient } from '@tanstack/react-query'
import { useCallback } from 'react'

/** Invalidates every cached listing (everything except session/format data). */
export function useRefreshAll() {
  const qc = useQueryClient()
  return useCallback(
    () => qc.invalidateQueries({ predicate: (q) => q.queryKey[0] !== 'me' && q.queryKey[0] !== 'formats' && q.queryKey[0] !== 'playback' }),
    [qc],
  )
}
