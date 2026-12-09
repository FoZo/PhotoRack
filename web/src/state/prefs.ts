import { useCallback, useState } from 'react'

/** localStorage backed state (JSON). */
export function useStored<T>(key: string, initial: T): [T, (v: T) => void] {
  const [v, setV] = useState<T>(() => {
    try {
      const raw = localStorage.getItem(`photorack_${key}`)
      return raw === null ? initial : (JSON.parse(raw) as T)
    } catch {
      return initial
    }
  })
  const set = useCallback(
    (n: T) => {
      localStorage.setItem(`photorack_${key}`, JSON.stringify(n))
      setV(n)
    },
    [key],
  )
  return [v, set]
}
