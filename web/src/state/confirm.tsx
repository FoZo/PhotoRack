import { createContext, useCallback, useContext, useMemo, useRef, useState, type ReactNode } from 'react'
import type { ConflictPolicy } from '../api/types'
import { Dialog } from '../components/Dialog'
import { useI18n } from '../i18n'

interface ConfirmOpts {
  title: string
  message?: string
  confirmLabel?: string
  danger?: boolean
}

interface PromptOpts {
  title: string
  label: string
  initial?: string
  /** Mask the input (passwords). The value is not trimmed. */
  secret?: boolean
  confirmLabel?: string
  validate?: (v: string) => string | null
}

export interface ConflictOpts {
  mode: 'move' | 'copy'
  /** Names that already exist at the destination. */
  names: string[]
  destination: string
  /** Overwriting needs the `edit` right on the destination. */
  canOverwrite: boolean
}

interface Api {
  confirm: (o: ConfirmOpts) => Promise<boolean>
  prompt: (o: PromptOpts) => Promise<string | null>
  /** Asks once how to resolve name collisions of a batch; null = cancelled. */
  conflict: (o: ConflictOpts) => Promise<ConflictPolicy | null>
}

const Ctx = createContext<Api | null>(null)

type State =
  | { kind: 'confirm'; opts: ConfirmOpts; resolve: (v: boolean) => void }
  | { kind: 'prompt'; opts: PromptOpts; resolve: (v: string | null) => void }
  | { kind: 'conflict'; opts: ConflictOpts; resolve: (v: ConflictPolicy | null) => void }
  | null

export function DialogProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<State>(null)
  const { t, tn } = useI18n()
  const [value, setValue] = useState('')
  const [err, setErr] = useState<string | null>(null)
  const stateRef = useRef<State>(null)
  stateRef.current = state

  const confirm = useCallback(
    (opts: ConfirmOpts) => new Promise<boolean>((resolve) => setState({ kind: 'confirm', opts, resolve })),
    [],
  )
  const prompt = useCallback(
    (opts: PromptOpts) =>
      new Promise<string | null>((resolve) => {
        setValue(opts.initial ?? '')
        setErr(null)
        setState({ kind: 'prompt', opts, resolve })
      }),
    [],
  )
  const [policy, setPolicy] = useState<ConflictPolicy>('rename')
  const conflict = useCallback(
    (opts: ConflictOpts) =>
      new Promise<ConflictPolicy | null>((resolve) => {
        setPolicy('rename')
        setState({ kind: 'conflict', opts, resolve })
      }),
    [],
  )
  const api = useMemo(() => ({ confirm, prompt, conflict }), [confirm, prompt, conflict])
  const finishConflict = (v: ConflictPolicy | null) => {
    if (state?.kind === 'conflict') state.resolve(v)
    setState(null)
  }

  const finishConfirm = (v: boolean) => {
    if (state?.kind === 'confirm') state.resolve(v)
    setState(null)
  }
  const finishPrompt = (submit: boolean) => {
    if (state?.kind !== 'prompt') return
    if (!submit) {
      state.resolve(null)
      setState(null)
      setValue('')
      return
    }
    const trimmed = state.opts.secret ? value : value.trim()
    const problem = state.opts.validate ? state.opts.validate(trimmed) : trimmed ? null : t('common.error')
    if (problem) {
      setErr(problem)
      return
    }
    state.resolve(trimmed)
    setState(null)
    setValue('')
  }

  return (
    <Ctx.Provider value={api}>
      {children}
      <Dialog
        open={state?.kind === 'confirm'}
        onClose={() => finishConfirm(false)}
        title={state?.kind === 'confirm' ? state.opts.title : ''}
        footer={
          state?.kind === 'confirm' && (
            <>
              <button className="btn" onClick={() => finishConfirm(false)}>
                {t('common.cancel')}
              </button>
              <button className={`btn ${state.opts.danger ? 'danger' : 'primary'}`} onClick={() => finishConfirm(true)} autoFocus>
                {state.opts.confirmLabel ?? t('common.confirm')}
              </button>
            </>
          )
        }
      >
        {state?.kind === 'confirm' && state.opts.message && <p>{state.opts.message}</p>}
      </Dialog>
      <Dialog
        open={state?.kind === 'conflict'}
        onClose={() => finishConflict(null)}
        title={t('dnd.conflictTitle')}
        footer={
          <>
            <button className="btn" onClick={() => finishConflict(null)}>
              {t('common.cancel')}
            </button>
            <button className="btn primary" onClick={() => finishConflict(policy)}>
              {t('common.continue')}
            </button>
          </>
        }
      >
        {state?.kind === 'conflict' && (
          <div className="stack">
            <p>{tn('dnd.conflictMsg', state.opts.names.length, { dest: state.opts.destination })}</p>
            <ul className="small-text conflict-names">
              {state.opts.names.slice(0, 6).map((n) => (
                <li key={n}>{n}</li>
              ))}
              {state.opts.names.length > 6 && <li>...</li>}
            </ul>
            <fieldset className="conflict-choices">
              <label>
                <input type="radio" name="conflict" checked={policy === 'rename'} onChange={() => setPolicy('rename')} /> {t('dnd.conflictRename')}
              </label>
              <label>
                <input type="radio" name="conflict" checked={policy === 'skip'} onChange={() => setPolicy('skip')} /> {t('dnd.conflictSkip')}
              </label>
              <label className={state.opts.canOverwrite ? '' : 'disabled'} title={state.opts.canOverwrite ? undefined : t('dnd.conflictNoEdit')}>
                <input type="radio" name="conflict" disabled={!state.opts.canOverwrite} checked={policy === 'overwrite'} onChange={() => setPolicy('overwrite')} /> {t('dnd.conflictOverwrite')}
              </label>
            </fieldset>
            {!state.opts.canOverwrite && <p className="muted small-text">{t('dnd.conflictNoEdit')}</p>}
          </div>
        )}
      </Dialog>
      <Dialog open={state?.kind === 'prompt'} onClose={() => finishPrompt(false)} title={state?.kind === 'prompt' ? state.opts.title : ''}>
        {state?.kind === 'prompt' && (
          <form
            onSubmit={(e) => {
              e.preventDefault()
              finishPrompt(true)
            }}
            className="stack"
          >
            <label className="field">
              <span>{state.opts.label}</span>
              <input
                type={state.opts.secret ? 'password' : 'text'}
                autoComplete={state.opts.secret ? 'new-password' : 'off'}
                value={value}
                onChange={(e) => setValue(e.target.value)}
                autoFocus
                onFocus={(e) => e.target.select()}
              />
            </label>
            {err && <p className="form-error">{err}</p>}
            <div className="row end">
              <button type="button" className="btn" onClick={() => finishPrompt(false)}>
                {t('common.cancel')}
              </button>
              <button type="submit" className="btn primary">
                {state.opts.confirmLabel ?? t('common.ok')}
              </button>
            </div>
          </form>
        )}
      </Dialog>
    </Ctx.Provider>
  )
}

export function useDialogs(): Api {
  const v = useContext(Ctx)
  if (!v) throw new Error('DialogProvider missing')
  return v
}
