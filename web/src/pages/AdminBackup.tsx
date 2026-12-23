import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useEffect, useState, type FormEvent, type ReactNode } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { BackupKind, BackupRestore, BackupRun, BackupSnapshot, BackupTarget, BackupTask, BackupTaskSettings, ServerBackup } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { Dialog } from '../components/Dialog'
import { Icon } from '../components/Icon'
import type { TKey } from '../i18n'
import { useI18n } from '../i18n'
import { formatBytes, formatDuration } from '../lib/format'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'

const KEY = ['admin', 'server-backup']
const KINDS: BackupKind[] = ['folder', 'sftp', 's3']

/** What the destination or the server answered helps here more than a general text. */
function backupError(e: unknown): string {
  const m = errorMessage(e)
  return e instanceof ApiError && (e.code === 'backup_unreachable' || e.code === 'bad_request') ? `${m} (${e.message})` : m
}

function place(task: BackupTask): string {
  const g = task.target
  if (task.kind === 'sftp') return `${g.user}@${g.host}:${g.path}`
  if (task.kind === 's3') return [g.endpoint, g.bucket, g.path].filter(Boolean).join('/')
  return g.path ?? ''
}

/** Backups of the server: where to, when, what, and bringing a version back. */
export function ServerBackupTab() {
  const { t } = useI18n()
  const [open, setOpen] = useState<BackupTask | 'new' | null>(null)
  const [restoring, setRestoring] = useState<BackupTask | null>(null)
  const [replacing, setReplacing] = useState<number | null>(null) // the run id of a full restore
  const q = useQuery({
    queryKey: KEY,
    queryFn: api.serverBackup,
    refetchInterval: (qq) => (qq.state.data?.running || qq.state.data?.restarting || qq.state.status === 'error' ? 1500 : 30_000),
    retry: false,
  })
  const s = q.data
  // After a full restore the server restarts (often between two requests) and everything the page has
  // loaded is out of date.
  const run = s?.running?.kind === 'replace' ? s.running.id : null
  if (run && run !== replacing) setReplacing(run)
  const done = !!replacing && !q.isError && !!s && !s.running && !s.restarting
  const reload = done && s.runs.some((r) => r.id === replacing && (r.status === 'ok' || r.status === 'warning'))
  useEffect(() => {
    if (reload) window.location.reload()
  }, [reload])

  if (q.isLoading) return <Spinner />
  if (s?.restarting || reload || (replacing && q.isError)) return <div className="card stack"><p><Spinner /> {t('sb.restarting')}</p></div>
  if (!s) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  if (!s.available) return <div className="card"><p className="form-error">{t('sb.noRestic')}</p></div>
  return (
    <div className="stack">
      <p className="muted">{t('sb.intro')}</p>
      <div><button className="btn primary" onClick={() => setOpen('new')}><Icon name="plus" size={16} /> {t('sb.add')}</button></div>
      {s.tasks.length === 0 && <p className="muted">{t('sb.none')}</p>}
      {s.tasks.map((task) => <TaskCard key={task.id} s={s} task={task} onEdit={() => setOpen(task)} onRestore={() => setRestoring(task)} />)}
      {s.runs.length > 0 && <History s={s} />}
      {open && <TaskDialog s={s} task={open === 'new' ? null : open} onClose={() => setOpen(null)} />}
      {restoring && <RestoreDialog task={restoring} onClose={() => setRestoring(null)} />}
    </div>
  )
}

