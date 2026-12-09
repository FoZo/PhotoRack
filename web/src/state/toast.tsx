import { tGlobal } from '../i18n'
import { createContext, useCallback, useContext, useMemo, useRef, useState, type ReactNode } from 'react'

interface ToastItem {
  id: number
  kind: 'success' | 'error' | 'info'
  text: string
  action?: ToastAction
  /** Per-item failure lines, shown folded under the message. */
  details?: string[]
}

export interface ToastAction {
  label: string
  onClick: () => void
}

interface ToastApi {
  success: (text: string, action?: ToastAction) => void
  error: (text: string, details?: string[]) => void
  info: (text: string) => void
}

const Ctx = createContext<ToastApi | null>(null)

export function ToastProvider({ children }: { children: ReactNode }) {
  const [items, setItems] = useState<ToastItem[]>([])
  const seq = useRef(0)
  const push = useCallback((kind: ToastItem['kind'], text: string, action?: ToastAction, details?: string[]) => {
    const id = ++seq.current
    setItems((x) => [...x.slice(-3), { id, kind, text, action, details }])
    setTimeout(() => setItems((x) => x.filter((i) => i.id !== id)), action ? 9000 : details?.length ? 20000 : kind === 'error' ? 7000 : 3500)
  }, [])
  const api = useMemo<ToastApi>(
    () => ({ success: (t, a) => push('success', t, a), error: (t, d) => push('error', t, undefined, d), info: (t) => push('info', t) }),
    [push],
  )
  return (
    <Ctx.Provider value={api}>
      {children}
      <div className="toasts" role="status" aria-live="polite">
        {items.map((i) => (
          <div key={i.id} className={`toast ${i.kind}`}>
            <span>
              {i.text}
              {i.details && i.details.length > 0 && (
                <details className="toast-details">
                  <summary>{tGlobal('dnd.details')}</summary>
                  <ul>
                    {i.details.slice(0, 20).map((d, n) => (
                      <li key={n}>{d}</li>
                    ))}
                    {i.details.length > 20 && <li>...</li>}
                  </ul>
                </details>
              )}
            </span>
            {i.action && (
              <button
                className="toast-action"
                onClick={() => {
                  setItems((x) => x.filter((y) => y.id !== i.id))
                  i.action?.onClick()
                }}
              >
                {i.action.label}
              </button>
            )}
          </div>
        ))}
      </div>
    </Ctx.Provider>
  )
}

export function useToast(): ToastApi {
  const v = useContext(Ctx)
  if (!v) throw new Error('ToastProvider missing')
  return v
}
