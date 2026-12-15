import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState, type FormEvent } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { ProcessingMode, ProcessingStatus } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { useI18n } from '../i18n'
import { useToast } from '../state/toast'

const MODES: ProcessingMode[] = ['always', 'window', 'paused']

/** Limits of background processing: jobs at once, priority and hours. */
export function ProcessingCard() {
  const q = useQuery({ queryKey: ['admin', 'processing'], queryFn: api.adminProcessing, refetchInterval: 60000 })
  if (q.isLoading) return <div className="card"><Spinner /></div>
  if (q.isError || !q.data) return <div className="card"><ErrorState error={q.error} onRetry={() => void q.refetch()} /></div>
  // Remount after a save so the form shows what the server stored.
  return <ProcessingForm key={JSON.stringify(q.data)} s={q.data} />
}

function ProcessingForm({ s }: { s: ProcessingStatus }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [workers, setWorkers] = useState(s.workers)
  const [lowPriority, setLowPriority] = useState(s.lowPriority)
  const [mode, setMode] = useState<ProcessingMode>(s.mode)
  const [from, setFrom] = useState(s.from)
  const [to, setTo] = useState(s.to)
  const [busy, setBusy] = useState(false)
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    setBusy(true)
    try {
      const out = await api.adminSaveProcessing({ workers, lowPriority, mode, from, to })
      qc.setQueryData(['admin', 'processing'], out)
      toast.success(t('proc.saved'))
    } catch (err) {
      toast.error(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }
  return (
    <form className="card stack" onSubmit={(e) => void submit(e)}>
      <h3>{t('proc.title')}</h3>
      <p className="muted small-text">{t('proc.hint')}</p>
      <p>
        <strong>{s.running ? t('proc.running') : t('proc.stopped')}</strong>
        {' · '}{t('proc.serverTime', { time: s.serverTime, zone: s.timeZone })}
        {s.cpuLimit > 0 && <>{' · '}{t('proc.cpuLimit', { n: String(Math.round(s.cpuLimit * 100) / 100) })}</>}
      </p>
      <label className="field">
        <span>{t('proc.workers', { n: workers, max: s.maxWorkers })}</span>
        <input type="range" min={1} max={s.maxWorkers} step={1} value={workers} onChange={(e) => setWorkers(Number(e.target.value))} />
        <small className="muted">{t('proc.workersHint', { n: s.defaultWorkers })}</small>
      </label>
      <label className="check top">
        <input type="checkbox" checked={lowPriority} onChange={(e) => setLowPriority(e.target.checked)} />
        <span>{t('proc.lowPriority')}<br /><small className="muted">{t('proc.lowPriorityHint')}</small></span>
      </label>
      <div className="form-grid">
        <label className="field"><span>{t('proc.mode')}</span>
          <select value={mode} onChange={(e) => setMode(e.target.value as ProcessingMode)}>
            {MODES.map((m) => <option key={m} value={m}>{t(`proc.mode.${m}`)}</option>)}
          </select>
        </label>
        {mode === 'window' && <>
          <label className="field"><span>{t('proc.from')}</span><input type="time" required value={from} onChange={(e) => setFrom(e.target.value)} /></label>
          <label className="field"><span>{t('proc.to')}</span><input type="time" required value={to} onChange={(e) => setTo(e.target.value)} /></label>
        </>}
      </div>
      <p className="muted small-text">{t(`proc.modeHint.${mode}`)}</p>
      <p className="muted small-text">{t('proc.hardLimitHint')}</p>
      <div><button className="btn primary" disabled={busy}>{t('common.save')}</button></div>
    </form>
  )
}