function TaskCard({ s, task, onEdit, onRestore }: { s: ServerBackup; task: BackupTask; onEdit: () => void; onRestore: () => void }) {
  const { t, dateTime } = useI18n()
  const qc = useQueryClient()
  const toast = useToast()
  const { confirm } = useDialogs()
  const run = s.running?.taskId === task.id ? s.running : null
  const act = async (fn: () => Promise<unknown>) => {
    try {
      await fn()
    } catch (e) {
      toast.error(backupError(e))
    }
    await qc.invalidateQueries({ queryKey: KEY })
  }
  const remove = async () => {
    if (await confirm({ title: t('sb.deleteTitle'), message: t('sb.deleteMsg'), confirmLabel: t('common.remove'), danger: true })) await act(() => api.serverBackupDelete(task.id))
  }
  const pct = run ? Math.round(run.percent * 100) : 0
  return (
    <section className="card stack sec-card" aria-label={task.name}>
      <div className="row wrap">
        <h3>{task.name}</h3>
        {task.encrypted && <span className="badge">{t('sb.encrypted')}</span>}
      </div>
      <p className="muted small-text">{t(`sb.kind.${task.kind}`)}: <bdi>{place(task)}</bdi></p>
      <p>
        {task.lastSuccess ? t('sb.last', { time: dateTime(task.lastSuccess) }) : t('sb.never')}<br />
        {task.nextRunAt ? t('sb.next', { time: dateTime(task.nextRunAt) }) : t('sb.off')}
      </p>
      {!run && task.lastRun && (task.lastRun.status === 'failed' || task.lastRun.status === 'warning') && (
        <p className={task.lastRun.status === 'failed' ? 'form-error' : 'muted'}>{t(`sb.st.${task.lastRun.status}`)}: {task.lastRun.error}</p>
      )}
      {run && (
        <div>
          <p className="small-text">{t(`sb.phase.${run.phase}` as TKey)}{pct > 0 && ` ${pct}%`}</p>
          <div className="progress" role="progressbar" aria-label={task.name} aria-valuemin={0} aria-valuemax={100} aria-valuenow={pct}><div style={{ width: `${pct}%` }} /></div>
          {run.total > 0 && (
            <p className="muted small-text">
              {t('sb.progress', { done: formatBytes(run.done), total: formatBytes(run.total) })}
              {run.speed > 0 && ` · ${formatBytes(run.speed)}/s`}
              {run.secondsLeft > 0 && ` · ${t('sb.left', { time: formatDuration(run.secondsLeft * 1000) })}`}
            </p>
          )}
        </div>
      )}
      <div className="row wrap">
        {run ? (
          <button className="btn" disabled={!run.cancelable} onClick={() => void act(api.serverBackupCancel)}>{t('sb.stop')}</button>
        ) : (
          <button className="btn primary" disabled={!!s.running} onClick={() => void act(() => api.serverBackupRun(task.id))}>{t('sb.runNow')}</button>
        )}
        <button className="btn" disabled={!!s.running} onClick={onRestore}>{t('sb.restore')}</button>
        <button className="btn" onClick={onEdit}>{t('common.edit')}</button>
        <button className="btn danger" disabled={!!run} onClick={() => void remove()}>{t('common.remove')}</button>
      </div>
    </section>
  )
}

function History({ s }: { s: ServerBackup }) {
  const { t, dateTime } = useI18n()
  const what = (r: BackupRun): string => {
    const n = r.result
    if (r.status !== 'ok' && r.status !== 'warning') return ''
    if (r.kind === 'backup') return t('sb.res.backup', { files: n.files ?? 0, size: formatBytes(n.bytes ?? 0), added: formatBytes(n.added ?? 0) })
    const parts = [t('sb.res.restore', { files: n.files ?? 0 })]
    if (n.trashed) parts.push(t('sb.res.trashed', { n: n.trashed }))
    return parts.join('; ')
  }
  return (
    <div className="card stack sec-card">
      <h3>{t('sb.history')}</h3>
      <ul className="stack list">
        {s.runs.map((r) => (
          <li key={r.id}>
            <strong>{t(`sb.run.${r.kind}`)}</strong>{' · '}{s.tasks.find((x) => x.id === r.taskId)?.name}{' · '}{dateTime(r.startedAt)}{' · '}
            <span className={r.status === 'failed' ? 'form-error' : ''}>{t(`sb.st.${r.status}`)}</span>
            <br /><small className="muted">{[what(r), r.error].filter(Boolean).join('. ')}</small>
          </li>
        ))}
      </ul>
    </div>
  )
}

const DEFAULTS: BackupTaskSettings = { name: '', enabled: true, photos: true, vaults: true, at: '03:00', weekday: -1, keepDaily: 7, keepWeekly: 4, keepMonthly: 6, limitMB: 0 }

