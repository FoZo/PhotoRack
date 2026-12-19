import { useEffect, useMemo, useRef, useState } from 'react'
import { api } from '../api/api'
import { ApiError, errorMessage } from '../api/client'
import type { Vault } from '../api/types'
import { useI18n } from '../i18n'
import { copyText, downloadText } from '../lib/clipboard'
import { MIN_PASSWORD, normalizeRecoveryKey, passwordOk, passwordStrength, recoveryKeyComplete } from '../lib/vault'
import { useToast } from '../state/toast'
import { useMe } from '../state/auth'
import { loadPin } from '../lib/vaultPin'
import { PinSettings, PinUnlock } from './VaultPin'
import { Dialog } from './Dialog'
import { Icon } from './Icon'

/** Seconds left until `until` (ms timestamp), ticking every second; 0 when over or unset. */
export function useCountdown(until: number | null): number {
  const [now, setNow] = useState(() => Date.now())
  useEffect(() => {
    if (until === null) return
    setNow(Date.now())
    const id = setInterval(() => setNow(Date.now()), 500)
    return () => clearInterval(id)
  }, [until])
  return until === null ? 0 : Math.max(0, Math.ceil((until - now) / 1000))
}

export function PasswordMeter({ password }: { password: string }) {
  const { t } = useI18n()
  const s = passwordStrength(password)
  const labels = ['', t('vault.strength1'), t('vault.strength2'), t('vault.strength3'), t('vault.strength4')]
  return (
    <div className="pw-meter" role="status" aria-live="polite">
      <div className={`pw-bars s${s}`} aria-hidden="true">
        <span /><span /><span /><span />
      </div>
      <span className="muted small-text">
        {password.length === 0 ? t('vault.pwMin', { n: MIN_PASSWORD }) : password.length < MIN_PASSWORD ? t('vault.pwTooShort', { n: MIN_PASSWORD }) : labels[s]}
      </span>
    </div>
  )
}

/** Wrong password / rate limit handling shared by every dialog that sends a vault secret. */
function useSecretError() {
  const { t } = useI18n()
  const [error, setError] = useState<string | null>(null)
  const [until, setUntil] = useState<number | null>(null)
  const left = useCountdown(until)
  const fail = (e: unknown) => {
    if (e instanceof ApiError && (e.status === 429 || e.code === 'too_many_requests')) {
      setUntil(Date.now() + (e.retryAfter ?? 60) * 1000)
      setError(null)
    } else if (e instanceof ApiError && e.code === 'vault_bad_secret') setError(t('err.vault_bad_secret'))
    else setError(errorMessage(e))
  }
  const blocked = left > 0
  const message = blocked ? t('vault.tooMany', { s: left }) : error
  return { message, blocked, fail, clear: () => setError(null) }
}

interface UnlockProps {
  vault: Vault
  onClose: () => void
  onUnlocked: (v: Vault) => void
}

