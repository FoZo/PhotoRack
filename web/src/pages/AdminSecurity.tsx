import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useState, type FormEvent, type ReactNode } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { NOTIFY_EVENTS, type CaptchaMode, type ChannelKind, type ChannelSecret, type NotifyChannel, type NotifyChannelInput, type NotifyEvent, type SecurityStatus } from '../api/types'
import { ErrorState, Spinner } from '../components/common'
import { Icon } from '../components/Icon'
import { useI18n, type TKey } from '../i18n'
import { splitIps } from '../lib/ipList'
import { channelErrorKey } from '../lib/notifyError'
import { useToast } from '../state/toast'

const KEY = ['admin', 'security']

/** Admin > Security: sign-in blocking, captcha, blocked addresses and notifications. */
export function SecurityTab() {
  const q = useQuery({ queryKey: KEY, queryFn: api.adminSecurity, refetchInterval: 15_000 })
  if (q.isLoading) return <Spinner />
  if (q.isError || !q.data) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />
  return (
    <div className="stack">
      <LockCard s={q.data} />
      <AddressCard s={q.data} />
      <NotifyCard s={q.data} />
    </div>
  )
}

/** Runs a change, shows the outcome and puts the answer into the cache. */
function useSave() {
  const { t } = useI18n()
  const qc = useQueryClient()
  const toast = useToast()
  const [busy, setBusy] = useState(false)
  const save = async (fn: () => Promise<SecurityStatus>): Promise<SecurityStatus | null> => {
    setBusy(true)
    try {
      const r = await fn()
      qc.setQueryData(KEY, r)
      toast.success(t('common.saved'))
      return r
    } catch (e) {
      toast.error(errorMessage(e))
      return null
    } finally {
      setBusy(false)
    }
  }
  return { busy, save }
}

