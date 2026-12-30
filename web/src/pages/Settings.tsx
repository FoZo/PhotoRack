import { useMetaInfo } from '../state/features'
import { REPO_URL } from '../lib/release'
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { useEffect, useMemo, useState } from 'react'
import { Link, useSearchParams } from 'react-router-dom'
import { Icon } from '../components/Icon'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import { Dialog } from '../components/Dialog'
import { PageBar, Spinner } from '../components/common'
import { RecoveryCodes, TotpSetup, TwoStepSetup } from '../components/TotpSetup'
import { LANGS, langName, useI18n } from '../i18n'
import { ME_KEY, useFormats, useMe, useSettingsUpdate } from '../state/auth'
import { useDialogs } from '../state/confirm'
import { describeClient, parseClient, relativeTime } from '../lib/ua'
import { setDensity, useCompactNav, useDensity } from '../state/layout'
import { splitIps } from '../lib/ipList'
import { createPasskey, passkeyCancelled, passkeysUsable } from '../lib/webauthn'
import { useTheme } from '../state/theme'
import { ThemePicker } from '../components/ThemePicker'
import { useToast } from '../state/toast'
import type { AllowedIps, Settings } from '../api/types'

const TABS = [
  { key: 'account', icon: 'user' },
  { key: 'display', icon: 'sliders' },
  { key: 'formats', icon: 'camera' },
  { key: 'security', icon: 'shield' },
  { key: 'app', icon: 'info' },
] as const
type TabKey = (typeof TABS)[number]['key']

export function SettingsPage() {
  const { t } = useI18n()
  const [params, setParams] = useSearchParams()
  const acting = !!useMe().data?.actingBy
  const tab: TabKey = TABS.find((x) => x.key === params.get('tab'))?.key ?? 'account'
  const select = (k: TabKey) => setParams((p) => {
    const n = new URLSearchParams(p)
    if (k === 'account') n.delete('tab')
    else n.set('tab', k)
    return n
  }, { replace: true })
  return (
    <div className="page scroll">
      <PageBar title={t('nav.settings')} />
      <div className="tabs" role="tablist" aria-label={t('nav.settings')}>
        {TABS.map((x) => (
          <button
            key={x.key}
            id={`settings-tab-${x.key}`}
            role="tab"
            aria-selected={tab === x.key}
            aria-controls="settings-panel"
            className={tab === x.key ? 'active' : ''}
            onClick={() => select(x.key)}
          >
            <Icon name={x.icon} size={16} /> {t(`settings.tab.${x.key}`)}
          </button>
        ))}
      </div>
      <div className="settings" id="settings-panel" role="tabpanel" aria-labelledby={`settings-tab-${tab}`}>
        {tab === 'account' && <ProfileSection />}
        {tab === 'display' && (
          <>
            <AppearanceSection />
            <PreferencesSection />
          </>
        )}
        {tab === 'formats' && <VisibilitySection />}
        {tab === 'security' && acting && (
          <>
            <section className="card"><p>{t('acting.security')}</p></section>
            <PrivacySection />
          </>
        )}
        {tab === 'security' && !acting && (
          <>
            <PasswordSection />
            <TwoFactorSection />
            <PasskeysSection />
            <AllowedIpsSection />
            <SessionsSection />
            <PrivacySection />
          </>
        )}
        {tab === 'app' && (
          <>
            <AboutSection />
            <AppSection />
          </>
        )}
      </div>
    </div>
  )
}

function ProfileSection() {
  const { t } = useI18n()
  const me = useMe().data
  if (!me) return null
  return (
    <section className="card stack">
      <h2>{t('settings.profile')}</h2>
      <dl className="kv">
        <dt>{t('common.username')}</dt><dd>{me.user.username}</dd>
        <dt>{t('settings.displayName')}</dt><dd>{me.user.displayName || '-'}</dd>
        <dt>{t('settings.role')}</dt><dd>{me.user.isAdmin ? t('settings.admin') : t('settings.user')}</dd>
        <dt>{t('settings.storage')}</dt>
        <dd>{(me.user.usedBytes / 1048576).toFixed(0)} MB{me.user.quotaBytes ? ` / ${(me.user.quotaBytes / 1048576).toFixed(0)} MB` : ''}</dd>
      </dl>
    </section>
  )
}