/** Asks for the vault password (or the recovery key) and unlocks the vault for this session. */
export function UnlockDialog({ vault, onClose, onUnlocked }: UnlockProps) {
  const { t } = useI18n()
  const userId = useMe().data?.user.id ?? 0
  const [mode, setMode] = useState<'password' | 'recovery' | 'pin'>(() => (loadPin(userId, vault.id) ? 'pin' : 'password'))
  const [pinNote, setPinNote] = useState<string | null>(null)
  const [value, setValue] = useState('')
  const [busy, setBusy] = useState(false)
  const err = useSecretError()
  const submit = async () => {
    if (!value || busy || err.blocked) return
    setBusy(true)
    err.clear()
    try {
      const v = await api.vaultUnlock(vault.id, mode === 'password' ? { password: value } : { recoveryKey: normalizeRecoveryKey(value) })
      setValue('')
      onUnlocked(v)
    } catch (e) {
      err.fail(e)
    } finally {
      setBusy(false)
    }
  }
  if (mode === 'pin') {
    return (
      <Dialog open onClose={onClose} title={t('vault.unlockTitle', { name: vault.name })}>
        <PinUnlock
          vault={vault}
          userId={userId}
          onUnlocked={onUnlocked}
          onGone={(why) => {
            setPinNote(why)
            setMode('password')
          }}
        />
        <div className="row between">
          <button type="button" className="link-btn" onClick={() => setMode('password')}>{t('vault.usePassword')}</button>
          <button type="button" className="btn" onClick={onClose}>{t('common.cancel')}</button>
        </div>
      </Dialog>
    )
  }
  const pinKind = loadPin(userId, vault.id)?.kind
  return (
    <Dialog open onClose={onClose} title={t('vault.unlockTitle', { name: vault.name })}>
      {pinNote && <p className="banner info">{pinNote}</p>}
      <form
        className="stack"
        onSubmit={(e) => {
          e.preventDefault()
          void submit()
        }}
      >
        <p className="muted">{mode === 'password' ? t('vault.unlockHint') : t('vault.unlockRecoveryHint')}</p>
        <label className="field">
          <span>{mode === 'password' ? t('vault.password') : t('vault.recoveryKey')}</span>
          <input
            type={mode === 'password' ? 'password' : 'text'}
            autoComplete={mode === 'password' ? 'current-password' : 'off'}
            spellCheck={false}
            className={mode === 'recovery' ? 'mono' : undefined}
            value={value}
            onChange={(e) => setValue(e.target.value)}
            autoFocus
            aria-invalid={!!err.message}
            aria-describedby="vault-unlock-err"
          />
        </label>
        <p id="vault-unlock-err" className="form-error" role="alert">{err.message}</p>
        <div className="row between">
          <button
            type="button"
            className="link-btn"
            onClick={() => {
              setMode(mode === 'password' ? 'recovery' : 'password')
              setValue('')
              err.clear()
            }}
          >
            {mode === 'password' ? t('vault.useRecovery') : t('vault.usePassword')}
          </button>
          {pinKind && (
            <button type="button" className="link-btn" onClick={() => setMode('pin')}>
              {pinKind === 'pattern' ? t('vaultpin.usePattern') : t('vaultpin.usePin')}
            </button>
          )}
          <div className="row">
            <button type="button" className="btn" onClick={onClose}>{t('common.cancel')}</button>
            <button type="submit" className="btn primary" disabled={!value || busy || err.blocked || (mode === 'recovery' && !recoveryKeyComplete(value))}>
              <Icon name="lock" size={16} /> {busy ? t('common.loading') : t('vault.unlock')}
            </button>
          </div>
        </div>
      </form>
    </Dialog>
  )
}

/** Shows a recovery key exactly once with copy/download and a mandatory acknowledgement. */
export function RecoveryKeyPanel({ keyValue, vaultName, saved, onSaved }: { keyValue: string; vaultName: string; saved: boolean; onSaved: (v: boolean) => void }) {
  const { t } = useI18n()
  const toast = useToast()
  return (
    <div className="stack">
      <p>{t('vault.keyIntro')}</p>
      <div className="recovery-key" aria-label={t('vault.recoveryKey')}>
        <code>{keyValue}</code>
      </div>
      <div className="row wrap">
        <button
          className="btn small"
          onClick={() => void copyText(keyValue).then((ok) => (ok ? toast.success(t('vault.keyCopied')) : toast.error(t('err.generic'))))}
        >
          <Icon name="copy" size={16} /> {t('common.copy')}
        </button>
        <button
          className="btn small"
          onClick={() => downloadText(`photorack-recovery-${vaultName.replace(/[^\w.-]+/g, '_')}.txt`, `PhotoRack vault recovery key\nVault: ${vaultName}\n\n${keyValue}\n\nKeep this file offline and private. Anyone with it can open the vault.\n`)}
        >
          <Icon name="download" size={16} /> {t('vault.keyDownload')}
        </button>
      </div>
      <p className="muted small-text">{t('vault.keyWarn')}</p>
      <label className="check">
        <input type="checkbox" checked={saved} onChange={(e) => onSaved(e.target.checked)} /> {t('vault.keySaved')}
      </label>
    </div>
  )
}

type CreateStep = 'info' | 'form' | 'key' | 'job'

interface CreateProps {
  folderPath: string
  folderName: string
  vaults: Vault[]
  onClose: () => void
  onCreated: (v: Vault) => void
}