function TaskDialog({ s, task, onClose }: { s: ServerBackup; task: BackupTask | null; onClose: () => void }) {
  const { t, date } = useI18n()
  const qc = useQueryClient()
  const toast = useToast()
  const [v, setV] = useState<BackupTaskSettings>(() => {
    if (!task) return DEFAULTS
    const { name, enabled, photos, vaults, at, weekday, keepDaily, keepWeekly, keepMonthly, limitMB } = task
    return { name, enabled, photos, vaults, at, weekday, keepDaily, keepWeekly, keepMonthly, limitMB }
  })
  const [kind, setKind] = useState<BackupKind>('folder')
  const [target, setTarget] = useState<BackupTarget>({ path: 'photorack', port: 22 })
  const [encrypted, setEncrypted] = useState(false)
  const [sec, setSec] = useState({ password: '', again: '', sshPassword: '', secretKey: '' })
  const [busy, setBusy] = useState(false)
  const [err, setErr] = useState('')
  const set = (p: Partial<BackupTaskSettings>) => setV({ ...v, ...p })

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (!task && encrypted && sec.password !== sec.again) {
      setErr(t('settings.pwMismatch'))
      return
    }
    setBusy(true)
    setErr('')
    try {
      if (task) {
        await api.serverBackupUpdate(task.id, v)
        toast.success(t('common.saved'))
      } else {
        const r = await api.serverBackupCreate({ ...v, kind, target, encrypted, password: encrypted ? sec.password : undefined,
          sshPassword: kind === 'sftp' ? sec.sshPassword : undefined, secretKey: kind === 's3' ? sec.secretKey : undefined })
        toast.success(r.existing ? t('sb.existing') : t('common.saved'))
      }
      await qc.invalidateQueries({ queryKey: KEY })
      onClose()
    } catch (x) {
      setErr(backupError(x))
      setBusy(false)
    }
  }
  const text = (k: 'path' | 'host' | 'user' | 'endpoint' | 'bucket' | 'region' | 'accessKey', label: TKey, required = true, placeholder = '') => (
    <label className="field"><span>{t(label)}</span>
      <input value={target[k] ?? ''} required={required} placeholder={placeholder} autoComplete="off" spellCheck={false} onChange={(e) => setTarget({ ...target, [k]: e.target.value })} />
    </label>
  )
  const secret = (k: keyof typeof sec, label: TKey, required = true, minLength?: number) => (
    <label className="field"><span>{t(label)}</span>
      <input type="password" autoComplete="new-password" value={sec[k]} required={required} minLength={minLength} onChange={(e) => setSec({ ...sec, [k]: e.target.value })} />
    </label>
  )
  const number = (k: 'keepDaily' | 'keepWeekly' | 'keepMonthly' | 'limitMB', label: TKey, max = 1000) => (
    <label className="field"><span>{t(label)}</span>
      <input type="number" min={0} max={max} required value={v[k]} onChange={(e) => set({ [k]: Number(e.target.value) })} />
    </label>
  )
  const check = (k: 'enabled' | 'photos' | 'vaults', label: TKey, disabled = false) => (
    <label className="check top"><input type="checkbox" checked={v[k] && !disabled} disabled={disabled} onChange={(e) => set({ [k]: e.target.checked })} /><span>{t(label)}</span></label>
  )
  return (
    <Dialog open wide onClose={onClose} title={task ? task.name : t('sb.add')} footer={
      <>
        <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
        <button className="btn primary" form="sb-form" disabled={busy}>{busy && !task ? t('sb.checking') : t('common.save')}</button>
      </>
    }>
      <form id="sb-form" className="stack sec-card" onSubmit={(e) => void submit(e)}>
        <label className="field"><span>{t('common.name')}</span><input value={v.name} required maxLength={100} onChange={(e) => set({ name: e.target.value })} /></label>

        {task ? (
          <p className="muted small-text">{t(`sb.kind.${task.kind}`)}: <bdi>{place(task)}</bdi>. {t('sb.fixed')}</p>
        ) : (
          <>
            <label className="field"><span>{t('sb.where')}</span>
              <select value={kind} onChange={(e) => {
                const k = e.target.value as BackupKind
                setKind(k)
                setTarget({ port: 22, path: k === 'sftp' ? '' : 'photorack' })
                setEncrypted(k !== 'folder')
              }}>
                {KINDS.map((k) => <option key={k} value={k}>{t(`sb.kind.${k}`)}</option>)}
              </select>
            </label>
            {kind === 'folder' && (
              <>
                {text('path', 'sb.path.folder')}
                {s.folder && (s.folder.ready
                  ? <p className="muted small-text">{t('sb.folderHint', { free: formatBytes(s.folder.freeBytes) })}</p>
                  : <p className="form-error">{t('sb.folderBad')} ({s.folder.error})</p>)}
              </>
            )}
            {kind === 'sftp' && (
              <>
                <div className="form-grid">
                  {text('host', 'sb.host', true, '192.168.1.20')}
                  <label className="field"><span>{t('sb.port')}</span><input type="number" min={1} max={65535} required value={target.port ?? 22} onChange={(e) => setTarget({ ...target, port: Number(e.target.value) })} /></label>
                  {text('user', 'common.username')}
                  {secret('sshPassword', 'sb.sshPassword', false)}
                </div>
                {text('path', 'sb.path.sftp', true, '/home/backup/photorack')}
                {!sec.sshPassword && s.sshKey && (
                  <label className="field"><span>{t('sb.sshKey')}</span><textarea className="code-input" readOnly rows={3} value={s.sshKey} onFocus={(e) => e.target.select()} /></label>
                )}
              </>
            )}
            {kind === 's3' && (
              <div className="form-grid">
                {text('endpoint', 'sb.host', true, 'https://s3.eu-central-1.amazonaws.com')}
                {text('bucket', 'sb.bucket')}
                {text('path', 'sb.path.s3', false)}
                {text('region', 'sb.region', false)}
                {text('accessKey', 'sb.accessKey')}
                {secret('secretKey', 'sb.secretKey')}
              </div>
            )}
            {kind !== 'folder' && s.proxied && <p className="muted small-text">{t('sb.allowHint')}</p>}
          </>
        )}

        <fieldset className="plain stack">
          <legend>{t('sb.what')}</legend>
          <label className="check top"><input type="checkbox" checked disabled readOnly /><span>{t('sb.db')}</span></label>
          {check('photos', 'sb.photos')}
          {check('vaults', 'sb.vaults', !v.photos)}
        </fieldset>

        {!task && (
          <fieldset className="plain stack">
            <legend>{t('sb.protection')}</legend>
            <label className="check top"><input type="checkbox" checked={encrypted} onChange={(e) => setEncrypted(e.target.checked)} /><span>{t('sb.encrypt')}</span></label>
            {encrypted && <div className="form-grid">{secret('password', 'sb.password', true, 10)}{secret('again', 'vault.passwordConfirm')}</div>}
            <p className="muted small-text">{t(encrypted ? 'sb.encryptHint' : 'sb.plainHint')}</p>
          </fieldset>
        )}

        <fieldset className="plain stack">
          <legend>{t('sb.when')}</legend>
          {check('enabled', 'sb.enabled')}
          <div className="form-grid">
            <label className="field"><span>{t('sb.day')}</span>
              <select value={v.weekday} onChange={(e) => set({ weekday: Number(e.target.value) })}>
                <option value={-1}>{t('sb.everyDay')}</option>
                {/* 1 January 2023 was a Sunday */}
                {[1, 2, 3, 4, 5, 6, 0].map((d) => <option key={d} value={d}>{date(new Date(2023, 0, 1 + d), { weekday: 'long' })}</option>)}
              </select>
            </label>
            <label className="field"><span>{t('sb.at')}</span><input type="time" required value={v.at} onChange={(e) => set({ at: e.target.value })} /></label>
          </div>
          <p className="muted small-text">{t('sb.zone', { time: s.serverTime, zone: s.timeZone })}</p>
        </fieldset>

        <fieldset className="plain stack">
          <legend>{t('sb.keep')}</legend>
          <div className="form-grid">{number('keepDaily', 'sb.daily')}{number('keepWeekly', 'sb.weekly')}{number('keepMonthly', 'sb.monthly')}</div>
        </fieldset>
        {number('limitMB', 'sb.limit', 100000)}
        <p className="muted small-text">{t('sb.limitHint')}</p>
        {err && <p className="form-error" role="alert">{err}</p>}
      </form>
    </Dialog>
  )
}