function AppearanceSection() {
  const { t } = useI18n()
  const theme = useTheme()
  const density = useDensity()
  const user = useMe().data?.user
  const nav = useCompactNav(user?.id)
  return (
    <section className="card stack">
      <h2>{t('settings.appearance')}</h2>
      <label className="field">
        <span>{t('settings.theme')}</span>
        <select value={theme.mode} onChange={(e) => theme.setMode(e.target.value as 'system' | 'light' | 'dark')}>
          <option value="system">{t('theme.system')}</option>
          <option value="light">{t('theme.light')}</option>
          <option value="dark">{t('theme.dark')}</option>
        </select>
      </label>
      <ThemePicker />
      <label className="check">
        <input type="checkbox" checked={density === 'compact'} onChange={(e) => setDensity(e.target.checked ? 'compact' : 'comfortable')} /> {t('settings.compactDensity')}
      </label>
      <p className="muted small-text">{t('settings.compactDensityHint')}</p>
      {!nav.drawer && (
        <label className="check">
          <input type="checkbox" checked={nav.compact} onChange={() => nav.toggle()} /> {t('settings.compactNav')}
        </label>
      )}
    </section>
  )
}

function PreferencesSection() {
  const { t, lang, setLang } = useI18n()
  const me = useMe().data
  const update = useSettingsUpdate()
  const toast = useToast()
  const [backup, setBackup] = useState(me?.settings.backupFolder ?? '')
  useEffect(() => setBackup(me?.settings.backupFolder ?? ''), [me?.settings.backupFolder])
  if (!me) return null
  const s = me.settings
  const save = async (p: Partial<Settings>) => {
    try {
      await update(p)
      toast.success(t('common.saved'))
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <section className="card stack">
      <h2>{t('settings.preferences')}</h2>
      <label className="field">
        <span>{t('settings.language')}</span>
        <select value={lang} onChange={(e) => { const l = e.target.value; setLang(l); void save({ language: l }) }}>
          {LANGS.map((l) => <option key={l} value={l}>{langName(l)}</option>)}
        </select>
        <small className="muted">{t('settings.languageHelp')} <a href="https://github.com/FoZo/PhotoRack/blob/main/docs/TRANSLATING.md" target="_blank" rel="noreferrer">{t('settings.languageHelpLink')}</a></small>
      </label>
      <label className="field">
        <span>{t('settings.defaultView')}</span>
        <select value={s.defaultView} onChange={(e) => void save({ defaultView: e.target.value as Settings['defaultView'] })}>
          <option value="timeline">{t('nav.timeline')}</option>
          <option value="folders">{t('nav.folders')}</option>
        </select>
      </label>
      <form className="row end wrap" onSubmit={(e) => { e.preventDefault(); void save({ backupFolder: backup.trim() }) }}>
        <label className="field grow">
          <span>{t('settings.backupFolder')}</span>
          <input value={backup} onChange={(e) => setBackup(e.target.value)} />
        </label>
        <button className="btn" disabled={backup.trim() === s.backupFolder}>{t('common.save')}</button>
      </form>
      <p className="muted small-text">{t('settings.backupHint')}</p>
      <fieldset className="plain stack">
        <legend>{t('settings.rawPairs')}</legend>
        <p className="muted small-text">{t('settings.rawPairsHint')}</p>
        {(['jpeg', 'raw', 'both'] as const).map((v) => (
          <label key={v} className="check">
            <input type="radio" name="rawPairs" checked={s.rawPairs === v} onChange={() => void save({ rawPairs: v })} /> {t(`settings.rawPairs.${v}`)}
          </label>
        ))}
      </fieldset>
    </section>
  )
}

function VisibilitySection() {
  const { t } = useI18n()
  const me = useMe().data
  const formats = useFormats()
  const update = useSettingsUpdate()
  const toast = useToast()
  const cats = useMemo(() => formats.data?.categories ?? [], [formats.data])
  const all = useMemo(() => cats.flatMap((c) => c.extensions), [cats])
  const [sel, setSel] = useState<Set<string>>(new Set())
  const current = me?.settings.visibleExtensions
  useEffect(() => setSel(new Set(current ?? all)), [current, all])
  if (!me || formats.isLoading) return <Spinner />
  const byKey = (k: string) => cats.find((c) => c.key === k)?.extensions ?? []
  const toggle = (ext: string) =>
    setSel((s) => {
      const n = new Set(s)
      if (n.has(ext)) n.delete(ext)
      else n.add(ext)
      return n
    })
  const toggleCat = (k: string) => {
    const ex = byKey(k)
    const full = ex.every((e) => sel.has(e))
    setSel((s) => {
      const n = new Set(s)
      for (const e of ex) {
        if (full) n.delete(e)
        else n.add(e)
      }
      return n
    })
  }
  const presets: { label: string; exts: string[] }[] = [
    { label: t('vis.presetAll'), exts: all },
    { label: t('vis.presetJpeg'), exts: ['jpg', 'jpeg'].filter((e) => all.includes(e)) },
    { label: t('vis.presetNoRaw'), exts: [...byKey('image'), ...byKey('video')] },
    { label: t('vis.presetPhotos'), exts: [...byKey('image'), ...byKey('raw')] },
    { label: t('vis.presetVideos'), exts: byKey('video') },
  ]
  const save = async () => {
    const list = all.filter((e) => sel.has(e))
    try {
      await update({ visibleExtensions: list.length === all.length ? null : list })
      toast.success(t('common.saved'))
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <section className="card stack">
      <h2>{t('vis.title')}</h2>
      <p className="muted">{t('vis.hint')}</p>
      <div className="row wrap">
        {presets.map((p) => (
          <button key={p.label} className="chip" onClick={() => setSel(new Set(p.exts))}>{p.label}</button>
        ))}
      </div>
      {cats.map((c) => {
        const n = c.extensions.filter((e) => sel.has(e)).length
        return (
          <fieldset key={c.key} className="ext-group">
            <legend>
              <label className="check">
                <input
                  type="checkbox"
                  checked={n === c.extensions.length}
                  ref={(el) => { if (el) el.indeterminate = n > 0 && n < c.extensions.length }}
                  onChange={() => toggleCat(c.key)}
                />
                <strong>{t(`vis.cat.${c.key}`)}</strong>
              </label>
            </legend>
            <div className="ext-list">
              {c.extensions.map((e) => (
                <label key={e} className="check ext"><input type="checkbox" checked={sel.has(e)} onChange={() => toggle(e)} /> {e}</label>
              ))}
            </div>
          </fieldset>
        )
      })}
      <div><button className="btn primary" onClick={() => void save()}>{t('common.save')}</button></div>
    </section>
  )
}

function PasswordSection() {
  const { t } = useI18n()
  const toast = useToast()
  const [cur, setCur] = useState('')
  const [next, setNext] = useState('')
  const [rep, setRep] = useState('')
  const [err, setErr] = useState('')
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setErr('')
    if (next.length < 10) return setErr(t('settings.pwShort'))
    if (next !== rep) return setErr(t('settings.pwMismatch'))
    try {
      await api.changePassword(cur, next)
      toast.success(t('settings.pwChanged'))
      setCur(''); setNext(''); setRep('')
    } catch (e2) {
      setErr(errorMessage(e2))
    }
  }
  return (
    <form className="card stack" onSubmit={submit}>
      <h2>{t('settings.changePassword')}</h2>
      <label className="field"><span>{t('settings.currentPassword')}</span><input type="password" value={cur} onChange={(e) => setCur(e.target.value)} autoComplete="current-password" required /></label>
      <label className="field"><span>{t('settings.newPassword')}</span><input type="password" value={next} onChange={(e) => setNext(e.target.value)} autoComplete="new-password" minLength={10} required /></label>
      <label className="field"><span>{t('settings.repeatPassword')}</span><input type="password" value={rep} onChange={(e) => setRep(e.target.value)} autoComplete="new-password" required /></label>
      {err && <p className="form-error" role="alert">{err}</p>}
      <div><button className="btn primary">{t('settings.changePassword')}</button></div>
    </form>
  )
}

/** Restricts the own account to chosen addresses. */
function AllowedIpsSection() {
  const q = useQuery({ queryKey: ['allowed-ips'], queryFn: api.allowedIps, retry: false })
  return q.data ? <AllowedIpsForm s={q.data} /> : null
}

function AllowedIpsForm({ s }: { s: AllowedIps }) {
  const { t } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const [text, setText] = useState(s.allowedIps.join('\n'))
  const [pw, setPw] = useState('')
  const [err, setErr] = useState('')
  const [busy, setBusy] = useState(false)
  const list = splitIps(text)
  const dirty = list.join() !== s.allowedIps.join()
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setErr('')
    setBusy(true)
    try {
      const r = await api.saveAllowedIps(pw, list)
      qc.setQueryData(['allowed-ips'], r)
      setText(r.allowedIps.join('\n'))
      setPw('')
      toast.success(t('common.saved'))
    } catch (e2) {
      setErr(e2 instanceof ApiError && e2.code === 'forbidden' ? t('public.wrongPassword') : errorMessage(e2))
    } finally {
      setBusy(false)
    }
  }
  return (
    <form className="card stack sec-card" onSubmit={(e) => void submit(e)}>
      <h2>{t('ips.title')}</h2>
      <p className="muted small-text">{t('ips.hint')}</p>
      <textarea className="code-input" aria-label={t('ips.title')} rows={Math.min(10, Math.max(3, text.split('\n').length))} value={text} placeholder={t('ips.everywhere')} onChange={(e) => setText(e.target.value)} spellCheck={false} />
      <div className="row wrap">
        <span className="muted small-text">{t('sec.yourIp', { ip: s.yourIp })}</span>
        {!list.includes(s.yourIp) && <button type="button" className="btn small" onClick={() => setText([...list, s.yourIp].join('\n'))}>{t('ips.addMine')}</button>}
      </div>
      <p className="muted small-text">{t('ips.dynamic')}</p>
      {dirty && <label className="field"><span>{t('settings.currentPassword')}</span><input type="password" value={pw} onChange={(e) => setPw(e.target.value)} autoComplete="current-password" required /></label>}
      {err && <p className="form-error" role="alert">{err}</p>}
      <div><button className="btn primary" disabled={!dirty || busy}>{t('common.save')}</button></div>
    </form>
  )
}