/** Guided "lock this folder" flow: explanation, password, recovery key (once), encryption progress. */
export function CreateVaultDialog({ folderPath, folderName, vaults, onClose, onCreated }: CreateProps) {
  const { t } = useI18n()
  const [step, setStep] = useState<CreateStep>('info')
  const [ack, setAck] = useState(false)
  const [pw, setPw] = useState('')
  const [pw2, setPw2] = useState('')
  const [minutes, setMinutes] = useState(5)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [key, setKey] = useState('')
  const [saved, setSaved] = useState(false)
  const [vaultId, setVaultId] = useState<number | null>(null)
  const vault = vaults.find((v) => v.id === vaultId) ?? null
  const mismatch = pw2.length > 0 && pw !== pw2
  const valid = passwordOk(pw) && pw === pw2
  const doneRef = useRef(false)

  const create = async () => {
    if (!valid || busy) return
    setBusy(true)
    setError(null)
    try {
      const r = await api.vaultCreate(folderPath, pw, minutes)
      setKey(r.recoveryKey)
      setVaultId(r.vault.id)
      setPw('')
      setPw2('')
      onCreated(r.vault)
      setStep('key')
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }
  const afterKey = () => {
    setKey('')
    if (vault?.job && !vault.job.error) setStep('job')
    else onClose()
  }
  const job = vault?.job
  useEffect(() => {
    if (step === 'job' && vault && !vault.job && !doneRef.current) doneRef.current = true
  }, [step, vault])

  const title = step === 'key' ? t('vault.keyTitle') : step === 'job' ? t('vault.encrypting') : t('vault.createTitle', { name: folderName })
  // the recovery key exists only on this screen: it cannot be dismissed accidentally
  const closable = step !== 'key' || saved
  return (
    <Dialog
      open
      wide
      onClose={() => (closable ? (step === 'key' ? afterKey() : onClose()) : undefined)}
      title={title}
      footer={
        step === 'info' ? (
          <>
            <button className="btn" onClick={onClose}>{t('common.cancel')}</button>
            <button className="btn primary" disabled={!ack} onClick={() => setStep('form')}>{t('common.continue')}</button>
          </>
        ) : step === 'form' ? (
          <>
            <button className="btn" onClick={onClose} disabled={busy}>{t('common.cancel')}</button>
            <button className="btn primary" disabled={!valid || busy} onClick={() => void create()}>
              <Icon name="lock" size={16} /> {busy ? t('vault.creating') : t('vault.createBtn')}
            </button>
          </>
        ) : step === 'key' ? (
          <button className="btn primary" disabled={!saved} onClick={afterKey}>{t('common.continue')}</button>
        ) : (
          <button className="btn primary" disabled={!!job && !job.error} onClick={onClose}>{t('common.close')}</button>
        )
      }
    >
      {step === 'info' && (
        <div className="stack">
          <p>{t('vault.infoIntro')}</p>
          <ul className="vault-points">
            <li>{t('vault.infoEnc')}</li>
            <li>{t('vault.infoOwner')}</li>
            <li>{t('vault.infoNoDrop')}</li>
            <li>{t('vault.infoNoFeatures')}</li>
            <li>{t('vault.infoNoShare')}</li>
            <li>{t('vault.infoAutoLock')}</li>
          </ul>
          <p className="vault-danger"><Icon name="warn" size={18} /> {t('vault.infoLoss')}</p>
          <label className="check">
            <input type="checkbox" checked={ack} onChange={(e) => setAck(e.target.checked)} /> {t('vault.infoAck')}
          </label>
        </div>
      )}
      {step === 'form' && (
        <form
          className="stack"
          onSubmit={(e) => {
            e.preventDefault()
            void create()
          }}
        >
          <label className="field">
            <span>{t('vault.password')}</span>
            <input type="password" autoComplete="new-password" value={pw} onChange={(e) => setPw(e.target.value)} autoFocus />
          </label>
          <PasswordMeter password={pw} />
          <label className="field">
            <span>{t('vault.passwordConfirm')}</span>
            <input type="password" autoComplete="new-password" value={pw2} onChange={(e) => setPw2(e.target.value)} aria-invalid={mismatch} />
          </label>
          {mismatch && <p className="form-error" role="alert">{t('vault.pwMismatch')}</p>}
          <label className="field">
            <span>{t('vault.autoLock')}</span>
            <select value={minutes} onChange={(e) => setMinutes(Number(e.target.value))}>
              {[0, 1, 2, 5, 10, 15, 30, 60].map((m) => (
                <option key={m} value={m}>{m === 0 ? t('vault.onLeave') : t('vault.minutes', { n: m })}</option>
              ))}
            </select>
          </label>
          <p className="muted small-text">{t('vault.advice')}</p>
          {error && <p className="form-error" role="alert">{error}</p>}
          <button type="submit" hidden />
        </form>
      )}
      {step === 'key' && <RecoveryKeyPanel keyValue={key} vaultName={folderName} saved={saved} onSaved={setSaved} />}
      {step === 'job' && (
        <div className="stack">
          {job && !job.error ? (
            <>
              <p>{t('vault.encryptingText')}</p>
              <div className="progress" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(job.progress * 100)}>
                <div style={{ width: `${Math.round(job.progress * 100)}%` }} />
              </div>
              <small>{Math.round(job.progress * 100)}%</small>
            </>
          ) : job?.error ? (
            <p className="form-error" role="alert">{t('vault.jobFailed')}</p>
          ) : (
            <p><Icon name="check" size={18} /> {t('vault.encryptDone')}</p>
          )}
        </div>
      )}
    </Dialog>
  )
}

