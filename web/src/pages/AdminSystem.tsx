import { useQuery, useQueryClient } from '@tanstack/react-query'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import type { StorageStatus, StorageVolume } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { useI18n, type TKey } from '../i18n'
import { formatBytes } from '../lib/format'
import { notesToBlocks, updateCommands, UPGRADING_URL } from '../lib/release'
import { useDialogs } from '../state/confirm'
import { useToast } from '../state/toast'
import { useUpdateState } from '../state/updates'

/** Admin > Updates: version info, the "check for updates" switch and the result of the check. */
export function UpdatesTab() {
  const { t, dateTime, date } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const status = useQuery({ queryKey: ['admin', 'status'], queryFn: api.adminStatus })
  const settings = useQuery({ queryKey: ['admin', 'settings'], queryFn: api.adminSettings })
  const info = useQuery({ queryKey: ['meta-info'], queryFn: api.info, staleTime: Infinity })
  const upd = useUpdateState()
  const toggle = async (on: boolean) => {
    try {
      await api.adminSaveSettings({ checkUpdates: on })
      await qc.invalidateQueries({ queryKey: ['admin', 'settings'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  if (status.isLoading || settings.isLoading) return <Spinner />
  if (status.isError || !status.data) return <ErrorState error={status.error} onRetry={() => void status.refetch()} />
  const s = status.data
  const r = upd.result
  const rel = upd.latest
  return (
    <div className="stack">
      <div className="card stack">
        <h3>{t('upd.title')}</h3>
        <dl className="kv">
          <dt>{t('upd.installed')}</dt><dd>{s.version}</dd>
          <dt>{t('upd.commit')}</dt><dd>{s.commit || '-'}</dd>
          <dt>{t('upd.built')}</dt><dd>{s.buildDate ? dateTime(s.buildDate) : '-'}</dd>
          {s.schema && <><dt>{t('upd.schema')}</dt><dd>{s.schema.current} / {s.schema.latest}</dd></>}
          {s.schema?.lastBackup && <><dt>{t('upd.lastBackup')}</dt><dd>{dateTime(s.schema.lastBackup.at)} ({s.schema.lastBackup.fromSchema} {'->'} {s.schema.lastBackup.toSchema})</dd></>}
        </dl>
        <label className="check">
          <input type="checkbox" checked={settings.data?.checkUpdates ?? true} onChange={(e) => void toggle(e.target.checked)} /> {t('upd.checkSetting')}
        </label>
        <p className="muted small-text">{t('upd.checkNote')}</p>
      </div>

      <div className="card stack" aria-live="polite">
        {!upd.enabled ? (
          <p>{t('upd.off')}</p>
        ) : upd.loading ? (
          <p><Spinner /> {t('upd.checking')}</p>
        ) : (
          <>
            {upd.available && rel ? (
              <div className="banner warn"><div><strong>{t('upd.available', { v: rel.version })}</strong>
                {rel.publishedAt && <p className="muted small-text">{t('upd.published', { d: date(rel.publishedAt) })}</p>}</div></div>
            ) : r && r.status === 'ok' && !rel ? (
              <p>{t('upd.noRelease')}</p>
            ) : r && r.status === 'ok' && !isFinite(parseFloat(upd.current)) ? (
              <p className="muted">{t('upd.devBuild')}</p>
            ) : r && r.status === 'ok' ? (
              <p>{t('upd.uptodate')}</p>
            ) : null}
            {r && r.status === 'rate_limited' && <p className="form-error">{t('upd.rateLimited')}</p>}
            {r && r.status === 'offline' && <p className="form-error">{t('upd.offline')}</p>}
            {r && r.status === 'error' && <p className="form-error">{t('upd.error')}</p>}
            {r && <p className="muted small-text">{t('upd.checkedAt', { t: dateTime(new Date(r.checkedAt)) })}</p>}
            <div><button className="btn" onClick={() => void upd.recheck()}>{t('upd.recheck')}</button></div>
          </>
        )}
      </div>

      {upd.available && rel && (
        <>
          <div className="card stack">
            <h3>{t('upd.notes')} - {rel.version}</h3>
            <div className="release-notes">
              {notesToBlocks(rel.notes).map((b, i) =>
                b.kind === 'h' ? <h4 key={i}>{b.text}</h4> : b.kind === 'li' ? <p key={i} className="rn-li">{'•'} {b.text}</p> : <p key={i}>{b.text}</p>)}
            </div>
            <div><a className="btn" href={rel.url} target="_blank" rel="noopener noreferrer">{t('upd.openRelease')}</a></div>
          </div>
          <div className="card stack">
            <h3>{t('upd.howTo')}</h3>
            <p>{t('upd.howToIntro')}</p>
            <pre className="codeblock">{updateCommands(rel.version).join('\n')}</pre>
            <p className="muted small-text">{t('upd.appNote')}</p>
            <div><a href={UPGRADING_URL} target="_blank" rel="noopener noreferrer">{t('upd.guide')}</a></div>
          </div>
        </>
      )}
      {info.data && <p className="muted small-text">API {info.data.apiMajor ?? 1}</p>}
    </div>
  )
}

function Meter({ v }: { v: StorageVolume }) {
  const used = v.totalBytes ? Math.max(0, Math.min(100, Math.round(100 - v.freePercent))) : 0
  return <div className={`progress${v.lowSpace ? ' low' : ''}`} role="progressbar" aria-valuenow={used} aria-valuemin={0} aria-valuemax={100}><div style={{ width: `${used}%` }} /></div>
}

function VolumeCard({ title, v }: { title: string; v: StorageVolume }) {
  const { t } = useI18n()
  const bad = v.persistence === 'not_persistent' || !v.writable
  const warn = v.persistence === 'unknown' || v.readOnly || v.lowSpace
  const dot = bad ? 'error' : warn ? 'warning' : 'ok'
  const reason = v.persistenceReason ? t(`stor.reason.${v.persistenceReason}` as TKey) : ''
  return (
    <div className="card stack">
      <h3><span className={`dot ${dot}`} aria-hidden="true" /> {title}</h3>
      <dl className="kv">
        <dt>{t('stor.path')}</dt><dd><code>{v.path}</code></dd>
        <dt>{t('stor.mount')}</dt><dd><code>{v.mountPoint || '-'}</code></dd>
        <dt>{t('stor.fs')}</dt><dd>{v.fsType || '-'}</dd>
        <dt>{t('stor.source')}</dt><dd>{v.source || '-'}</dd>
        <dt>{t('stor.persistence')}</dt>
        <dd><span className={`badge ${v.persistence === 'persistent' ? 'ok' : v.persistence === 'unknown' ? '' : 'bad'}`}>{t(`stor.p.${v.persistence}` as TKey)}</span>{reason && ` ${reason}`}</dd>
        <dt>{v.readOnly || !v.writable ? t('stor.ro') : t('stor.rw')}</dt><dd>{v.readOnly || !v.writable ? t('common.no') : t('common.yes')}</dd>
      </dl>
      <Meter v={v} />
      <p className="small-text">{t('stor.free', { free: formatBytes(v.freeBytes), total: formatBytes(v.totalBytes) })}</p>
    </div>
  )
}

/** Admin > Storage: persistence verdicts, identity markers, free space and the recovery actions. */
export function StorageTab() {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const { confirm } = useDialogs()
  const qc = useQueryClient()
  const q = useQuery({ queryKey: ['admin', 'storage'], queryFn: api.adminStorage, refetchInterval: 30_000 })
  const set = (s: StorageStatus) => qc.setQueryData(['admin', 'storage'], s)
  if (q.isLoading) return <Spinner />
  if (q.isError || !q.data) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  const s = q.data
  const run = async (fn: () => Promise<unknown>, ok: TKey) => {
    try {
      const r = await fn()
      if (r && typeof r === 'object') set(r as StorageStatus)
      else await q.refetch()
      toast.success(t(ok))
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const warnText = (code: string, msg: string) => {
    const k = `stor.w.${code}` as TKey
    const x = t(k)
    return x === k ? msg : x
  }
  const mk = (st: string) => <span className={`badge ${st === 'ok' ? 'ok' : 'bad'}`}>{t(`stor.m.${st}` as TKey)}</span>
  return (
    <div className="stack">
      <div className={`banner ${s.level === 'ok' ? 'info' : s.level === 'warning' ? 'warn' : 'danger'}`}>
        <div>
          <strong><span className={`dot ${s.level}`} aria-hidden="true" /> {t(`stor.level.${s.level}` as TKey)}</strong>
          <p className="muted small-text">{t('stor.checkedAt', { t: dateTime(s.checkedAt) })}{s.container ? ` - ${t('stor.container')}` : ''}</p>
        </div>
      </div>
      {s.safeMode.active && (
        <div className="banner danger" role="alert">
          <div className="stack">
            <strong>{t('stor.safeTitle')}</strong>
            <p>{t('stor.safeText')}</p>
            {s.safeMode.message && <p className="muted small-text">{s.safeMode.message}</p>}
            <div className="row">
              <button className="btn" onClick={() => void run(api.adminStorageCheck, 'stor.rechecked')}>{t('stor.recheck')}</button>
              <button className="btn danger" onClick={async () => {
                if (await confirm({ title: t('stor.adoptTitle'), message: t('stor.adoptMsg'), confirmLabel: t('stor.adopt'), danger: true })) await run(api.adminStorageAdopt, 'stor.adopted')
              }}>{t('stor.adopt')}</button>
            </div>
          </div>
        </div>
      )}
      {s.scanGuard && (
        <div className="banner warn" role="alert">
          <div className="stack">
            <strong>{t('stor.guardTitle', { removed: s.scanGuard.removed, total: s.scanGuard.total, pct: s.scanGuard.percent })}</strong>
            <p>{t('stor.guardText')}</p>
            <div><button className="btn danger" onClick={() => void run(async () => { await api.adminStorageConfirmScan() }, 'stor.scanConfirmed')}>{t('stor.confirmScan')}</button></div>
          </div>
        </div>
      )}
      <div className="stat-grid">
        <VolumeCard title={t('stor.data')} v={s.data} />
        <VolumeCard title={t('stor.state')} v={s.state} />
        <div className="card stack">
          <h3>{t('stor.markers')}</h3>
          <dl className="kv">
            <dt>{t('stor.instance')}</dt><dd><code>{s.instanceId ? s.instanceId.slice(0, 12) : '-'}</code></dd>
            <dt>{t('stor.m.db')}</dt><dd>{s.markers.db ? mk('ok') : mk('missing')}</dd>
            <dt>{t('stor.m.data')}</dt><dd>{mk(s.markers.data)}</dd>
            <dt>{t('stor.m.state')}</dt><dd>{mk(s.markers.state)}</dd>
          </dl>
          <div className="row">
            <button className="btn" onClick={() => void run(api.adminStorageCheck, 'stor.rechecked')}>{t('stor.recheck')}</button>
            {!s.safeMode.active && <button className="btn" onClick={async () => {
              if (await confirm({ title: t('stor.adoptTitle'), message: t('stor.adoptMsg'), confirmLabel: t('stor.adopt'), danger: true })) await run(api.adminStorageAdopt, 'stor.adopted')
            }}>{t('stor.adopt')}</button>}
          </div>
        </div>
      </div>
      <div className="card stack">
        <h3>{t('stor.warnings')}</h3>
        {s.warnings.length === 0 ? <p>{t('stor.none')}</p> : (
          <ul className="list">
            {s.warnings.map((w, i) => (
              <li key={i}><span className={`dot ${w.severity === 'info' ? 'ok' : w.severity}`} aria-hidden="true" /> <span>{warnText(w.code, w.message)}</span></li>
            ))}
          </ul>
        )}
      </div>
    </div>
  )
}