function TwoFactorSection() {
  const { t } = useI18n()
  const me = useMe().data
  const qc = useQueryClient()
  const info = useQuery({ queryKey: ['meta-info'], queryFn: api.info, staleTime: Infinity })
  const [mode, setMode] = useState<null | 'setup' | 'disable' | 'regen'>(null)
  const [codes, setCodes] = useState<string[] | null>(null)
  if (!me) return null
  const byMail = me.user.mfaEmail ?? ''
  const enabled = me.user.totpEnabled || byMail !== ''
  const close = () => { setMode(null); setCodes(null); void qc.invalidateQueries({ queryKey: ME_KEY }) }
  return (
    <section className="card stack">
      <h2>{t('settings.twoFactor')}</h2>
      <p>{byMail ? t('twostep.onEmail', { addr: byMail }) : enabled ? t('settings.twoFactorOn') : t('settings.twoFactorOff')}</p>
      <div className="row wrap">
        {!enabled && <button className="btn primary" onClick={() => setMode('setup')}>{t('settings.enable2fa')}</button>}
        {enabled && <button className="btn" onClick={() => setMode('regen')}>{t('settings.regenCodes')}</button>}
        {enabled && !info.data?.require2fa && <button className="btn danger" onClick={() => setMode('disable')}>{t('settings.disable2fa')}</button>}
      </div>
      <Dialog open={mode === 'setup'} onClose={close} title={t('settings.enable2fa')} wide>
        {mode === 'setup' && <TwoStepSetup onDone={close} />}
      </Dialog>
      <Dialog open={mode === 'disable' || mode === 'regen'} onClose={close} title={mode === 'regen' ? t('settings.regenCodes') : t('settings.disable2fa')}>
        {(mode === 'disable' || mode === 'regen') && (codes ? <><RecoveryCodes codes={codes} /><div className="row end"><button className="btn primary" onClick={close}>{t('totp.done')}</button></div></> : <PasswordCode mode={mode} byMail={byMail !== ''} onDone={(c) => (c ? setCodes(c) : close())} />)}
      </Dialog>
    </section>
  )
}