interface SettingsProps {
  vault: Vault
  onClose: () => void
  /** Called after the vault stopped existing as a vault (deleted or decrypted). */
  onGone: (what: 'deleted' | 'decrypted') => void
  onChanged: () => void
}

type Section = 'lock' | 'pin' | 'password' | 'key' | 'devices' | 'decrypt' | 'delete'

/** All vault management in one dialog; each section is a collapsible form. */
export function VaultSettingsDialog({ vault, onClose, onGone, onChanged }: SettingsProps) {
  const { t, dateTime } = useI18n()
  const toast = useToast()
  const me = useMe().data
  const [open, setOpen] = useState<Section | null>(null)
  const toggle = (s: Section) => setOpen(open === s ? null : s)
  const busyJob = !!vault.job && !vault.job.error
  const sec = (id: Section, title: string, body: React.ReactNode, danger = false) => (
    <section className={`vault-sec${danger ? ' danger' : ''}`}>
      <button className="vault-sec-head" aria-expanded={open === id} onClick={() => toggle(id)}>
        <strong>{title}</strong>
        <Icon name={open === id ? 'up' : 'down'} size={16} />
      </button>
      {open === id && <div className="vault-sec-body">{body}</div>}
    </section>
  )
  return (
    <Dialog open wide onClose={onClose} title={t('vault.settingsTitle', { name: vault.name })} footer={<button className="btn" onClick={onClose}>{t('common.close')}</button>}>
      <div className="stack">
        {vault.job && (
          <div className="stack" role="status">
            <strong>{vault.job.type === 'decrypt' ? t('vault.decrypting') : t('vault.encrypting')}</strong>
            {vault.job.error ? (
              <p className="form-error">{t('vault.jobFailed')}</p>
            ) : (
              <>
                <div className="progress" role="progressbar" aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(vault.job.progress * 100)}>
                  <div style={{ width: `${Math.round(vault.job.progress * 100)}%` }} />
                </div>
                <p className="muted small-text">{t('vault.readOnlyJob')}</p>
              </>
            )}
          </div>
        )}
        {sec('lock', t('vault.autoLock'), <AutoLockForm vault={vault} onChanged={() => { onChanged(); toast.success(t('common.saved')) }} />)}
        {sec('pin', t('vaultpin.title'), <PinSettings vault={vault} userId={me?.user.id ?? 0} onChanged={onChanged} />)}
        {sec('password', t('vault.changePassword'), <ChangePasswordForm vault={vault} onDone={() => { setOpen(null); toast.success(t('vault.passwordChanged')) }} />)}
        {sec('key', t('vault.rotateKey'), <RotateKeyForm vault={vault} />)}
        {sec(
          'devices',
          `${t('vault.devices')} (${vault.devices?.length ?? 0})`,
          <div className="stack">
            <p className="muted small-text">{t('vault.devicesHint')}</p>
            {(vault.devices ?? []).length === 0 && <p className="muted">{t('vault.noDevices')}</p>}
            {(vault.devices ?? []).map((d) => (
              <div key={d.id} className="row between vault-device">
                <div>
                  <strong>{d.name}</strong>
                  <div className="muted small-text">
                    {t('vault.deviceAdded', { when: dateTime(d.createdAt) })}
                    {d.lastUsedAt ? ` - ${t('vault.deviceUsed', { when: dateTime(d.lastUsedAt) })}` : ''}
                  </div>
                </div>
                <button
                  className="btn small danger"
                  onClick={() =>
                    void api
                      .vaultRevokeDevice(vault.id, d.id)
                      .then(() => {
                        toast.success(t('vault.deviceRevoked'))
                        onChanged()
                      })
                      .catch((e) => toast.error(errorMessage(e)))
                  }
                >
                  {t('vault.revoke')}
                </button>
              </div>
            ))}
          </div>,
        )}
        {sec('decrypt', t('vault.decryptTitle'), <PasswordAction vault={vault} text={t('vault.decryptText')} label={t('vault.decryptBtn')} disabled={busyJob} run={(pw) => api.vaultDecrypt(vault.id, pw).then(() => onChanged())} />)}
        {sec('delete', t('vault.deleteTitle'), <DeleteForm vault={vault} disabled={busyJob} onDone={() => onGone('deleted')} />, true)}
      </div>
    </Dialog>
  )
}