function RestoreDialog({ task, onClose }: { task: BackupTask; onClose: () => void }) {
  const { t, dateTime } = useI18n()
  const qc = useQueryClient()
  const q = useQuery({ queryKey: [...KEY, task.id, 'snapshots'], queryFn: () => api.serverBackupSnapshots(task.id), retry: false, staleTime: 0, gcTime: 0 })
  const [v, setV] = useState<BackupRestore>({ snapshot: '', mode: 'merge', files: true, albums: true, favorites: true, people: true, shares: false, password: '' })
  const [busy, setBusy] = useState(false)
  const [err, setErr] = useState('')
  const list = q.data?.snapshots ?? []
  const chosen: BackupSnapshot | undefined = list.find((x) => x.id === v.snapshot) ?? list[0]
  const set = (p: Partial<BackupRestore>) => setV({ ...v, ...p })
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    if (!chosen) return
    setBusy(true)
    setErr('')
    try {
      await api.serverBackupRestore(task.id, { ...v, snapshot: chosen.id, files: v.files && chosen.photos })
      await qc.invalidateQueries({ queryKey: KEY, exact: true })
      onClose()
    } catch (x) {
      setErr(x instanceof ApiError && x.status === 403 ? t('sb.wrongPassword') : backupError(x))
      setBusy(false)
    }
  }
  const check = (k: 'files' | 'albums' | 'favorites' | 'people' | 'shares', label: TKey, hint?: TKey, disabled = false): ReactNode => (
    <label className="check top"><input type="checkbox" checked={v[k] && !disabled} disabled={disabled} onChange={(e) => set({ [k]: e.target.checked })} />
      <span>{t(label)}{hint && <small className="muted">{t(hint)}</small>}</span></label>
  )
  const mode = (m: BackupRestore['mode']) => (
    <label className="check top"><input type="radio" name="sb-mode" checked={v.mode === m} onChange={() => set({ mode: m })} />
      <span>{t(`sb.mode.${m}`)}<small className="muted">{t(`sb.modeHint.${m}`)}</small></span></label>
  )
  return (
    <Dialog open wide onClose={onClose} title={`${t('sb.restore')}: ${task.name}`} footer={
      <>
        <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
        <button className={`btn ${v.mode === 'replace' ? 'danger' : 'primary'}`} form="sb-restore" disabled={busy || !chosen}>{t('sb.restore')}</button>
      </>
    }>
      {q.isLoading ? <Spinner /> : q.isError ? <p className="form-error">{backupError(q.error)}</p> : !chosen ? <p className="muted">{t('sb.noVersions')}</p> : (
        <form id="sb-restore" className="stack" onSubmit={(e) => void submit(e)}>
          <label className="field"><span>{t('sb.version')}</span>
            <select value={chosen.id} onChange={(e) => set({ snapshot: e.target.value })}>
              {list.map((x) => <option key={x.id} value={x.id}>{dateTime(x.time)} · {formatBytes(x.bytes)}{x.photos ? '' : ` · ${t('sb.dbOnly')}`}</option>)}
            </select>
          </label>
          <fieldset className="plain stack"><legend>{t('sb.how')}</legend>{mode('merge')}{mode('replace')}</fieldset>
          <fieldset className="plain stack">
            <legend>{t('sb.what')}</legend>
            {check('files', 'sb.photos', undefined, !chosen.photos)}
            {v.mode === 'merge' ? (
              <>
                {check('albums', 'nav.albums')}
                {check('favorites', 'nav.favorites')}
                {check('people', 'sb.r.people')}
                {check('shares', 'sb.r.shares', 'sb.r.sharesHint')}
              </>
            ) : <label className="check top"><input type="checkbox" checked disabled readOnly /><span>{t('sb.db')}</span></label>}
          </fieldset>
          <p className="muted small-text">{t('sb.vaultNote')}</p>
          <label className="field"><span>{t('sb.yourPassword')}</span><input type="password" required autoComplete="current-password" value={v.password} onChange={(e) => set({ password: e.target.value })} /></label>
          {err && <p className="form-error" role="alert">{err}</p>}
        </form>
      )}
    </Dialog>
  )
}