function PasskeysSection() {
  const { t, locale } = useI18n()
  const me = useMe().data
  const toast = useToast()
  const { confirm, prompt } = useDialogs()
  const q = useQuery({ queryKey: ['passkeys'], queryFn: api.passkeys })
  const [adding, setAdding] = useState(false)
  if (!me || !q.data) return null
  const info = q.data.info
  const usable = info.available && passkeysUsable(info.rpId)
  const rename = async (id: number, name: string) => {
    const v = await prompt({ title: t('passkey.rename'), label: t('passkey.name'), initial: name })
    if (!v?.trim()) return
    try {
      await api.passkeyRename(id, v.trim())
      void q.refetch()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const remove = async (id: number, name: string) => {
    if (!(await confirm({ title: t('passkey.remove'), message: t('passkey.removeMsg', { name }), danger: true, confirmLabel: t('passkey.remove') }))) return
    try {
      await api.passkeyDelete(id)
      void q.refetch()
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <section className="card stack">
      <h2>{t('passkey.title')}</h2>
      <p>{t('passkey.intro')}</p>
      {!info.available ? (
        <p className="banner info"><Icon name="info" size={18} /> {t('passkey.needsHttps')}</p>
      ) : !usable ? (
        <p className="banner info"><Icon name="info" size={18} /> {t('passkey.otherAddress', { origin: info.origin ?? '' })}</p>
      ) : null}
      {q.data.passkeys.length > 0 && (
        <ul className="list">
          {q.data.passkeys.map((p) => (
            <li key={p.id}>
              <Icon name="key" size={20} />
              <div className="grow">
                <strong>{p.name || t('passkey.unnamed')}</strong>
                <div className="muted small-text">
                  {t('passkey.added', { when: relativeTime(p.createdAt, Date.now(), locale) })}
                  {p.lastUsedAt ? ` · ${t('passkey.used', { when: relativeTime(p.lastUsedAt, Date.now(), locale) })}` : ''}
                  {p.synced ? ` · ${t('passkey.synced')}` : ''}
                </div>
              </div>
              <button className="btn small" onClick={() => void rename(p.id, p.name)}>{t('passkey.rename')}</button>
              <button className="btn small danger" onClick={() => void remove(p.id, p.name)}>{t('passkey.remove')}</button>
            </li>
          ))}
        </ul>
      )}
      {usable && (
        <div className="row wrap">
          <button className="btn primary" onClick={() => setAdding(true)}><Icon name="plus" size={16} /> {t('passkey.add')}</button>
        </div>
      )}
      <Dialog open={adding} onClose={() => setAdding(false)} title={t('passkey.add')}>
        {adding && (
          <AddPasskey
            byMail={(me.user.mfaEmail ?? '') !== ''}
            needsCode={me.user.totpEnabled || (me.user.mfaEmail ?? '') !== ''}
            onDone={() => {
              setAdding(false)
              void q.refetch()
              toast.success(t('passkey.addedOk'))
            }}
          />
        )}
      </Dialog>
    </section>
  )
}

/** Adding a passkey: the password (and the second step's code), a name, then the device's window. */
function AddPasskey({ needsCode, byMail, onDone }: { needsCode: boolean; byMail: boolean; onDone: () => void }) {
  const { t } = useI18n()
  const [password, setPassword] = useState('')
  const [code, setCode] = useState('')
  const [name, setName] = useState('')
  const [err, setErr] = useState('')
  const [sent, setSent] = useState('')
  const [busy, setBusy] = useState(false)
  const sendCode = async () => {
    setErr('')
    try {
      setSent(t('twostep.sent', { addr: (await api.emailMfaSend()).sentTo }))
    } catch (e) {
      setErr(errorMessage(e))
    }
  }
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setErr('')
    setBusy(true)
    try {
      const options = await api.passkeyRegisterBegin(password, code.trim())
      const cred = await createPasskey(options)
      await api.passkeyRegisterFinish(name.trim(), cred)
      onDone()
    } catch (e2) {
      if (passkeyCancelled(e2)) setErr(t('passkey.cancelled'))
      else setErr(errorMessage(e2))
    } finally {
      setBusy(false)
    }
  }
  return (
    <form className="stack" onSubmit={submit}>
      <p>{t('passkey.addIntro')}</p>
      <label className="field"><span>{t('passkey.name')}</span><input value={name} onChange={(e) => setName(e.target.value)} placeholder={t('passkey.namePlaceholder')} maxLength={60} /></label>
      <label className="field"><span>{t('common.password')}</span><input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required autoFocus /></label>
      {needsCode && (
        <>
          <label className="field"><span>{t('totp.enterCode')}</span><input value={code} onChange={(e) => setCode(e.target.value)} autoComplete="one-time-code" required /></label>
          {byMail && (
            <div className="row wrap">
              <button type="button" className="btn small" onClick={() => void sendCode()}>{t('twostep.sendCode')}</button>
              {sent && <span className="muted small-text">{sent}</span>}
            </div>
          )}
        </>
      )}
      {err && <p className="form-error" role="alert">{err}</p>}
      <div className="row end"><button className="btn primary" disabled={busy || !password}>{t('passkey.create')}</button></div>
    </form>
  )
}

function PasswordCode({ mode, byMail, onDone }: { mode: 'disable' | 'regen'; byMail: boolean; onDone: (codes?: string[]) => void }) {
  const { t } = useI18n()
  const { confirm } = useDialogs()
  const [password, setPassword] = useState('')
  const [code, setCode] = useState('')
  const [err, setErr] = useState('')
  const [sent, setSent] = useState('')
  const sendCode = async () => {
    setErr('')
    try {
      setSent(t('twostep.sent', { addr: (await api.emailMfaSend()).sentTo }))
    } catch (e) {
      setErr(errorMessage(e))
    }
  }
  const submit = async (e: React.FormEvent) => {
    e.preventDefault()
    setErr('')
    try {
      if (mode === 'disable') {
        if (!(await confirm({ title: t('settings.disable2fa'), message: t('settings.disable2faMsg'), danger: true, confirmLabel: t('settings.disable2fa') }))) return
        await api.totpDisable(password, code.trim())
        onDone()
      } else onDone((await api.totpRecovery(password, code.trim())).recoveryCodes)
    } catch (e2) {
      setErr(errorMessage(e2))
    }
  }
  return (
    <form className="stack" onSubmit={submit}>
      <label className="field"><span>{t('common.password')}</span><input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required autoFocus /></label>
      <label className="field"><span>{t('totp.enterCode')}</span><input value={code} onChange={(e) => setCode(e.target.value)} autoComplete="one-time-code" required /></label>
      {byMail && (
        <div className="row wrap">
          <button type="button" className="btn small" onClick={() => void sendCode()}>{t('twostep.sendCode')}</button>
          {sent && <span className="muted small-text">{sent}</span>}
        </div>
      )}
      {err && <p className="form-error" role="alert">{err}</p>}
      <div className="row end"><button className={`btn ${mode === 'disable' ? 'danger' : 'primary'}`}>{t('common.confirm')}</button></div>
    </form>
  )
}

function AppSection() {
  const { t } = useI18n()
  return (
    <section className="card stack">
      <h2>{t('app.page.title')}</h2>
      <p className="muted">{t('app.page.intro')}</p>
      <div><Link className="btn" to="/app"><Icon name="download" size={16} /> {t('nav.getApp')}</Link></div>
    </section>
  )
}

function AboutSection() {
  const { t, dateTime } = useI18n()
  const info = useMetaInfo()
  const i = info.data
  return (
    <section className="card stack">
      <h2>{t('settings.about')}</h2>
      <p>{t('settings.aboutText', { v: i?.version ?? '...' })}</p>
      <dl className="kv">
        <dt>{t('upd.installed')}</dt><dd>{i?.version ?? '-'}</dd>
        <dt>{t('upd.commit')}</dt><dd>{i?.commit || '-'}</dd>
        <dt>{t('upd.built')}</dt><dd>{i?.buildDate ? dateTime(i.buildDate) : '-'}</dd>
      </dl>
      <p className="muted small-text"><a href={REPO_URL} target="_blank" rel="noopener noreferrer">{REPO_URL}</a> - AGPL-3.0</p>
    </section>
  )
}

function SessionsSection() {
  const { t, dateTime, locale } = useI18n()
  const toast = useToast()
  const qc = useQueryClient()
  const { confirm } = useDialogs()
  const q = useQuery({ queryKey: ['sessions'], queryFn: api.sessions })
  const [now, setNow] = useState(() => Date.now())
  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 30_000)
    return () => clearInterval(id)
  }, [])
  const tr = {
    app: (device: string) => t('sess.app', { device }),
    appNoDevice: t('sess.appNoDevice'),
    api: t('sess.api'),
    browserOn: (browser: string, os: string) => t('sess.browserOn', { browser, os }),
    browser: (browser: string) => browser,
  }
  const sessions = [...(q.data ?? [])].sort((a, b) => Number(b.current) - Number(a.current) || new Date(b.lastSeenAt).getTime() - new Date(a.lastSeenAt).getTime())
  const others = sessions.filter((x) => !x.current).length
  const revoke = async (id: string | number) => {
    if (!(await confirm({ title: t('settings.revokeTitle'), message: t('settings.revokeMsg'), danger: true, confirmLabel: t('settings.revoke') }))) return
    try {
      await api.revokeSession(id)
      void qc.invalidateQueries({ queryKey: ['sessions'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  const revokeOthers = async () => {
    if (!(await confirm({ title: t('sess.revokeOthersTitle'), message: t('sess.revokeOthersMsg', { n: others }), danger: true, confirmLabel: t('sess.revokeOthers') }))) return
    try {
      const r = await api.revokeOtherSessions()
      toast.success(t('sess.revokedN', { n: r.revoked }))
      void qc.invalidateQueries({ queryKey: ['sessions'] })
    } catch (e) {
      toast.error(errorMessage(e))
    }
  }
  return (
    <section className="card stack">
      <div className="row between wrap">
        <h2>{t('settings.sessions')}</h2>
        {others > 0 && <button className="btn small danger" onClick={() => void revokeOthers()}>{t('sess.revokeOthers')}</button>}
      </div>
      {q.isLoading ? <Spinner /> : (
        <ul className="list sessions">
          {sessions.map((s) => {
            const c = parseClient(s.client, s.userAgent, s.deviceName)
            return (
              <li key={s.id}>
                <Icon name={c.kind === 'app' ? 'camera' : c.kind === 'api' ? 'external' : 'globe'} size={22} />
                <div className="grow">
                  <strong>{describeClient(c, tr)}</strong> {s.current && <span className="badge">{t('settings.thisDevice')}</span>}
                  <div className="muted small-text">
                    {s.ip ? `IP ${s.ip} - ` : ''}{t('sess.created', { when: dateTime(s.createdAt) })}
                  </div>
                  <div className="muted small-text" title={dateTime(s.lastSeenAt)}>{t('settings.lastSeen')}: {s.current ? t('sess.now') : relativeTime(s.lastSeenAt, now, locale)}</div>
                </div>
                {!s.current && <button className="btn small danger" onClick={() => void revoke(s.id)}>{t('settings.revoke')}</button>}
              </li>
            )
          })}
        </ul>
      )}
    </section>
  )
}

function PrivacySection() {
  const { t } = useI18n()
  const me = useMe().data
  const qc = useQueryClient()
  const q = useQuery({ queryKey: ['privacy'], queryFn: api.privacy })
  const [setup, setSetup] = useState(false)
  if (!me) return null
  const u = me.user
  const close = () => {
    setSetup(false)
    void qc.invalidateQueries({ queryKey: ME_KEY })
    void qc.invalidateQueries({ queryKey: ['privacy'] })
  }
  return (
    <section className="card stack">
      <h2>{t('priv.title')}</h2>
      <p>{t('priv.intro')}</p>
      {u.fullAccess && !u.fullAccessActive && (
        <div className="banner warn" role="alert">
          <Icon name="warn" size={18} />
          <div className="grow">
            <strong>{t('priv.inactiveTitle')}</strong>
            <p className="small-text">{t('fa.how')}</p>
          </div>
          {!u.mfaEmail && <button className="btn small primary" onClick={() => setSetup(true)}>{t('priv.setup2fa')}</button>}
        </div>
      )}
      {u.fullAccessActive && <p className="banner info"><Icon name="shield" size={18} /> {t('priv.youActive')}</p>}
      {q.isLoading ? (
        <Spinner />
      ) : (q.data?.fullAccessUsers ?? []).length === 0 ? (
        <p className="muted">{t('priv.none')}</p>
      ) : (
        <ul className="list">
          {(q.data?.fullAccessUsers ?? []).map((x) => (
            <li key={x.id}>
              <Icon name="user" size={20} />
              <div className="grow">
                <strong>{x.displayName || x.username}</strong> <span className="muted small-text">({x.username})</span>
                {x.id === u.id && <span className="badge">{t('priv.you')}</span>}
              </div>
              <span className={`badge${x.active ? ' ok' : ''}`}>{x.active ? t('priv.active') : t('priv.inactive')}</span>
            </li>
          ))}
        </ul>
      )}
      <Dialog open={setup} onClose={close} title={t('settings.enable2fa')} wide>
        {setup && <TotpSetup onDone={close} />}
      </Dialog>
    </section>
  )
}