function AutoLockForm({ vault, onChanged }: { vault: Vault; onChanged: () => void }) {
  const { t } = useI18n()
  const [m, setM] = useState(vault.autoLockMinutes)
  const [err, setErr] = useState<string | null>(null)
  return (
    <form
      className="row wrap"
      onSubmit={(e) => {
        e.preventDefault()
        setErr(null)
        void api.vaultUpdate(vault.id, m).then(onChanged).catch((x) => setErr(errorMessage(x)))
      }}
    >
      <select value={m} onChange={(e) => setM(Number(e.target.value))} aria-label={t('vault.autoLock')}>
        {[0, 1, 2, 5, 10, 15, 30, 45, 60].map((n) => (
          <option key={n} value={n}>{n === 0 ? t('vault.onLeave') : t('vault.minutes', { n })}</option>
        ))}
      </select>
      <button className="btn primary small" type="submit" disabled={m === vault.autoLockMinutes}>{t('common.save')}</button>
      {err && <span className="form-error" role="alert">{err}</span>}
    </form>
  )
}

function ChangePasswordForm({ vault, onDone }: { vault: Vault; onDone: () => void }) {
  const { t } = useI18n()
  const [useKey, setUseKey] = useState(false)
  const [cur, setCur] = useState('')
  const [pw, setPw] = useState('')
  const [pw2, setPw2] = useState('')
  const [busy, setBusy] = useState(false)
  const err = useSecretError()
  const valid = !!cur && passwordOk(pw) && pw === pw2 && (!useKey || recoveryKeyComplete(cur))
  return (
    <form
      className="stack"
      onSubmit={(e) => {
        e.preventDefault()
        if (!valid || busy) return
        setBusy(true)
        err.clear()
        void api
          .vaultPassword(vault.id, useKey ? { recoveryKey: normalizeRecoveryKey(cur) } : { currentPassword: cur }, pw)
          .then(() => {
            setCur('')
            setPw('')
            setPw2('')
            onDone()
          })
          .catch(err.fail)
          .finally(() => setBusy(false))
      }}
    >
      <label className="field">
        <span>{useKey ? t('vault.recoveryKey') : t('vault.currentPassword')}</span>
        <input type={useKey ? 'text' : 'password'} className={useKey ? 'mono' : undefined} autoComplete="off" value={cur} onChange={(e) => setCur(e.target.value)} />
      </label>
      <button type="button" className="link-btn" onClick={() => { setUseKey(!useKey); setCur('') }}>
        {useKey ? t('vault.usePasswordInstead') : t('vault.useRecovery')}
      </button>
      <label className="field">
        <span>{t('vault.newPassword')}</span>
        <input type="password" autoComplete="new-password" value={pw} onChange={(e) => setPw(e.target.value)} />
      </label>
      <PasswordMeter password={pw} />
      <label className="field">
        <span>{t('vault.passwordConfirm')}</span>
        <input type="password" autoComplete="new-password" value={pw2} onChange={(e) => setPw2(e.target.value)} />
      </label>
      {pw2 && pw !== pw2 && <p className="form-error" role="alert">{t('vault.pwMismatch')}</p>}
      <p className="form-error" role="alert">{err.message}</p>
      <div className="row end"><button className="btn primary" type="submit" disabled={!valid || busy || err.blocked}>{t('vault.changePassword')}</button></div>
    </form>
  )
}