function LockCard({ s }: { s: SecurityStatus }) {
  const { t, dateTime } = useI18n()
  const { busy, save } = useSave()
  const [max, setMax] = useState(String(s.maxFailures))
  const [min, setMin] = useState(String(s.lockMinutes))
  const [captcha, setCaptcha] = useState<CaptchaMode>(s.captcha)
  const submit = (e: FormEvent) => {
    e.preventDefault()
    void save(() => api.adminSaveSecurity({ maxFailures: Number(max), lockMinutes: Number(min), captcha }))
  }
  return (
    <form className="card stack sec-card" onSubmit={submit}>
      <h3>{t('sec.lockTitle')}</h3>
      <p className="muted small-text">{t('sec.lockHint')}</p>
      <div className="form-grid">
        <label className="field"><span>{t('sec.maxFailures')}</span><input type="number" min={3} max={20} required value={max} onChange={(e) => setMax(e.target.value)} /></label>
        <label className="field"><span>{t('sec.lockMinutes')}</span><input type="number" min={1} max={1440} required value={min} onChange={(e) => setMin(e.target.value)} /></label>
        <label className="field"><span>{t('sec.captcha')}</span>
          <select value={captcha} onChange={(e) => setCaptcha(e.target.value as CaptchaMode)}>
            {(['off', 'auto', 'always'] as const).map((m) => <option key={m} value={m}>{t(`sec.captcha.${m}`)}</option>)}
          </select>
        </label>
      </div>
      <p className="muted small-text">{t('sec.captchaHint')}</p>
      <div><button className="btn primary" disabled={busy}>{t('common.save')}</button></div>
      <h4>{t('sec.locksTitle')}</h4>
      {s.locks.length === 0 ? <p className="muted">{t('sec.locksNone')}</p> : (
        <div className="table-wrap">
          <table className="table">
            <thead><tr><th>{t('common.username')}</th><th>IP</th><th>{t('sec.until')}</th><th /></tr></thead>
            <tbody>
              {s.locks.map((l) => (
                <tr key={l.id}>
                  <td data-label={t('common.username')}>{l.username ?? <span className="muted">{t('sec.lockAll')}</span>}</td>
                  <td data-label="IP">{l.ip ?? <span className="muted">{t('sec.lockAnyIp')}</span>}</td>
                  <td data-label={t('sec.until')}>{dateTime(l.until)}</td>
                  <td className="actions"><button type="button" className="btn small" disabled={busy} onClick={() => void save(() => api.adminUnlock(l.id))}>{t('sec.unlock')}</button></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </form>
  )
}

function AddressCard({ s }: { s: SecurityStatus }) {
  const { t } = useI18n()
  const { busy, save } = useSave()
  const [text, setText] = useState(s.blockedIps.join('\n'))
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    const r = await save(() => api.adminSaveSecurity({ blockedIps: splitIps(text) }))
    if (r) setText(r.blockedIps.join('\n'))
  }
  return (
    <form className="card stack sec-card" onSubmit={(e) => void submit(e)}>
      <h3>{t('sec.ipTitle')}</h3>
      <p className="muted small-text">{t('sec.ipHint')}</p>
      <textarea className="code-input" aria-label={t('sec.ipTitle')} rows={Math.min(12, Math.max(3, text.split('\n').length))} value={text} onChange={(e) => setText(e.target.value)} spellCheck={false} />
      <p className="muted small-text">{t('sec.yourIp', { ip: s.yourIp })} {t('sec.ipReset')}</p>
      <div><button className="btn primary" disabled={busy}>{t('common.save')}</button></div>
    </form>
  )
}

type Row = NotifyChannelInput & { key: string; stored?: NotifyChannel }

const toRow = (c: NotifyChannel): Row => {
  const { secrets: _s, lastSentAt: _a, lastError: _e, lastErrorAt: _t, ...rest } = c
  return { ...rest, key: c.id, stored: c }
}

const BLANK: Record<ChannelKind, Partial<NotifyChannelInput>> = {
  email: { host: '', port: 587, security: 'starttls', username: '', from: '', to: '' },
  ntfy: { url: 'https://ntfy.sh/' },
  pushover: { user: '' },
  webhook: { url: '', method: 'POST' },
}

const HINTS: Partial<Record<NotifyEvent, TKey>> = { sessionIp: 'sec.ev.sessionIpHint', failures: 'sec.ev.failuresHint', account: 'sec.ev.accountHint' }

function NotifyCard({ s }: { s: SecurityStatus }) {
  const { t, lang } = useI18n()
  const { busy, save } = useSave()
  const n = s.notifications
  const [enabled, setEnabled] = useState(n.enabled)
  const [events, setEvents] = useState(n.events)
  const [rows, setRows] = useState<Row[]>(() => n.channels.map(toRow))
  const [dirty, setDirty] = useState(false)
  const [seq, setSeq] = useState(0)
  const change = (fn: () => void) => {
    setDirty(true)
    fn()
  }
  const add = (kind: ChannelKind) =>
    change(() => {
      setRows([...rows, { key: `new${seq}`, kind, enabled: true, ...BLANK[kind] }])
      setSeq(seq + 1)
      setEnabled(true)
    })
  const submit = async (e: FormEvent) => {
    e.preventDefault()
    const channels = rows.map(({ key: _k, stored: _s, ...c }) => c)
    // Notifications are written in Bulgarian or English only (server/internal/notify/render.go).
    const r = await save(() => api.adminSaveNotifications({ enabled, lang: lang === 'bg' ? 'bg' : 'en', events, channels }))
    if (!r) return
    setRows(r.notifications.channels.map(toRow))
    setDirty(false)
  }
  return (
    <form className="card stack sec-card" onSubmit={(e) => void submit(e)}>
      <h3>{t('sec.nTitle')}</h3>
      <label className="check"><input type="checkbox" checked={enabled} onChange={(e) => change(() => setEnabled(e.target.checked))} /> {t('sec.nEnable')}</label>
      <p className="muted small-text">{t('sec.nPrivacy')}</p>

      <fieldset className="plain stack" disabled={!enabled}>
        <legend>{t('sec.nWhat')}</legend>
        {NOTIFY_EVENTS.map((k) => {
          const hint = HINTS[k]
          return (
            <label key={k} className="check top">
              <input type="checkbox" checked={events[k]} onChange={(e) => change(() => setEvents({ ...events, [k]: e.target.checked }))} />
              <span>{t(`sec.ev.${k}`)}{hint && <small className="muted">{t(hint)}</small>}</span>
            </label>
          )
        })}
      </fieldset>

      <h4>{t('sec.nWhere')}</h4>
      {rows.length === 0 && <p className="muted">{t('sec.nNone')}</p>}
      {rows.map((r) => (
        <ChannelRow
          key={r.key}
          row={r}
          live={n.channels.find((c) => c.id === r.id)}
          dirty={dirty}
          onChange={(p) => change(() => setRows(rows.map((x) => (x.key === r.key ? { ...x, ...p } : x))))}
          onRemove={() => change(() => setRows(rows.filter((x) => x.key !== r.key)))}
        />
      ))}
      <div className="row wrap">
        {(['email', 'ntfy', 'pushover', 'webhook'] as const).map((k) => (
          <button key={k} type="button" className="btn small" disabled={rows.length >= 10} onClick={() => add(k)}><Icon name="plus" size={16} /> {t(`sec.k.${k}`)}</button>
        ))}
      </div>
      <div><button className="btn primary" disabled={busy || !dirty}>{t('common.save')}</button></div>
    </form>
  )
}

function ChannelRow({ row, live, dirty, onChange, onRemove }: { row: Row; live?: NotifyChannel; dirty: boolean; onChange: (p: Partial<NotifyChannelInput>) => void; onRemove: () => void }) {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [testing, setTesting] = useState(false)
  const why = (msg: string) => {
    const m = channelErrorKey(msg)
    return m ? t(m.key, m.params) : msg
  }
  const test = async () => {
    setTesting(true)
    try {
      const r = await api.adminTestNotification(row.id!)
      if (r.ok) toast.success(t('sec.testOk'))
      else toast.error(t('sec.testFail', { e: why(r.error ?? '') }))
      await qc.invalidateQueries({ queryKey: KEY })
    } catch (e) {
      toast.error(errorMessage(e))
    } finally {
      setTesting(false)
    }
  }
  const text = (k: 'url' | 'user' | 'host' | 'username' | 'from' | 'to', label: TKey, extra: { required?: boolean; placeholder?: string; type?: string } = {}) => (
    <label className="field"><span>{t(label)}</span><input {...extra} value={row[k] ?? ''} onChange={(e) => onChange({ [k]: e.target.value })} autoComplete="off" spellCheck={false} /></label>
  )
  // a stored secret is never sent to the browser: untouched means keep, the cross removes it
  const secret = (k: ChannelSecret, label: TKey, required = false, placeholder = ''): ReactNode => {
    const kept = !!row.stored?.secrets.includes(k) && row[k] === undefined
    return (
      <div className="field">
        <label htmlFor={`${row.key}-${k}`}>{t(label)}</label>
        <div className="row nowrap">
          <input id={`${row.key}-${k}`} className="grow" type="password" autoComplete="new-password" required={required && !kept} placeholder={kept ? t('sec.stored') : placeholder} value={row[k] ?? ''} onChange={(e) => onChange({ [k]: e.target.value })} />
          {kept && !required && <button type="button" className="icon-btn" onClick={() => onChange({ [k]: '' })} aria-label={t('sec.clear')} title={t('sec.clear')}><Icon name="close" size={16} /></button>}
        </div>
      </div>
    )
  }
  return (
    <section className="channel stack" aria-label={t(`sec.k.${row.kind}`)}>
      <div className="row wrap channel-head">
        <strong>{t(`sec.k.${row.kind}`)}</strong>
        <label className="check"><input type="checkbox" checked={row.enabled} onChange={(e) => onChange({ enabled: e.target.checked })} /> {t('sec.chOn')}</label>
        <span className="grow" />
        {row.id && <button type="button" className="btn small" disabled={dirty || testing} title={dirty ? t('sec.testSaveFirst') : undefined} onClick={() => void test()}>{testing ? t('common.loading') : t('sec.test')}</button>}
        <button type="button" className="btn small danger" onClick={onRemove}>{t('common.remove')}</button>
      </div>
      {row.kind === 'ntfy' && (
        <>
          <div className="form-grid">{text('url', 'sec.f.ntfyUrl', { required: true, type: 'url', placeholder: 'https://ntfy.sh/...' })}{secret('token', 'sec.f.ntfyToken')}</div>
          <p className="muted small-text">{t('sec.ntfyHint')}</p>
        </>
      )}
      {row.kind === 'pushover' && <div className="form-grid">{secret('token', 'sec.f.poToken', true)}{text('user', 'sec.f.poUser', { required: true })}</div>}
      {row.kind === 'webhook' && (
        <>
          {text('url', 'sec.f.url', { required: true, placeholder: 'https://example.com/hook' })}
          <div className="form-grid">
            <label className="field"><span>{t('sec.f.method')}</span>
              <select value={row.method ?? 'POST'} onChange={(e) => onChange({ method: e.target.value as 'POST' | 'GET' })}><option value="POST">{t('sec.f.post')}</option><option value="GET">{t('sec.f.get')}</option></select>
            </label>
            {secret('header', 'sec.f.header', false, 'Authorization: Bearer ...')}
          </div>
          <p className="muted small-text">{t('sec.hookHint')}</p>
        </>
      )}
      {row.kind === 'email' && (
        <div className="form-grid">
          {text('host', 'sec.f.host', { required: true, placeholder: 'smtp.example.com' })}
          <label className="field"><span>{t('sec.f.security')}</span>
            <select
              value={row.security}
              onChange={(e) => {
                const security = e.target.value as 'starttls' | 'tls' | 'none'
                // follow the usual port as long as it was not changed by hand
                const usual = { starttls: 587, tls: 465, none: 25 }
                onChange({ security, ...(Object.values(usual).includes(row.port ?? 0) ? { port: usual[security] } : {}) })
              }}
            ><option value="starttls">STARTTLS</option><option value="tls">TLS</option><option value="none">{t('sec.f.none')}</option></select>
          </label>
          <label className="field"><span>{t('sec.f.port')}</span><input type="number" min={1} max={65535} required value={row.port ?? ''} onChange={(e) => onChange({ port: Number(e.target.value) })} /></label>
          {row.security !== 'none' && text('username', 'sec.f.username')}
          {row.security !== 'none' && secret('password', 'sec.f.password')}
          {text('from', 'sec.f.from', { required: true, placeholder: 'photorack@example.com' })}
          {text('to', 'sec.f.to', { required: true })}
        </div>
      )}
      {live?.lastError && live.lastErrorAt ? (
        <p className="form-error small-text">{t('sec.lastFail', { t: dateTime(live.lastErrorAt), e: why(live.lastError) })}</p>
      ) : live?.lastSentAt ? (
        <p className="muted small-text">{t('sec.lastOk', { t: dateTime(live.lastSentAt) })}</p>
      ) : null}
    </section>
  )
}
