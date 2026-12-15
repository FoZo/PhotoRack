import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState, type FormEvent } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { DedupeMode, DedupeStatus } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { useI18n } from '../i18n'
import { formatBytes } from '../lib/format'
import { useToast } from '../state/toast'

const MODES: DedupeMode[] = ['auto', 'reflink', 'off']

/** Identical files: how a backed-up photo already on the server is placed, scan and merge. */
export function DedupeCard() {
  const q = useQuery({
    queryKey: ['admin', 'dedupe'],
    queryFn: api.adminDedupe,
    refetchInterval: (qq) => (qq.state.data?.job.running ? 1500 : false),
  })
  if (q.isLoading) return <div className="card"><Spinner /></div>
  if (q.isError || !q.data) return <div className="card"><ErrorState error={q.error} onRetry={() => void q.refetch()} /></div>
  return <DedupeForm key={JSON.stringify(q.data.settings)} s={q.data} />
}

function DedupeForm({ s }: { s: DedupeStatus }) {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [mode, setMode] = useState<DedupeMode>(s.settings.mode)
  const [allowCopy, setAllowCopy] = useState(s.settings.allowCopy)
  const [mergeUploads, setMergeUploads] = useState(s.settings.mergeUploads)
  const [busy, setBusy] = useState(false)
  const save = async (e: FormEvent) => {
    e.preventDefault()
    setBusy(true)
    try {
      qc.setQueryData(['admin', 'dedupe'], await api.adminSaveDedupe({ mode, allowCopy, mergeUploads }))
      toast.success(t('dup.saved'))
    } catch (err) {
      toast.error(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }
  const run = async (kind: 'scan' | 'merge') => {
    if (kind === 'merge' && !window.confirm(t('dup.mergeConfirm'))) return
    try {
      await api.adminDedupeRun(kind)
      await qc.invalidateQueries({ queryKey: ['admin', 'dedupe'] })
    } catch (err) {
      toast.error(errorMessage(err))
    }
  }
  const caps = [s.caps.reflink && t('dup.cap.reflink'), s.caps.hardlink && t('dup.cap.hardlink'), s.caps.dedupe && t('dup.cap.dedupe')].filter(Boolean).join(', ')
  const j = s.job
  return (
    <form className="card stack" onSubmit={(e) => void save(e)}>
      <h3>{t('dup.title')}</h3>
      <p className="muted small-text">{t('dup.hint')}</p>
      <p>
        <strong>{t('dup.fs', { fs: s.caps.fs || '?' })}</strong>{' · '}{t('dup.caps', { list: caps || t('dup.cap.none') })}
      </p>
      <label className="field"><span>{t('dup.mode')}</span>
        <select value={mode} onChange={(e) => setMode(e.target.value as DedupeMode)}>
          {MODES.map((m) => <option key={m} value={m}>{t(`dup.mode.${m}`)}</option>)}
        </select>
      </label>
      <p className="muted small-text">{t('dup.modeHint')}</p>
      <label className="check top">
        <input type="checkbox" checked={allowCopy} onChange={(e) => setAllowCopy(e.target.checked)} />
        <span>{t('dup.allowCopy')}</span>
      </label>
      <label className="check top">
        <input type="checkbox" checked={mergeUploads} onChange={(e) => setMergeUploads(e.target.checked)} />
        <span>{t('dup.mergeUploads')}</span>
      </label>
      <div><button className="btn primary" disabled={busy}>{t('common.save')}</button></div>

      <h4>{t('dup.scanTitle')}</h4>
      {j.started === 0 ? (
        <p className="muted">{t('dup.never')}</p>
      ) : (
        <div className="stack">
          {j.running && <p><Spinner /> {j.kind === 'merge' ? t('dup.merging', { done: j.done, files: j.files }) : t('dup.scanning')}</p>}
          {!j.running && j.finished ? <p className="muted small-text">{t('dup.when', { time: dateTime(new Date(j.finished * 1000).toISOString()) })}</p> : null}
          <p>{t('dup.result', { groups: j.groups, files: j.files, size: formatBytes(j.bytes) })}</p>
          {j.unhashed > 0 && <p className="muted small-text">{t('dup.unhashed', { n: j.unhashed })}</p>}
          {j.kind === 'merge' && !j.running && (
            <p>{t('dup.merged', { merged: j.merged, hardlinks: j.hardlinks, saved: formatBytes(j.saved), already: j.already, skipped: j.skipped, failed: j.failed })}</p>
          )}
          {j.error && <p className="form-error">{j.error}</p>}
        </div>
      )}
      <div className="row wrap">
        <button type="button" className="btn" disabled={j.running} onClick={() => void run('scan')}>{t('dup.scan')}</button>
        <button type="button" className="btn" disabled={j.running || s.settings.mode === 'off'} onClick={() => void run('merge')}>{t('dup.merge')}</button>
      </div>
      <p className="muted small-text">{t('dup.mergeHint')}</p>
    </form>
  )
}

/** The last backup run of every phone. */
export function BackupsCard() {
  const { t, dateTime } = useI18n()
  const q = useQuery({ queryKey: ['admin', 'backups'], queryFn: api.adminBackups, refetchInterval: 60000 })
  if (q.isLoading) return <div className="card"><Spinner /></div>
  if (q.isError || !q.data) return <div className="card"><ErrorState error={q.error} onRetry={() => void q.refetch()} /></div>
  const devs = q.data.devices
  return (
    <div className="card stack">
      <h3>{t('bk.title')}</h3>
      <p className="muted small-text">{t('bk.hint')}</p>
      {devs.length === 0 ? (
        <p className="muted">{t('bk.empty')}</p>
      ) : (
        <div className="table-wrap">
          <table className="table">
            <thead>
              <tr>
                <th>{t('bk.col.device')}</th><th>{t('bk.col.last')}</th><th>{t('bk.col.onDevice')}</th><th>{t('bk.col.onServer')}</th>
                <th>{t('bk.col.uploaded')}</th><th>{t('bk.col.already')}</th><th>{t('bk.col.failed')}</th>
              </tr>
            </thead>
            <tbody>
              {devs.map((d) => (
                <tr key={`${d.userId}/${d.device}`}>
                  <td data-label={t('bk.col.device')}>
                    <strong>{d.device}</strong><br />
                    <small className="muted">{d.displayName || d.username}{d.appVersion && ` · ${t('bk.app', { v: d.appVersion })}`}</small><br />
                    <small className="muted">{d.folder}</small>
                  </td>
                  <td data-label={t('bk.col.last')}>
                    {dateTime(d.finishedAt ?? d.updatedAt)}<br />
                    <small className={d.status === 'finished' ? 'muted' : 'form-error'}>{t(`bk.status.${d.status}`)}{d.message && `: ${d.message}`}</small>
                  </td>
                  <td data-label={t('bk.col.onDevice')}>{d.onDevice}</td>
                  <td data-label={t('bk.col.onServer')}>{d.backedUp}{d.onDevice > d.backedUp && <><br /><small className="muted">{t('bk.left', { n: d.onDevice - d.backedUp })}</small></>}</td>
                  <td data-label={t('bk.col.uploaded')}>{d.uploaded}</td>
                  <td data-label={t('bk.col.already')}>{d.already}{d.placed > 0 && <><br /><small className="muted">{t('bk.placed', { n: d.placed })}</small></>}</td>
                  <td data-label={t('bk.col.failed')}>
                    {d.failed}
                    {d.errors.length > 0 && (
                      <details><summary className="small-text">{t('bk.details')}</summary>
                        <ul className="small-text">{d.errors.map((e, i) => <li key={i}>{e.name}: {e.error}</li>)}</ul>
                      </details>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  )
}