function RotateKeyForm({ vault }: { vault: Vault }) {
  const { t } = useI18n()
  const [pw, setPw] = useState('')
  const [key, setKey] = useState<string | null>(null)
  const [saved, setSaved] = useState(false)
  const [busy, setBusy] = useState(false)
  const err = useSecretError()
  if (key) {
    return (
      <div className="stack">
        <RecoveryKeyPanel keyValue={key} vaultName={vault.name} saved={saved} onSaved={setSaved} />
        <div className="row end">
          <button className="btn primary" disabled={!saved} onClick={() => { setKey(null); setSaved(false) }}>{t('common.done')}</button>
        </div>
      </div>
    )
  }
  return (
    <form
      className="stack"
      onSubmit={(e) => {
        e.preventDefault()
        if (!pw || busy) return
        setBusy(true)
        err.clear()
        void api
          .vaultRotateKey(vault.id, pw)
          .then((r) => {
            setPw('')
            setKey(r.recoveryKey)
          })
          .catch(err.fail)
          .finally(() => setBusy(false))
      }}
    >
      <p className="muted small-text">{t('vault.rotateText')}</p>
      <label className="field">
        <span>{t('vault.password')}</span>
        <input type="password" autoComplete="current-password" value={pw} onChange={(e) => setPw(e.target.value)} />
      </label>
      <p className="form-error" role="alert">{err.message}</p>
      <div className="row end"><button className="btn primary" type="submit" disabled={!pw || busy || err.blocked}>{t('vault.rotateBtn')}</button></div>
    </form>
  )
}

function PasswordAction({ text, label, disabled, run }: { vault: Vault; text: string; label: string; disabled?: boolean; run: (pw: string) => Promise<unknown> }) {
  const { t } = useI18n()
  const [pw, setPw] = useState('')
  const [busy, setBusy] = useState(false)
  const err = useSecretError()
  return (
    <form
      className="stack"
      onSubmit={(e) => {
        e.preventDefault()
        if (!pw || busy || disabled) return
        setBusy(true)
        err.clear()
        void run(pw)
          .then(() => setPw(''))
          .catch(err.fail)
          .finally(() => setBusy(false))
      }}
    >
      <p>{text}</p>
      <label className="field">
        <span>{t('vault.password')}</span>
        <input type="password" autoComplete="current-password" value={pw} onChange={(e) => setPw(e.target.value)} />
      </label>
      <p className="form-error" role="alert">{err.message}</p>
      <div className="row end"><button className="btn primary" type="submit" disabled={!pw || busy || disabled || err.blocked}>{label}</button></div>
    </form>
  )
}

function DeleteForm({ vault, disabled, onDone }: { vault: Vault; disabled?: boolean; onDone: () => void }) {
  const { t } = useI18n()
  const [name, setName] = useState('')
  const [pw, setPw] = useState('')
  const [busy, setBusy] = useState(false)
  const err = useSecretError()
  const ok = name === vault.name && !!pw
  return (
    <form
      className="stack"
      onSubmit={(e) => {
        e.preventDefault()
        if (!ok || busy || disabled) return
        setBusy(true)
        err.clear()
        void api
          .vaultDelete(vault.id, pw)
          .then(onDone)
          .catch(err.fail)
          .finally(() => setBusy(false))
      }}
    >
      <p className="vault-danger"><Icon name="warn" size={18} /> {t('vault.deleteText')}</p>
      <label className="field">
        <span>{t('vault.deleteTypeName', { name: vault.name })}</span>
        <input value={name} onChange={(e) => setName(e.target.value)} autoComplete="off" spellCheck={false} />
      </label>
      <label className="field">
        <span>{t('vault.password')}</span>
        <input type="password" autoComplete="current-password" value={pw} onChange={(e) => setPw(e.target.value)} />
      </label>
      <p className="form-error" role="alert">{err.message}</p>
      <div className="row end"><button className="btn danger solid" type="submit" disabled={!ok || busy || disabled || err.blocked}>{t('vault.deleteBtn')}</button></div>
    </form>
  )
}

/** Memoised helper so callers can pass a stable list. */
export function useVaultById(vaults: Vault[], id: number | null) {
  return useMemo(() => vaults.find((v) => v.id === id) ?? null, [vaults, id])
}
