import { useState } from 'react'
import { api } from '../api/api'
import { errorMessage } from '../api/client'
import { useI18n } from '../i18n'
import { copyText, downloadText } from '../lib/clipboard'
import { useFeatures } from '../state/features'
import { useToast } from '../state/toast'
import { Icon } from './Icon'

export function RecoveryCodes({ codes }: { codes: string[] }) {
  const { t } = useI18n()
  const toast = useToast()
  return (
    <div className="stack">
      <p>{t('totp.saveCodes')}</p>
      <ul className="codes" aria-label={t('totp.recoveryCodes')}>
        {codes.map((c) => (
          <li key={c}>{c}</li>
        ))}
      </ul>
      <div className="row">
        <button className="btn" onClick={async () => ((await copyText(codes.join('\n'))) ? toast.success(t('common.copied')) : toast.error(t('common.copyFailed')))}>
          <Icon name="copy" size={16} /> {t('share.copy')}
        </button>
        <button className="btn" onClick={() => downloadText('photorack-recovery-codes.txt', `PhotoRack recovery codes\n\n${codes.join('\n')}\n`)}>
          <Icon name="download" size={16} /> {t('totp.downloadTxt')}
        </button>
      </div>
    </div>
  )
}

/** Three step TOTP enrollment: confirm password, scan QR + verify code, show recovery codes. */
export function TotpSetup({ onDone }: { onDone: () => void }) {
  const { t } = useI18n()
  const [step, setStep] = useState<'password' | 'verify' | 'codes'>('password')
  const [password, setPassword] = useState('')
  const [code, setCode] = useState('')
  const [setup, setSetup] = useState<{ secret: string; qrPng: string } | null>(null)
  const [codes, setCodes] = useState<string[]>([])
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  const start = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      setSetup(await api.totpSetup(password))
      setStep('verify')
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }
  const verify = async (e: React.FormEvent) => {
    e.preventDefault()
    setBusy(true)
    setError('')
    try {
      setCodes((await api.totpEnable(code.trim())).recoveryCodes)
      setStep('codes')
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }

  if (step === 'password')
    return (
      <form className="stack" onSubmit={start}>
        <p>{t('totp.intro')}</p>
        <label className="field">
          <span>{t('totp.confirmPassword')}</span>
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required autoFocus />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div><button className="btn primary" disabled={busy || !password}>{t('common.next')}</button></div>
      </form>
    )
  if (step === 'verify' && setup)
    return (
      <form className="stack" onSubmit={verify}>
        <p>{t('totp.scan')}</p>
        <img className="qr" src={setup.qrPng} alt={t('totp.qrAlt')} width={200} height={200} />
        <p className="small-text">{t('totp.manual')} <code className="mono">{setup.secret}</code></p>
        <label className="field">
          <span>{t('totp.enterCode')}</span>
          <input value={code} onChange={(e) => setCode(e.target.value)} inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} required autoFocus />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div><button className="btn primary" disabled={busy || code.length !== 6}>{t('totp.enable')}</button></div>
      </form>
    )
  return (
    <div className="stack">
      <RecoveryCodes codes={codes} />
      <div>
        <button className="btn primary" onClick={onDone}>{t('totp.done')}</button>
      </div>
    </div>
  )
}

/**
 * Two-step verification setup: the authenticator app or, when the server can send mail, codes by
 * e-mail (one of the two). Full access needs the app, so `appOnly` skips the choice.
 */
export function TwoStepSetup({ onDone, appOnly = false }: { onDone: () => void; appOnly?: boolean }) {
  const { t } = useI18n()
  const { emailCodes } = useFeatures()
  const [chosen, setMethod] = useState<'app' | 'email' | null>(null)
  const method = appOnly || !emailCodes ? 'app' : chosen
  if (method === 'app') return <TotpSetup onDone={onDone} />
  if (method === 'email') return <EmailSetup onDone={onDone} />
  return (
    <div className="stack">
      <p>{t('twostep.choose')}</p>
      <button type="button" className="btn method-choice" onClick={() => setMethod('app')}>
        <strong>{t('twostep.app')}</strong>
        <span className="muted small-text">{t('twostep.appHint')}</span>
      </button>
      <button type="button" className="btn method-choice" onClick={() => setMethod('email')}>
        <strong>{t('twostep.email')}</strong>
        <span className="muted small-text">{t('twostep.emailHint')}</span>
      </button>
    </div>
  )
}

/** E-mail enrollment: password and address, the mailed code, recovery codes. */
function EmailSetup({ onDone }: { onDone: () => void }) {
  const { t } = useI18n()
  const [step, setStep] = useState<'address' | 'verify' | 'codes'>('address')
  const [password, setPassword] = useState('')
  const [email, setEmail] = useState('')
  const [sentTo, setSentTo] = useState('')
  const [code, setCode] = useState('')
  const [codes, setCodes] = useState<string[]>([])
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  const run = async (f: () => Promise<void>) => {
    setBusy(true)
    setError('')
    try {
      await f()
    } catch (err) {
      setError(errorMessage(err))
    } finally {
      setBusy(false)
    }
  }
  const send = (e?: React.FormEvent) => {
    e?.preventDefault()
    void run(async () => {
      setSentTo((await api.emailMfaSetup(password, email.trim())).sentTo)
      setStep('verify')
    })
  }
  const verify = (e: React.FormEvent) => {
    e.preventDefault()
    void run(async () => {
      setCodes((await api.emailMfaEnable(code.trim())).recoveryCodes)
      setStep('codes')
    })
  }

  if (step === 'address')
    return (
      <form className="stack" onSubmit={send}>
        <p>{t('twostep.emailIntro')}</p>
        <label className="field">
          <span>{t('twostep.address')}</span>
          <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} autoComplete="email" required autoFocus />
        </label>
        <label className="field">
          <span>{t('totp.confirmPassword')}</span>
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div><button className="btn primary" disabled={busy || !password || !email.trim()}>{t('twostep.sendCode')}</button></div>
      </form>
    )
  if (step === 'verify')
    return (
      <form className="stack" onSubmit={verify}>
        <p>{t('twostep.sent', { addr: sentTo })}</p>
        <label className="field">
          <span>{t('totp.enterCode')}</span>
          <input value={code} onChange={(e) => setCode(e.target.value)} inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} required autoFocus />
        </label>
        {error && <p className="form-error" role="alert">{error}</p>}
        <div className="row wrap">
          <button className="btn primary" disabled={busy || code.length !== 6}>{t('totp.enable')}</button>
          <button type="button" className="btn ghost" disabled={busy} onClick={() => send()}>{t('twostep.sendAgain')}</button>
        </div>
      </form>
    )
  return (
    <div className="stack">
      <RecoveryCodes codes={codes} />
      <div>
        <button className="btn primary" onClick={onDone}>{t('totp.done')}</button>
      </div>
    </div>
  )
}
